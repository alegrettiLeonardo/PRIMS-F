program test_factored_gas_limit
  !! Round 27.3: factored (relative-velocity) form of the gas-limit drift relation, gas_limit_recovery='FACTORED'.
  !!  1. defaults: the factored form is not active;
  !!  2. Q(j, e, rho_l, rho_g) (drift_q_si) against the direct relation: e Q = g - j (drift_g_si) wherever the direct
  !!     form resolves it, for SHI_PROFILE (two Bendiksen variants) and SHI2005; end values Q(j, 1) = (Cd - 1) j + Ud
  !!     and the finite limit Q(j, e -> 0) = Q(j, 0); continuity of Q and dQ/de at e = 1 - B (SHI_PROFILE);
  !!  3. exact partial derivatives of Q against central differences on logarithmic holdups 0.5 ... 1e-14 and against
  !!     one-sided differences at e = 0;
  !!  4. conservative recovery (module_find) on the holdups 1e-2 ... 1e-14, 1e-30, 1e-300 and exactly 0: momentum and
  !!     volumetric-flux identities, u_g - u_l = Q, agreement with the DIRECT recovery where that one is conditioned,
  !!     and convergence of u_l to its single-phase gas limit;
  !!  5. flux Jacobian (module_jacobian) and the velocity gradients against differences of the recovered flux, e = 0
  !!     included; real distinct eigenvalues at every tested state; row 1 of dF/dU at e = 0 equals (u_l, 0, 0).
  use mod_kinds,only:wp,i4
  use module_closure_law
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  use module_jacobian,only:DFduj
  use module_lapack_small,only:dgeev_3x3
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,EPS=4.6e-5_wp
  real(wp),parameter::Cl=1.48597661889987307e2_wp,CG=2.87e1_wp,WRHO=997.05_wp,WU=0.13_wp,TOL=1e-12_wp,TOLA=1e-13_wp
  real(wp),parameter::WPR=WRHO*WU*WU*40.0_wp
  integer,parameter::NC=3
  character(len=26),parameter::cname(NC)=[character(len=26)::'B1984_VBHERM_DOWN+SHI_PROF','B1984_SMOOTH_DOWN+SHI_PROF','SHI2005']
  real(wp)::thetas(4)=[2.334_wp,30.0_wp,45.0_wp,76.3_wp]
  real(wp)::js(9)=[-2.0_wp,-0.8_wp,-0.3_wp,-0.05_wp,0.05_wp,0.4_wp,1.2_wp,2.0_wp,4.5_wp]
  real(wp)::es(14)=[0.9_wp,0.7_wp,0.5_wp,0.3_wp,0.1_wp,1e-2_wp,1e-3_wp,1e-4_wp,1e-6_wp,1e-8_wp,1e-10_wp,1e-12_wp,1e-14_wp,0.0_wp]
  real(wp)::ejac(7)=[0.3_wp,1e-3_wp,1e-6_wp,1e-10_wp,1e-14_wp,1e-300_wp,0.0_wp]
  real(wp)::erec(12)=[0.5_wp,1e-2_wp,1e-4_wp,1e-6_wp,1e-8_wp,1e-10_wp,1e-12_wp,1e-14_wp,1e-30_wp,1e-300_wp,2.3e-308_wp,0.0_wp]
  real(wp)::area,th,rl,rg,p,e,j,q0,qj,qe,qrl,qrg,g0,gj,ga,grl,grg,cdo,udo,cd,ud,dg,qp,qm,h,fd,ul0,scl
  real(wp)::u(3),al,rhol,rhog,pp,ul,ug,hold,jm,uld,ugd,f0(3),fp(3),fm(3),a0(3,3),dul(3),dug(3),dj(3),v0(3),vp(3),vm(3)
  real(wp)::wr(3),wi(3),vr(3,3),qlim,dmax
  integer::n,fails,c,i,k,q,m,st,nskip,nrec,ncmp
  integer(i4)::idx,st4,st5
  logical::kink
  n=0;fails=0;area=PI*D*D/4;nskip=0;th=0.0_wp;e=0.0_wp;j=0.0_wp
  p=2.0_wp;rl=(1.0_wp+(p-1.0_wp)/(Cl*Cl))*WRHO;rg=p/(CG*CG)*WRHO
  recovery_bracket_refine=.true.
  ! ---------------- 1. defaults ----------------
  call set_config(0)
  call chk(.not.drift_factored_active(),'defaults: factored form not active')
  drift_factored_id=1
  call chk(.not.drift_factored_active(),'factored form needs a gas limit of the relation')
  do c=1,NC
    call set_config(c)
    call chk(drift_factored_active(),'factored form active: '//cname(c))
    ! ---------------- 2. Q against the direct relation, end values ----------------
    do i=1,4
      th=thetas(i)*PI/180
      do q=1,9
        j=js(q)
        do k=1,14
          e=es(k)
          call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
          call chk(st==0,'drift_q_si status: '//tag())
          if(st/=0)cycle
          if(e>0.0_wp.and.e<1.0_wp)then
            call drift_g_si(j,1.0_wp-e,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
            ! the direct form resolves g - j to rounding of g and j; e here is the exact complement of the direct alpha
            call cls((1.0_wp-(1.0_wp-e))*q0,g0-j,64.0_wp*epsilon(1.0_wp)*max(1.0_wp,abs(g0),abs(j)),'e Q = g - j: '//tag())
          endif
        enddo
        ! e = 1: Q = (Cd - 1) j + Ud of the liquid limit
        call drift_q_si(j,1.0_wp,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
        if(c<NC)then
          call bendiksen_family_si(j,th,D,G,cd,ud,dg,kink)
          call cls(q0,(cd-1.0_wp)*j+ud,1e-13_wp*max(1.0_wp,abs(q0)),'Q(e = 1) = (Cd - 1) j + Ud: '//tag())
        endif
        ! e -> 0: finite limit, approached linearly
        call drift_q_si(j,0.0_wp,rl,rg,th,D,G,SIG,qlim,qj,qe,qrl,qrg,kink,st)
        call chk(st==0.and.abs(qlim)<1e3_wp,'Q(j, 0) finite: '//tag())
        do k=2,14,2
          e=10.0_wp**(-k)
          call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
          if(c<NC.or.smooth_shi(j))call chk(st==0.and.abs(q0-qlim)<=2e3_wp*e*max(1.0_wp,abs(qlim)), &
            'Q(j, e) - Q(j, 0) = O(e): '//tag())
        enddo
        if(c<NC)then
          ! continuity of Q and of dQ/de across e = 1 - B
          e=1.0_wp-gas_limit_b
          call drift_q_si(j,e*(1.0_wp-1e-9_wp),rl,rg,th,D,G,SIG,qm,qj,fd,qrl,qrg,kink,st)
          call drift_q_si(j,e*(1.0_wp+1e-9_wp),rl,rg,th,D,G,SIG,qp,qj,qe,qrl,qrg,kink,st)
          call cls(qm,qp,1e-7_wp*max(1.0_wp,abs(qp)),'Q continuous at e = 1 - B: '//tag())
          call cls(fd,qe,1e-6_wp*max(1.0_wp,abs(qe)),'dQ/de continuous at e = 1 - B: '//tag())
        endif
      enddo
    enddo
    ! ---------------- 3. partial derivatives of Q ----------------
    do i=1,4
      th=thetas(i)*PI/180
      do q=1,9
        j=js(q)
        do k=1,14
          e=es(k)
          if(.not.smooth_at(j,e))then
            nskip=nskip+1;cycle
          endif
          call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
          if(kink.or.st/=0)then
            nskip=nskip+1;cycle
          endif
          h=1e-6_wp*max(1.0_wp,abs(j))
          call qval(j+h,e,rl,rg,qp);call qval(j-h,e,rl,rg,qm)
          call cls(qj,(qp-qm)/(2*h),2e-6_wp*max(1.0_wp,abs(qj)),'dQ/dj vs central differences: '//tag())
          if(e>=1e-4_wp)then
            h=1e-6_wp*min(e,1.0_wp-e)
            call qval(j,e+h,rl,rg,qp);call qval(j,e-h,rl,rg,qm)
            call cls(qe,(qp-qm)/(2*h),2e-5_wp*max(1.0_wp,abs(qe)),'dQ/de vs central differences: '//tag())
          else
            h=1e-7_wp
            call qval(j,h,rl,rg,qp);call qval(j,2*h,rl,rg,qm)
            call qval(j,e+h,rl,rg,qp);call qval(j,e+2*h,rl,rg,qm)
            call cls(qe,(-3*q0+4*qp-qm)/(2*h),2e-5_wp*max(1.0_wp,abs(qe)),'dQ/de at small e vs one-sided differences: '//tag())
          endif
          h=1e-6_wp*rl
          call qval(j,e,rl+h,rg,qp);call qval(j,e,rl-h,rg,qm)
          call cls(qrl,(qp-qm)/(2*h),1e-6_wp*max(1e-3_wp,abs(qrl)),'dQ/drho_l vs central differences: '//tag())
          h=1e-6_wp*rg
          call qval(j,e,rl,rg+h,qp);call qval(j,e,rl,rg-h,qm)
          call cls(qrg,(qp-qm)/(2*h),1e-5_wp*max(1e-2_wp,abs(qrg)),'dQ/drho_g vs central differences: '//tag())
        enddo
      enddo
    enddo
    ! ---------------- 4. conservative recovery down to e = 0 ----------------
    nrec=0;ncmp=0;dmax=0.0_wp
    do i=1,4
      th=thetas(i)*PI/180
      do q=-20,40,3
        j=0.1_wp*q+0.0031_wp
        ul0=0.0_wp
        do k=12,1,-1
          e=erec(k)
          ! consistent conservative state at pressure p: U1 = e rho_l, U2 = (1 - e) rho_g, velocities of the relation
          call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
          if(st/=0)cycle
          al=1.0_wp-e
          u(1)=e*rl/WRHO;u(2)=al*rg/WRHO
          u(3)=u(1)*(j-al*q0)/WU+u(2)*(j+e*q0)/WU
          call compute_primitive_variables(u(1),u(2),u(3),th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
            TOL,TOLA,100_i4,al,rhol,rhog,pp,ul,ug,idx,status=st4,closure_id=2,holdup=hold,jmix=jm)
          nrec=nrec+1
          call chk(st4==0,'factored recovery status: '//tag())
          if(st4/=0)cycle
          scl=max(1.0_wp,abs(ul),abs(ug))
          call chk(abs(u(1)*ul+u(2)*ug-u(3))<=64*epsilon(1.0_wp)*(abs(u(3))+u(1)*abs(ul)+u(2)*abs(ug)), &
            'recovered U3 = U1 u_l + U2 u_g: '//tag())
          call chk(abs(hold*ul+al*ug-jm)<=64*epsilon(1.0_wp)*scl,'j = e u_l + alpha u_g: '//tag())
          call cls(jm*WU,j,1e-10_wp*max(1.0_wp,abs(j)),'recovered j: '//tag())
          call drift_q_si(jm*WU,hold,rhol*WRHO,rhog*WRHO,th,D,G,SIG,qp,qj,qe,qrl,qrg,kink,st)
          call cls(ug-ul,qp/WU,1e-12_wp*scl,'u_g - u_l = Q of the recovered state: '//tag())
          call chk(hold==min(u(1)/rhol,1.0_wp).and.al<=1.0_wp,'holdup = U1/rho_l: '//tag())
          if(k==12)ul0=ul
          ! convergence of u_l to the single-phase gas limit (the velocity of an evanescent liquid trace)
          if(k<12.and.e<=1e-4_wp.and.(c<NC.or.smooth_shi(j)))call chk(abs(ul-ul0)<=5e3_wp*e*scl+1e-9_wp*scl, &
            'u_l -> u_l(e = 0): '//tag())
          if(e>=1e-6_wp)then
            ! the DIRECT recovery of round 27.2 on the same state (conditioning ~ eps/e)
            drift_factored_id=0
            call compute_primitive_variables(u(1),u(2),u(3),th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
              TOL,TOLA,100_i4,al,rhol,rhog,pp,uld,ugd,idx,status=st5,closure_id=2)
            drift_factored_id=1
            if(st5==0)then
              ncmp=ncmp+1;dmax=max(dmax,abs(uld-ul)*e/scl)
              call chk(abs(uld-ul)<=1e-9_wp*scl/e.and.abs(ugd-ug)<=1e-9_wp*scl,'FACTORED = DIRECT recovery: '//tag())
            endif
          endif
        enddo
      enddo
    enddo
    write(*,'(2x,a26,a,i0,a,i0,a,es10.2)')cname(c),'  recoveries ',nrec,'  compared with DIRECT ',ncmp, &
      '  max e |u_l difference|/scale ',dmax
    ! ---------------- 5. flux Jacobian and velocity gradients ----------------
    do i=1,4
      th=thetas(i)*PI/180
      do q=1,9
        j=js(q)
        do k=1,7
          e=ejac(k)
          if(.not.smooth_at(j,e))cycle
          call drift_q_si(j,e,rl,rg,th,D,G,SIG,q0,qj,qe,qrl,qrg,kink,st)
          if(st/=0.or.kink)cycle
          al=1.0_wp-e
          u(1)=e*rl/WRHO;u(2)=al*rg/WRHO
          u(3)=u(1)*(j-al*q0)/WU+u(2)*(j+e*q0)/WU
          call fluxj(u,f0,v0,a0,dul,dug,dj,st)
          call chk(st==0,'factored Jacobian status: '//tag())
          if(st/=0)cycle
          call chk(all(abs(a0)<1e12_wp).and.all(abs(dul)<1e12_wp).and.all(abs(dug)<1e12_wp),'Jacobian bounded: '//tag())
          call dgeev_3x3(a0,wr,wi,vr,m)
          call chk(m==0.and.all(wi==0.0_wp),'real spectrum: '//tag())
          if(m==0)call chk(min(abs(wr(1)-wr(2)),abs(wr(1)-wr(3)),abs(wr(2)-wr(3)))>1e-6_wp*maxval(abs(wr)), &
            'distinct eigenvalues: '//tag())
          if(e==0.0_wp)call chk(abs(a0(1,1)-v0(1))<=1e-14_wp*max(1.0_wp,abs(v0(1))).and.a0(1,2)==0.0_wp.and.a0(1,3)==0.0_wp, &
            'row 1 of dF/dU at e = 0 is (u_l, 0, 0): '//tag())
          do m=1,3
            h=1e-6_wp*max(abs(u(m)),1e-3_wp)
            if(m==1)h=1e-4_wp*u(1)
            if(m==1.and.u(1)<1e-5_wp)then
              ! evanescent or absent liquid: one-sided differences towards more liquid
              h=1e-8_wp
              call fluxv(u+h*e3(m),fp,vp);call fluxv(u+2*h*e3(m),fm,vm)
              fp=(-3*f0+4*fp-fm)/(2*h);vp=(-3*v0+4*vp-vm)/(2*h)
            else
              call fluxv(u+h*e3(m),fp,vp);call fluxv(u-h*e3(m),fm,vm)
              fp=(fp-fm)/(2*h);vp=(vp-vm)/(2*h)
            endif
            scl=max(1.0_wp,maxval(abs(a0(:,m))))
            call cls(maxval(abs(a0(:,m)-fp))/scl,0.0_wp,2e-5_wp,'dF/dU column vs differences (rel. error, 0, tol): '//tag())
            call chk(abs(dul(m)-vp(1))<=2e-4_wp*max(1.0_wp,abs(dul(m))).and.abs(dug(m)-vp(2))<=2e-4_wp*max(1.0_wp,abs(dug(m))) &
              .and.abs(dj(m)-vp(3))<=2e-4_wp*max(1.0_wp,abs(dj(m))),'velocity gradients vs differences: '//tag())
          enddo
        enddo
      enddo
    enddo
  enddo
  call set_config(0)
  write(*,'(a,i0)')'  derivative states skipped near kinks: ',nskip
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_factored_gas_limit'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  subroutine set_config(cc)
    integer,intent(in)::cc
    bendiksen_form_id=0;bendiksen_blend_id=0;bendiksen_downflow_id=0;bendiksen_linear_transition=.false.
    drift_gas_limit_id=0;drift_relation_id=0;gas_limit_b=0.3_wp;drift_factored_id=0
    select case(cc)
    case(1);bendiksen_form_id=2;bendiksen_blend_id=3;bendiksen_downflow_id=1;drift_gas_limit_id=1;drift_factored_id=1
    case(2);bendiksen_form_id=2;bendiksen_blend_id=2;bendiksen_downflow_id=1;drift_gas_limit_id=1;drift_factored_id=1
    case(3);drift_relation_id=1;drift_factored_id=1
    end select
  end subroutine
  logical function smooth_shi(jv) result(ok)
    !! SHI2005: away from the flooding window alpha < Fv alpha |j|/Vsgf < 1, where C0 drops to 1 across a width e
    real(wp),intent(in)::jv
    real(wp)::vs,sl
    logical::kk
    ok=.true.
    if(c/=NC)return
    vs=shi_kutateladze(sqrt(G*(rl-rg)/SIG)*D,sl,kk)*sqrt(rl/rg)*(SIG*G*(rl-rg)/rl**2)**0.25_wp
    ok=shi_fv*abs(jv)/vs<0.99_wp
  end function
  logical function smooth_at(jv,ev) result(ok)
    real(wp),intent(in)::jv,ev
    real(wp)::fa,fb,fr,av
    ok=.true.;fr=abs(jv)/sqrt(G*D);av=1.0_wp-ev
    if(c==NC)then
      ok=abs(av-shi_a1)>1e-4_wp.and.abs(av-shi_a2)>1e-4_wp.and.smooth_shi(jv).and.abs(av-shi_b)>1e-4_wp
      return
    endif
    if(bendiksen_downflow_id==1.and.abs(jv)<1e-3_wp)ok=.false.
    if(bendiksen_linear_transition)then
      ok=ok.and.(fr<3.49_wp.or.fr>3.51_wp)
    else
      call bendiksen_interval(th,fa,fb)
      ok=ok.and.abs(fr-fa)>1e-3_wp.and.abs(fr-fb)>1e-3_wp
    endif
    ok=ok.and.abs(av-gas_limit_b)>1e-4_wp
  end function
  subroutine qval(jv,ev,rlv,rgv,qv)
    real(wp),intent(in)::jv,ev,rlv,rgv
    real(wp),intent(out)::qv
    real(wp)::a1_,a2_,a3_,a4_
    logical::k_
    integer::s_
    call drift_q_si(jv,ev,rlv,rgv,th,D,G,SIG,qv,a1_,a2_,a3_,a4_,k_,s_)
    if(s_/=0)error stop 'Q failed in the difference reference'
  end subroutine
  subroutine fluxv(uu,ff,vv)
    !! flux F(U) and (u_l, u_g, j) through the factored recovery
    real(wp),intent(in)::uu(3)
    real(wp),intent(out)::ff(3),vv(3)
    real(wp)::a_,rl_,rg_,p_,ul_,ug_,h_,j_
    integer(i4)::ix_,s_
    call compute_primitive_variables(uu(1),uu(2),uu(3),th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
      TOL,TOLA,100_i4,a_,rl_,rg_,p_,ul_,ug_,ix_,status=s_,closure_id=2,holdup=h_,jmix=j_)
    if(s_/=0)error stop 'recovery failed in the difference reference'
    ff=[uu(1)*ul_,uu(2)*ug_,uu(1)*ul_**2+uu(2)*ug_**2+WPR/(WRHO*WU*WU)*p_]
    vv=[ul_,ug_,j_]
  end subroutine
  subroutine fluxj(uu,ff,vv,aj,du1,du2,du3,istat)
    real(wp),intent(in)::uu(3)
    real(wp),intent(out)::ff(3),vv(3),aj(3,3),du1(3),du2(3),du3(3)
    integer,intent(out)::istat
    real(wp)::a_,rl_,rg_,p_,ul_,ug_,h_,j_
    integer(i4)::ix_,s_
    call compute_primitive_variables(uu(1),uu(2),uu(3),th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
      TOL,TOLA,100_i4,a_,rl_,rg_,p_,ul_,ug_,ix_,status=s_,closure_id=2,holdup=h_,jmix=j_)
    istat=s_
    if(s_/=0)return
    ff=[uu(1)*ul_,uu(2)*ug_,uu(1)*ul_**2+uu(2)*ug_**2+WPR/(WRHO*WU*WU)*p_]
    vv=[ul_,ug_,j_]
    aj=DFduj(a_,rl_,rg_,ul_,ug_,Cl,CG,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,WPR,TOL,status=s_,closure_id=2,holdup=h_, &
      dul_dU=du1,dug_dU=du2,dj_dU=du3)
    istat=s_
  end subroutine
  function e3(m_) result(v)
    integer,intent(in)::m_
    real(wp)::v(3)
    v=0.0_wp;v(m_)=1.0_wp
  end function
  function tag() result(t)
    character(len=120)::t
    write(t,'(a,a,f6.2,a,es9.2,a,f7.3)')trim(cname(c)),' theta ',th*180/PI,' e ',e,' j ',j
  end function
  subroutine chk(ok,msg)
    logical,intent(in)::ok
    character(len=*),intent(in)::msg
    n=n+1
    if(.not.ok)then
      fails=fails+1
      if(fails<=40)write(*,'(a,a)')'  FAIL: ',trim(msg)
    endif
  end subroutine
  subroutine cls(x,y,tolv,msg)
    real(wp),intent(in)::x,y,tolv
    character(len=*),intent(in)::msg
    n=n+1
    if(.not.(abs(x-y)<=tolv))then
      fails=fails+1
      if(fails<=40)write(*,'(a,a,3es14.5)')'  FAIL: ',trim(msg),x,y,tolv
    endif
  end subroutine
end program
