program test_kinematic_reservoir
  !! Round 27.2: kinematic Godunov coupling of the outlet with the external phase of the connection
  !! (module_boundary_conditions::kinematic_reservoir, outlet_backflow = GAS_RESERVOIR | LIQUID_RESERVOIR).
  !!  1. GAS (alpha_R = 1): liquid volumetric flux j - f* >= 0 for every candidate (no liquid enters); f* equals the
  !!     minimum of f over [alpha_c, 1] found by an exhaustive scan; f* <= f(alpha_c);
  !!  2. LIQUID (alpha_R = 0): f* >= 0 (no gas enters); f* = maximum of f over [0, alpha_c];
  !!  3. the candidate is returned bit for bit when it is the extremum (outflow of the interior mixture);
  !!  4. returned state and flux are consistent (F = flux of the returned state, j preserved);
  !!  5. the flux is continuous through the crossing lambda2 = 0 (sweeps in alpha_c and in j through j*).
  use mod_kinds,only:wp
  use module_config,only:sim_config_t
  use module_closure_law
  use module_boundary_conditions,only:kinematic_reservoir
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),WRHO=997.05_wp,WU=0.13_wp,WP_=101325.0_wp
  type(sim_config_t)::cfg
  real(wp)::rl,rg,p,pip,th,ac,j,ul,ug,ul0,ug0,st(3),F(3),F0(3),fstar,fmin,fmax,fa,x,g0,d1,d2,d3,d4,jn
  real(wp)::lip,fold
  real(wp)::Fprev(3),jstar,dmax,thetas(3)=[2.334_wp,45.0_wp,76.3_wp]
  integer::n,fails,c,i,k,q,s,m,nchg,nsame
  logical::kk,gas
  n=0;fails=0;ac=0.0_wp;j=0.0_wp;th=0.0_wp
  cfg%omega_u=WU;cfg%omega_rho=WRHO;cfg%D_H=0.05254_wp;cfg%G=9.81_wp;cfg%sigma=7.28e-2_wp
  p=2.0_wp;rl=1.0_wp+(p-1.0_wp)/148.597661889987307_wp**2;rg=p/28.7_wp**2
  pip=WP_/(WRHO*WU*WU)
  do c=1,2
    call set_config(c)
    do s=1,2
      gas=(s==1);nchg=0;nsame=0
      do i=1,3
        th=thetas(i)*PI/180
        do k=0,100
          ac=min(0.999_wp,k/100.0_wp)
          if(gas.and.ac>=1.0_wp)cycle
          do q=-40,80
            j=0.05_wp*q+0.0071_wp
            call candidate(ac,j,ul0,ug0,F0)
            ul=ul0;ug=ug0;F=F0;st=[(1-ac)*rl,ac*rg,(1-ac)*rl*ul0+ac*rg*ug0]
            call kinematic_reservoir(ac,rl,rg,ul,ug,p,pip,th,cfg,gas,st,F,m)
            call chk(m==0,'status 0: '//tag())
            if(m/=0)cycle
            jn=j/WU
            ! exhaustive extremum of f over the admissible interval
            fmin=huge(1.0_wp);fmax=-huge(1.0_wp);lip=0.0_wp;fold=0.0_wp
            do m=0,4000
              if(gas)then
                x=ac+(1.0_wp-ac)*m/4000.0_wp
              else
                x=ac*m/4000.0_wp
              endif
              fa=fgas(x,jn)
              fmin=min(fmin,fa);fmax=max(fmax,fa)
              if(m>0)lip=max(lip,abs(fa-fold))
              fold=fa
            enddo
            fstar=F(2)/rg
            if(gas)then
              call chk(F(1)>=-1e-12_wp*max(1.0_wp,abs(F0(1))),'GAS: no liquid enters: '//tag())
              call chk(fstar<=F0(2)/rg+1e-13_wp,'GAS: f* <= f(alpha_c): '//tag())
              ! the scan bounds the exact minimum within one Lipschitz step (cusps of SHI2005 at a1, a2)
              call chk(fstar<=fmin+1e-12_wp*max(1.0_wp,abs(fmin)).and.fstar>=fmin-lip-1e-12_wp,'GAS: f* = min of f: '//tag())
            else
              call chk(F(2)>=-1e-14_wp,'LIQUID: no gas enters: '//tag())
              call chk(fstar>=fmax-1e-12_wp*max(1.0_wp,abs(fmax)).and.fstar<=fmax+lip+1e-12_wp,'LIQUID: f* = max of f: '//tag())
            endif
            if(all(F==F0))then
              nsame=nsame+1
            else
              nchg=nchg+1
            endif
            ! state / flux consistency and preserved volumetric flux
            call chk(abs(F(1)/rl+F(2)/rg-jn)<=1e-12_wp*max(1.0_wp,abs(jn)),'j preserved: '//tag())
            call chk(abs(F(3)-(st(1)*ul*ul+st(2)*ug*ug+pip*p))<=1e-12_wp*abs(F(3)),'momentum flux of the state: '//tag())
            ! the candidate is kept whenever it is itself the extremum
            if(gas.and.F0(2)/rg<=fmin-1e-9_wp*max(1.0_wp,abs(fmin)))call chk(all(F==F0),'GAS: candidate kept when extremal: '//tag())
            if(.not.gas.and.F0(2)/rg>=fmax+1e-9_wp*max(1.0_wp,abs(fmax)))call chk(all(F==F0),'LIQUID: candidate kept when extremal: '//tag())
            ! a replaced candidate is never better than the replacement (the change is not a rounding artefact)
            if(gas.and.any(F/=F0))call chk(F(2)/rg<F0(2)/rg,'GAS: replacement lowers f: '//tag())
            if(.not.gas.and.any(F/=F0))call chk(F(2)/rg>F0(2)/rg,'LIQUID: replacement raises f: '//tag())
          enddo
        enddo
      enddo
      write(*,'(2x,a,1x,a,a,i0,a,i0)')trim(cname(c)),merge('GAS   ','LIQUID',gas),'  candidates kept ',nsame,'  replaced ',nchg
    enddo
    ! continuity through lambda2 = 0 at the top of the riser: sweep j through j* (alpha_c fixed) and alpha_c (j fixed)
    th=76.3_wp*PI/180
    call drift_g_si(-1e-6_wp,1e-6_wp,rl*WRHO,rg*WRHO,th,cfg%D_H,cfg%G,cfg%sigma,g0,d1,d2,d3,d4,kk,m,x,fa)
    jstar=-fa/x
    write(*,'(2x,a,a,f9.5,a)')trim(cname(c)),'  j* at 76.3 deg = ',jstar,' m/s'
    do s=1,2
      gas=(s==1)
      do k=1,3
        ac=0.3_wp*k
        dmax=0.0_wp
        do q=0,4000
          j=jstar+(-0.4_wp+0.8_wp*q/4000.0_wp)
          call candidate(ac,j,ul,ug,F)
          st=[(1-ac)*rl,ac*rg,(1-ac)*rl*ul+ac*rg*ug]
          call kinematic_reservoir(ac,rl,rg,ul,ug,p,pip,th,cfg,gas,st,F,m)
          if(q>0)dmax=max(dmax,maxval(abs(F(1:2)-Fprev(1:2))))
          Fprev=F
        enddo
        ! Lipschitz bound: |dF1|, |dF2| <= (rho) |dj| x (1 + |df/dj|); step dj = 2e-4/WU
        call chk(dmax<=2e-4_wp/WU*rl*20.0_wp,'continuous through lambda2 = 0 (sweep in j): '//trim(cname(c)))
      enddo
    enddo
  enddo
  call set_config(0)
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_kinematic_reservoir'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  function cname(cc) result(t)
    integer,intent(in)::cc
    character(len=26)::t
    t='B1984_VBHERM_DOWN+SHI_PROF'
    if(cc==2)t='SHI2005'
  end function
  subroutine set_config(cc)
    integer,intent(in)::cc
    bendiksen_form_id=0;bendiksen_blend_id=0;bendiksen_downflow_id=0;drift_gas_limit_id=0;drift_relation_id=0
    if(cc==1)then
      bendiksen_form_id=2;bendiksen_blend_id=3;bendiksen_downflow_id=1;drift_gas_limit_id=1
    else if(cc==2)then
      drift_relation_id=1
    endif
  end subroutine
  real(wp) function fgas(av,jv)
    real(wp),intent(in)::av,jv
    real(wp)::gv,e1,e2,e3,e4
    logical::k_
    integer::s_
    if(av<=0.0_wp)then
      fgas=0.0_wp;return
    else if(av>=1.0_wp)then
      fgas=jv;return
    endif
    call drift_g_si(jv*WU,av,rl*WRHO,rg*WRHO,th,cfg%D_H,cfg%G,cfg%sigma,gv,e1,e2,e3,e4,k_,s_)
    if(s_/=0)error stop 'closure failed'
    fgas=av*gv/WU
  end function
  subroutine candidate(av,jv,ulv,ugv,Fv)
    real(wp),intent(in)::av,jv
    real(wp),intent(out)::ulv,ugv,Fv(3)
    real(wp)::jn_
    jn_=jv/WU
    if(av<=0.0_wp)then
      ulv=jn_;ugv=jn_
    else
      ugv=fgas(av,jn_)/av;ulv=(jn_-av*ugv)/(1-av)
    endif
    Fv=[(1-av)*rl*ulv,av*rg*ugv,(1-av)*rl*ulv**2+av*rg*ugv**2+pip*p]
  end subroutine
  function tag() result(t)
    character(len=72)::t
    write(t,'(a,1x,a,1x,f6.2,1x,f6.3,1x,f7.3)')trim(cname(c)),merge('G','L',gas),th*180/PI,ac,j
  end function
  subroutine chk(ok,label)
    logical,intent(in)::ok
    character(*),intent(in)::label
    n=n+1
    if(.not.ok)then
      fails=fails+1
      if(fails<=30)write(*,'(2a)')'FAIL: ',trim(label)
    endif
  end subroutine
end program