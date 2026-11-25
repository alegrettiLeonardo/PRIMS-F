program test_gas_flux_limiter
  !! Round 19 (P0.4): adversarial qualification of the gas-flux positivity limiter
  !! (gas_flux_positivity='LIMITED') on interior riser faces.
  !!
  !!   F2_PP = F2_up + psi (F2_Roe - F2_up),  F2_up = max(F2(U_L),0) + min(F2(U_R),0),
  !!   psi = largest weight in [0,1] with  -beta U2_R <= F2_PP <= beta U2_L,
  !!   beta = max(largest wave speed of the face, |u_g,L|, |u_g,R|).
  !!
  !! Checked here (each face is evaluated with the limiter off, in PROBE and in LIMITED mode):
  !!  1. only the gas flux is changed: liquid and momentum fluxes are bitwise those of Roe;
  !!  2. one flux per face (FM = FP): conservative;
  !!  3. donor bound -beta U2_R <= F2 <= beta U2_L with beta recomputed independently, for gas
  !!     contents from 1e-30 kg/m3 to regular, equal and opposite velocities, pressure steps;
  !!  4. Roe kept whenever admissible: psi = 1  =>  flux bitwise equal to the unlimited one;
  !!  5. limited flux between the upwind and the Roe flux (0 <= psi < 1);
  !!  6. consistency F(U,U) = F(U): the limiter is never active on a uniform pair;
  !!  7. the test is adversarial: the unlimited Roe flux violates the donor bound in some faces;
  !!  8. a-priori bound of backward Euler in one cell drained through BOTH faces (nonlinear
  !!     dependence of the two fluxes on the unknown gas content): the scalar gas balance
  !!     g(m) = m - m_old + (dt/ds) (F_right(m) - F_left(m)) has no root below m_old/(1+nu),
  !!     nu = (beta_left + beta_right) dt/ds; with the unlimited flux g has no positive root in
  !!     the adversarial cell (the implicit step would require a negative gas content);
  !!  9. vanishing-gas behaviour of the limited flux: |F2| <= beta U2_donor = O(U2) (reported:
  !!     ratio of the limited flux to the upwind flux U2 u_g, which is NOT 1 when the bound is
  !!     active: the limiter keeps the largest admissible Roe weight, not the upwind flux);
  !! 10. gas row of the Jacobian returned with the limited flux against differences of the same
  !!     limited flux (reported; d(psi)/dU is not carried by the analytic row).
  use mod_kinds, only: wp
  use module_closure_law, only: STRATIFIED, BENDIKSEN
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t, gaspos_mode, gaspos_count, &
       gaspos_min_psi, gaspos_info
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp, TH=0.8_wp
  real(wp), parameter :: lev(9)=[1e-30_wp,1e-26_wp,1e-23_wp,1e-18_wp,1e-13_wp,1e-9_wp,1e-5_wp,1e-2_wp,0.5_wp]
  real(wp), parameter :: vel(2,7)=reshape([1.0_wp,1.0_wp, -1.0_wp,-1.0_wp, 0.0_wp,0.0_wp, 1.0_wp,-1.0_wp, &
       -1.0_wp,1.0_wp, 2.0_wp,0.2_wp, -0.2_wp,-2.0_wp],[2,7])
  real(wp), parameter :: prs(2,3)=reshape([2.0_wp,2.0_wp, 2.0_wp,1.98_wp, 1.98_wp,2.0_wp],[2,3])
  real(wp), parameter :: ucons(3)=[1.0_wp,-1.0_wp,0.0_wp]
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sim
  real(wp) :: ul(3),ur(3),f0(3),g0(3),f1(3),g1(3),f2(3),g2(3),sp,beta,vl(6),vr(6),psi,info(6)
  real(wp) :: fa(3),sa(3),aa(3,3),da(3,3),jl(3,3),jr(3,3),kl(3,3),kr(3,3),tolb
  integer :: i,j,k,m,c0,c1,c2,code,fails,nchk,nfaces,nlim,nviol,neval_fail,nworse
  real(wp) :: minpsi,maxratio,worst(3,2),worstv
  fails=0;nchk=0
  cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
  cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
  cfg%nrho_l0=1;cfg%nP_l0=1
  cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
  cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
  cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
  cfg%N_pipe=2;cfg%num_dummy_cells=1;cfg%nCells=6
  cfg%closure_pipe=STRATIFIED;cfg%closure_riser=BENDIKSEN;cfg%junction_model='MATCHED'
  call sim%init(cfg)

  nfaces=0;nlim=0;nviol=0;neval_fail=0;minpsi=1.0_wp;maxratio=0.0_wp;worstv=0.0_wp;worst=0.0_wp;nworse=0
  do m=1,3
    do k=1,7
      do i=1,9
        do j=1,9
          ul=state(prs(1,m),lev(i),vel(1,k));ur=state(prs(2,m),lev(j),vel(2,k))
          gaspos_mode=0
          call sim%face_pair(ul,ur,TH,TH,f0,g0,c0,speed=sp)
          if(c0/=0)then
            neval_fail=neval_fail+1;cycle
          endif
          gaspos_mode=1;gaspos_count=0;gaspos_min_psi=1.0_wp
          call sim%face_pair(ul,ur,TH,TH,f1,g1,c1)
          psi=1.0_wp;info=0.0_wp
          if(gaspos_count>0)then
            psi=gaspos_min_psi;info=gaspos_info
          endif
          gaspos_mode=2;gaspos_count=0;gaspos_min_psi=1.0_wp
          call sim%face_pair(ul,ur,TH,TH,f2,g2,c2)
          gaspos_mode=0
          nfaces=nfaces+1
          call sim%point_state(ul,TH,vl,fa,sa,aa,da,code,.false.,BENDIKSEN)
          call sim%point_state(ur,TH,vr,fa,sa,aa,da,code,.false.,BENDIKSEN)
          beta=max(sp,abs(vl(6)),abs(vr(6)))
          tolb=1e-12_wp*beta*max(ul(2),ur(2))
          call check(c1==0.and.c2==0,'PROBE and LIMITED evaluate where Roe evaluates')
          call check(all(f1==f0).and.all(g1==g0),'PROBE does not change the flux')
          call check(f2(1)==f0(1).and.f2(3)==f0(3),'liquid and momentum fluxes untouched')
          call check(all(f2==g2),'one flux per face')
          call check(f2(2)<=beta*ul(2)+tolb.and.f2(2)>=-beta*ur(2)-tolb,'donor bound of the limited gas flux')
          if(f0(2)>beta*ul(2)+tolb.or.f0(2)<-beta*ur(2)-tolb)then
            nviol=nviol+1
            call check(psi<1.0_wp,'PROBE reports the violation of the bound')
            if(abs(f0(2))/max(ul(2),ur(2))>worstv.and.lev(i)<=1e-9_wp)then
              worstv=abs(f0(2))/max(ul(2),ur(2));worst(:,1)=ul;worst(:,2)=ur
            endif
          endif
          if(psi>=1.0_wp)then
            call check(f2(2)==f0(2),'Roe gas flux kept where admissible')
          else
            nlim=nlim+1;minpsi=min(minpsi,psi)
            call check(psi>=0.0_wp,'0 <= psi')
            call check((f2(2)-info(4))*(f2(2)-info(3))<=tolb**2,'limited flux between upwind and Roe')
            if(abs(info(4))>0.0_wp)maxratio=max(maxratio,abs(f2(2)/info(4)))
            if(abs(f2(2))>abs(info(4))*(1+1e-9_wp))nworse=nworse+1
          endif
        enddo
      enddo
    enddo
  enddo
  call check(nviol>0,'the set is adversarial (Roe violates the donor bound somewhere)')
  print '(a,i0,a,i0,a,i0,a,i0)','faces ',nfaces,'  Roe evaluation refused ',neval_fail,'  Roe outside the donor bound ',nviol, &
    '  limited ',nlim
  print '(a,es10.3,a,es10.3,a,i0)','smallest psi ',minpsi,'  largest |F2_limited/F2_upwind| ',maxratio, &
    '  limited faces with |F2_limited| > |F2_upwind| ',nworse

  ! --- 6. consistency on uniform pairs
  do k=1,3
    do i=1,9
      ul=state(2.0_wp,lev(i),ucons(k))
      gaspos_mode=0
      call sim%face_pair(ul,ul,TH,TH,f0,g0,c0)
      gaspos_mode=2;gaspos_count=0;gaspos_min_psi=1.0_wp
      call sim%face_pair(ul,ul,TH,TH,f2,g2,c2)
      gaspos_mode=0
      call sim%point_state(ul,TH,vl,fa,sa,aa,da,code,.false.,BENDIKSEN)
      call check(c0==0.and.c2==0.and.gaspos_count==0.and.all(f2==f0),'limiter inactive on a uniform pair',i)
      call check(abs(f2(2)-fa(2))<=1e-12_wp*max(abs(fa(2)),tiny(1.0_wp)),'consistency F2(U,U) = U2 u_g',i)
    enddo
  enddo

  ! --- 8. one cell drained through both faces
  call drained_cell()
  ! --- 9./10. vanishing gas and the gas row of the Jacobian
  call vanishing()

  if(fails/=0)then
    print '(a,i0,a,i0)','FAIL: test_gas_flux_limiter: checks ',nchk,'  failures ',fails
    error stop 1
  endif
  print '(a,i0,a)','PASS ',nchk,' checks: test_gas_flux_limiter'
contains
  function state(pbar,u2si,ulsi) result(u)
    real(wp),intent(in)::pbar,u2si,ulsi
    real(wp)::u(3),p,rl,rg,al
    p=pbar*1e5_wp/cfg%omega_P
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    al=(u2si/cfg%omega_rho)/rg
    u=[(1-al)*rl,u2si/cfg%omega_rho,(1-al)*rl*ulsi/cfg%omega_u]
  end function
  subroutine gbal(mode,um,uc,up,mgas,mold,dtds,gval,bl,br,st)
    !! gas balance of the middle cell with gas content mgas (other components frozen)
    integer,intent(in)::mode
    real(wp),intent(in)::um(3),uc(3),up(3),mgas,mold,dtds
    real(wp),intent(out)::gval,bl,br
    integer,intent(out)::st
    real(wp)::u(3),fl_(3),fr_(3),dum(3),s1,s2,v(6)
    integer::ca,cb,cc
    u=uc;u(2)=mgas
    gaspos_mode=mode
    call sim%face_pair(um,u,TH,TH,fl_,dum,ca,speed=s1)
    call sim%face_pair(u,up,TH,TH,fr_,dum,cb,speed=s2)
    gaspos_mode=0
    st=max(ca,cb);gval=0;bl=0;br=0
    if(st/=0)return
    gval=mgas-mold+dtds*(fr_(2)-fl_(2))
    call sim%point_state(u,TH,v,fa,sa,aa,da,cc,.false.,BENDIKSEN)
    bl=max(s1,abs(v(6)));br=max(s2,abs(v(6)))
    call sim%point_state(um,TH,v,fa,sa,aa,da,cc,.false.,BENDIKSEN);bl=max(bl,abs(v(6)))
    call sim%point_state(up,TH,v,fa,sa,aa,da,cc,.false.,BENDIKSEN);br=max(br,abs(v(6)))
  end subroutine
  subroutine drained_cell()
    real(wp)::um(3),uc(3),up(3),mold,dtds,mg,gv,bl,br,nu,gl,gr
    integer::ie,st,nneg_below,npos_roe,nev,nroot_lim,nroot_roe,sc
    logical::have
    ! diverging liquid: the left neighbour moves down, the right neighbour moves up; the middle
    ! cell holds 2.1e-23 kg/m3 of gas (state of the failure of round 18), its neighbours 1.5e-13.
    um=state(2.02_wp,1.5e-13_wp,-0.8_wp);uc=state(2.0_wp,2.1e-23_wp,0.0_wp);up=state(1.98_wp,1.5e-13_wp,0.8_wp)
    mold=uc(2)
    dtds=(0.125_wp*cfg%omega_u/cfg%Lr)/(0.25_wp/cfg%Lr)     ! dt = 0.125 s, ds = 0.25 m (N51 riser)
    do sc=1,2
      if(sc==2)then
        ! same cell with the neighbours of the worst Roe violation of the scan
        if(worstv<=0.0_wp)exit
        um=worst(:,1);uc=worst(:,1);up=worst(:,2);mold=uc(2)
      endif
      nneg_below=0;npos_roe=0;nev=0;nroot_lim=0;nroot_roe=0;have=.false.;gl=0;gr=0
      do ie=-3400,-600
        mg=10.0_wp**(ie/100.0_wp)/cfg%omega_rho
        call gbal(2,um,uc,up,mg,mold,dtds,gv,bl,br,st)
        if(st/=0)cycle
        nev=nev+1;nu=(bl+br)*dtds
        if(mg<mold/(1+nu)*(1-1e-9_wp))then
          call check(gv<0.0_wp,'limited: no root of the gas balance below m_old/(1+nu)',sc)
          if(.not.gv<0.0_wp)nneg_below=nneg_below+1
        endif
        if(have)then
          if(gl<0.0_wp.neqv.gv<0.0_wp)nroot_lim=nroot_lim+1
        endif
        gl=gv;have=.true.
      enddo
      have=.false.
      do ie=-3400,-600
        mg=10.0_wp**(ie/100.0_wp)/cfg%omega_rho
        call gbal(0,um,uc,up,mg,mold,dtds,gv,bl,br,st)
        if(st/=0)cycle
        if(gv>0.0_wp)npos_roe=npos_roe+1
        if(have)then
          if(gr<0.0_wp.neqv.gv<0.0_wp)nroot_roe=nroot_roe+1
        endif
        gr=gv;have=.true.
      enddo
      call check(nev>2000,'drained cell: the balance is evaluable from 1e-34 to 1e-6 kg/m3',sc)
      call check(nroot_lim>=1,'limited: the gas balance of the drained cell has a positive root',sc)
      print '(a,i0,a,es10.3,a,es10.3,a,i0,a,i0,a,i0)','drained cell ',sc,': nu = ',nu,'  m_old/(1+nu) = ', &
        mold*cfg%omega_rho/(1+nu),' kg/m3  sign changes limited ',nroot_lim,'  Roe ',nroot_roe, &
        '  Roe trials with g > 0: ',npos_roe
    enddo
  end subroutine
  subroutine vanishing()
    real(wp)::a(3),b(3),e,r,rprev,fd,up(3),um(3),fpl(3),fml(3),dum(3),h,sp_
    integer::ie,ca,cb,nl
    real(wp)::maxrel,maxlim
    ! pressure step and shear across the face, gas content e on both sides
    rprev=0.0_wp;nl=0;maxrel=0.0_wp;maxlim=0.0_wp
    print '(a)','vanishing gas, face 2.00|1.98 bar, u_l 1.0|1.2 m/s:  U2 (kg/m3), psi, F2_Roe/U2, F2_limited/U2, F2_upwind/U2 (m/s)'
    do ie=-30,-4,2
      e=10.0_wp**ie
      a=state(2.0_wp,e,1.0_wp);b=state(1.98_wp,e,1.2_wp)
      gaspos_mode=0
      call sim%face_pair(a,b,TH,TH,f0,g0,ca,speed=sp_)
      gaspos_mode=2;gaspos_count=0;gaspos_min_psi=1.0_wp
      call sim%face_pair(a,b,TH,TH,f2,g2,cb,JL=jl,JR=jr,KL=kl,KR=kr)
      psi=1.0_wp;info=0.0_wp
      if(gaspos_count>0)then
        psi=gaspos_min_psi;info=gaspos_info;nl=nl+1
      endif
      gaspos_mode=0
      call check(ca==0.and.cb==0,'vanishing gas: evaluation',ie)
      r=f2(2)/a(2)*cfg%omega_u
      call sim%point_state(a,TH,vl,fa,sa,aa,da,code,.false.,BENDIKSEN)
      print '(es9.1,f8.4,3es14.5)',e,psi,f0(2)/a(2)*cfg%omega_u,r,max(fa(2),0.0_wp)/a(2)*cfg%omega_u
      call check(abs(f2(2))<=max(sp_,abs(vl(6)))*a(2)*(1+1e-9_wp)+1e-300_wp,'vanishing gas: |F2| <= beta U2',ie)
      ! gas row: derivative of the limited gas flux with respect to the left gas content
      h=1e-6_wp*a(2)
      up=a;up(2)=a(2)+h;um=a;um(2)=a(2)-h
      gaspos_mode=2
      call sim%face_pair(up,b,TH,TH,fpl,dum,ca)
      call sim%face_pair(um,b,TH,TH,fml,dum,cb)
      gaspos_mode=0
      fd=(fpl(2)-fml(2))/(2*h)
      if(ca==0.and.cb==0.and.abs(fd)>0.0_wp.and.psi>=1.0_wp.and.e>=1e-12_wp)then
        maxrel=max(maxrel,abs(jl(2,2)-fd)/abs(fd))
        print '(a,es9.1,a,es14.6,a,es14.6)','   Roe kept: dF2/dU2_L  U2=',e,'  analytic row ',jl(2,2)*cfg%omega_u,'  differences ',fd*cfg%omega_u
      endif
      if(psi<1.0_wp)then
        ! limited face: derivative with respect to the gas content of the donor (right) cell
        h=1e-6_wp*b(2)
        up=b;up(2)=b(2)+h;um=b;um(2)=b(2)-h
        gaspos_mode=2
        call sim%face_pair(a,up,TH,TH,fpl,dum,ca)
        call sim%face_pair(a,um,TH,TH,fml,dum,cb)
        gaspos_mode=0
        fd=(fpl(2)-fml(2))/(2*h)
        print '(a,es9.1,a,es14.6,a,es14.6)','   limited:  dF2/dU2_R  U2=',e,'  analytic row ',jr(2,2)*cfg%omega_u,'  differences ',fd*cfg%omega_u
        maxlim=max(maxlim,abs(jr(2,2)-fd)*cfg%omega_u)
      endif
    enddo
    print '(a,i0,a,es10.3,a,es10.3,a)','vanishing gas: limited in ',nl,' of 14 levels; Roe kept (U2 >= 1e-12): largest relative mismatch of dF2/dU2_L ',maxrel, &
      '; limited: largest |analytic - differences| of dF2/dU2_R ',maxlim,' m/s (d psi/dU is not carried)'
  end subroutine
  subroutine check(ok,msg,idx)
    logical,intent(in)::ok
    character(len=*),intent(in)::msg
    integer,intent(in),optional::idx
    nchk=nchk+1
    if(.not.ok)then
      fails=fails+1
      if(fails<=25)then
        if(present(idx))then
          print '(a,a,a,i0,a)','FAIL: ',msg,' [',idx,']'
        else
          print '(a,a)','FAIL: ',msg
        endif
      endif
    endif
  end subroutine
end program test_gas_flux_limiter
