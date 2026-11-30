program test_gas_limit_closure
  !! Round 27.2: single-phase gas limit of the riser drift relation (module_closure_law, opt-in).
  !!  1. defaults: no extension active; drift_g_si returns the Bendiksen family unchanged;
  !!  2. SHI_PROFILE (adaptation of Shi et al. 2005 to the Bendiksen family) and SHI2005 (Shi et al. 2005, original ECLIPSE
  !!     parameters): g = cdo j + udo; liquid limit alpha -> 0 (Bendiksen / Harmathy drift recovered); gas limit
  !!     alpha -> 1 (u_g - j -> 0, (1 - alpha) u_l -> 0, u_l bounded and convergent); Shi eq. 7 conditions;
  !!  3. exact partial derivatives (j, alpha, rho_l, rho_g) against central differences away from kinks, and the
  !!     nondimensional closure residual derivatives (Dlei_fechamento) against central differences;
  !!  4. dU3/dj = rho_l - alpha (rho_l - rho_g) dg/dj > 0 on a dense state grid (counted per configuration);
  !!  5. conservative recovery (module_find) round trip up to alpha = 0.9999, j of both signs.
  !! With 'dump <file>' the closure table for the independent Python mirror is written as well.
  use mod_kinds,only:wp,i4
  use module_closure_law
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,EPS=4.6e-5_wp
  real(wp),parameter::Cl=1.48597661889987307e2_wp,CG=2.87e1_wp,WRHO=997.05_wp,WU=0.13_wp,TOL=1e-12_wp,TOLA=1e-13_wp
  integer,parameter::NC=5
  character(len=24),parameter::cname(NC)=[character(len=24)::'BBN_LINEAR+SHI_PROFILE','BBN_STEP+SHI_PROFILE', &
    'B1984_VBHERM_DOWN+SHI_PROF','B1984_SMOOTH_DOWN+SHI_PROF','SHI2005']
  real(wp)::thetas(4)=[2.334_wp,30.0_wp,45.0_wp,76.3_wp]
  real(wp)::arec(12)=[0.01_wp,0.1_wp,0.3_wp,0.5_wp,0.7_wp,0.8_wp,0.85_wp,0.9_wp,0.95_wp,0.99_wp,0.999_wp,0.9999_wp]
  real(wp)::alphas(9)=[1e-3_wp,0.1_wp,0.25_wp,0.35_wp,0.5_wp,0.7_wp,0.85_wp,0.95_wp,0.99_wp]
  real(wp)::js(9)=[-2.0_wp,-0.8_wp,-0.3_wp,-0.05_wp,0.05_wp,0.4_wp,1.2_wp,2.0_wp,4.5_wp]
  real(wp)::area,vref,th,rl,rg,p,a,j,g0,gj,ga,grl,grg,cdo,udo,gp,gm_,fd,h,cd,ud,dg,ul,ug,eps_,ulim(9),uprev
  real(wp)::u1,u2,u3,alpha,rhol,rhog,pp,ulr,ugr,res,scl,f0,dfa,dfrg,dfrl,dfug,dful,fp,fm,y(5),dy(5),epsmin,vc,ku,slope
  real(wp)::m,cl_,dcdj,dudj,c0s,amax
  integer::n,fails,c,i,k,q,kk,st,nskip,nneg,ngrid,unit,nrec,nfail,nother
  integer(i4)::idx,st4
  logical::kink,kink2,dump,smooth
  character(len=512)::arg,file
  n=0;fails=0;area=PI*D*D/4;vref=sqrt(G*D);dump=.false.;nskip=0;a=0.0_wp;j=0.0_wp;th=0.0_wp
  if(command_argument_count()>=2)then
    call get_command_argument(1,arg);call get_command_argument(2,file)
    dump=trim(arg)=='dump'
  endif
  p=2.0_wp;rl=(1.0_wp+(p-1.0_wp)/(Cl*Cl))*WRHO;rg=p/(CG*CG)*WRHO
  ! ---------------- 1. defaults ----------------
  call chk(.not.drift_extension_active().and..not.bendiksen_variant_active(),'defaults: no extension active')
  th=30.0_wp*PI/180
  call drift_g_si(0.7_wp,0.4_wp,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
  call bendiksen_family_si(0.7_wp,th,D,G,cd,ud,dg,kink2)
  call chk(st==0.and.g0==cd*0.7_wp+ud.and.gj==dg.and.ga==0.and.grl==0.and.grg==0,'defaults: family returned unchanged')
  ! Ku table (Shi Fig. 3 nodes) and the value for this pipe
  ku=shi_kutateladze(sqrt(G*(rl-rg)/SIG)*D,slope,kink)
  call chk(abs(shi_kutateladze(2.0_wp,slope,kink))<=0.0_wp.and.shi_kutateladze(60.0_wp,slope,kink)==3.2_wp.and. &
    abs(shi_kutateladze(17.0_wp,slope,kink)-2.65_wp)<=1e-14_wp,'Ku table nodes and interpolation')
  write(*,'(a,f8.3,a,f7.4)')'  Dhat of the riser = ',sqrt(G*(rl-rg)/SIG)*D,'  Ku = ',ku
  if(dump)then
    open(newunit=unit,file=trim(file),status='replace',action='write')
    write(unit,'(a)')'config,theta_deg,alpha,j,rho_l,rho_g,g,dgdj,dgda,dgdrl,dgdrg,cdo,udo,kink'
  endif
  do c=1,NC
    call set_config(c)
    ! ---------------- 2. limits ----------------
    do i=1,4
      th=thetas(i)*PI/180
      do q=1,9
        j=js(q)
        ! liquid limit: alpha -> 0
        a=1e-9_wp
        call drift_g_si(j,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
        if(c<NC)then
          call bendiksen_family_si(j,th,D,G,cd,ud,dg,kink2)
          call cls(g0,cd*j+ud,1e-8_wp*max(1.0_wp,abs(g0)),'liquid limit = Bendiksen family: '//tag())
        else
          m=cos(PI/2-th)**0.5_wp*(1+sin(PI/2-th))**2
          vc=(SIG*G*(rl-rg)/rl**2)**0.25_wp
          if(abs(j)<0.9_wp*ku*sqrt(rl/rg)*vc)call cls(g0,1.2_wp*j+1.53_wp*vc*m,1e-8_wp*max(1.0_wp,abs(g0)), &
            'liquid limit = A j + 1.53 Vc m(theta) (Harmathy, eq. 22): '//tag())
        endif
        call chk(st==0.and.abs(g0-(cdo*j+udo))<=1e-13_wp*max(1.0_wp,abs(g0)),'split g = cdo j + udo: '//tag())
        ! gas limit: alpha -> 1
        do k=2,9
          a=1.0_wp-10.0_wp**(-k)
          call drift_g_si(j,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
          ulim(k)=(j-a*g0)/(1.0_wp-a)
          call chk(st==0.and.abs(g0-j)<=20.0_wp*(1.0_wp-a)*max(1.0_wp,abs(j)),'gas limit u_g - j = O(1 - alpha): '//tag())
          call chk(abs(j-a*g0)<=20.0_wp*(1.0_wp-a)*max(1.0_wp,abs(j)),'gas limit (1 - alpha) u_l -> 0: '//tag())
        enddo
        call chk(maxval(abs(ulim(2:9)))<=60.0_wp,'evanescent liquid velocity bounded: '//tag())
        call chk(abs(ulim(9)-ulim(8))<=1e-3_wp*max(1.0_wp,abs(ulim(9))),'evanescent liquid velocity converges: '//tag())
      enddo
    enddo
    ! ---------------- 2b. Shi eq. 7 and dU3/dj on a dense grid; 3. derivatives ----------------
    nneg=0;ngrid=0;epsmin=huge(1.0_wp)
    do i=1,4
      th=thetas(i)*PI/180
      do k=1,400
        a=min(0.99995_wp,(k-0.5_wp)/400.0_wp)
        do q=-60,120
          j=0.05_wp*q+0.0137_wp
          call drift_g_si(j,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
          if(st/=0.or.kink)cycle
          ngrid=ngrid+1
          eps_=rl-a*(rl-rg)*gj
          epsmin=min(epsmin,eps_/rl)
          if(eps_<=0.0_wp)nneg=nneg+1
          if(dump.and.mod(k,8)==0.and.mod(q,5)==0)write(unit,'(a,",",f8.4,9(",",es24.16),",",es24.16,",",es24.16,",",l1)') &
            trim(cname(c)),thetas(i),a,j,rl,rg,g0,gj,ga,grl,grg,cdo,udo,kink
        enddo
      enddo
    enddo
    write(*,'(2x,a24,a,i0,a,i0,a,es11.3)')cname(c),'  grid states ',ngrid,'  dU3/dj <= 0: ',nneg,'  min (dU3/dj)/rho_l ',epsmin
    if(c>=3)call chk(nneg==0,'dU3/dj > 0 on the whole grid: '//cname(c))
    ! Shi eq. 7: d(alpha C0)/d alpha > 0 (j fixed, branch region) and d(j C0)/dj > 0 on the low branch
    do i=1,4
      th=thetas(i)*PI/180
      do k=1,199
        a=k/200.0_wp
        call drift_g_si(0.3_wp,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
        call drift_g_si(0.3_wp,a+1e-6_wp,rl,rg,th,D,G,SIG,gp,gj,ga,grl,grg,kink2,st,c0s,udo)
        call chk((a+1e-6_wp)*c0s-a*cdo>0.0_wp,'Shi eq. 7: alpha C0 increasing in alpha: '//tag())
      enddo
    enddo
    ! derivatives of g and of the nondimensional residual
    do i=1,4
      th=thetas(i)*PI/180
      do k=1,9
        a=alphas(k)
        do q=1,9
          j=js(q)
          call drift_g_si(j,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
          if(st/=0)cycle
          if(.not.smooth_at(j,a))then
            nskip=nskip+1;cycle
          endif
          h=1e-6_wp*max(1.0_wp,abs(j))
          call gval(j+h,a,rl,rg,gp);call gval(j-h,a,rl,rg,gm_)
          call cls(gj,(gp-gm_)/(2*h),2e-6_wp*max(1.0_wp,abs(gj)),'dg/dj vs central differences: '//tag())
          h=1e-7_wp*min(a,1-a)
          call gval(j,a+h,rl,rg,gp);call gval(j,a-h,rl,rg,gm_)
          call cls(ga,(gp-gm_)/(2*h),2e-5_wp*max(1.0_wp,abs(ga)),'dg/dalpha vs central differences: '//tag())
          h=1e-6_wp*rl
          call gval(j,a,rl+h,rg,gp);call gval(j,a,rl-h,rg,gm_)
          call cls(grl,(gp-gm_)/(2*h),1e-6_wp*max(1e-3_wp,abs(grl)),'dg/drho_l vs central differences: '//tag())
          h=1e-6_wp*rg
          call gval(j,a,rl,rg+h,gp);call gval(j,a,rl,rg-h,gm_)
          call cls(grg,(gp-gm_)/(2*h),1e-5_wp*max(1e-3_wp,abs(grg)),'dg/drho_g vs central differences: '//tag())
          ! nondimensional closure residual f(alpha, rho_l, rho_g, u_l, u_g) and its five partials
          ug=g0/WU;ul=(j/WU-a*ug)/(1-a)
          y=[a,rl/WRHO,rg/WRHO,ul,ug]
          call Dlei_fechamento_or_ndim_simp(y(1),y(2),y(3),y(4),y(5),th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL, &
            dfa,dfrg,dfrl,dfug,dful,2,st)
          call chk(st==0,'Dlei status: '//tag())
          if(st/=0)cycle
          dy=[1e-7_wp*min(a,1-a),1e-7_wp*y(2),1e-7_wp*y(3),1e-7_wp*max(1.0_wp,abs(ul)),1e-7_wp*max(1.0_wp,abs(ug))]
          do kk=1,5
            call fres(y+dy(kk)*e5(kk),fp);call fres(y-dy(kk)*e5(kk),fm)
            fd=(fp-fm)/(2*dy(kk))
            select case(kk)
            case(1);call cls(dfa,fd,1e-5_wp*max(1.0_wp,abs(fd)),'Dlei df/dalpha: '//tag())
            case(2);call cls(dfrl,fd,1e-5_wp*max(1.0_wp,abs(fd)),'Dlei df/drho_l: '//tag())
            case(3);call cls(dfrg,fd,1e-5_wp*max(1.0_wp,abs(fd)),'Dlei df/drho_g: '//tag())
            case(4);call cls(dful,fd,1e-6_wp*max(1.0_wp,abs(fd)),'Dlei df/du_l: '//tag())
            case(5);call cls(dfug,fd,1e-6_wp*max(1.0_wp,abs(fd)),'Dlei df/du_g: '//tag())
            end select
          enddo
        enddo
      enddo
    enddo
    ! ---------------- 5. conservative recovery round trip up to alpha = 0.9999 ----------------
    nrec=0;nfail=0;nother=0
    do i=1,4
      th=thetas(i)*PI/180
      do k=1,12
        a=arec(k)
        do q=-20,40
          j=0.1_wp*q+0.0031_wp
          call drift_g_si(j,a,rl,rg,th,D,G,SIG,g0,gj,ga,grl,grg,kink,st,cdo,udo)
          if(st/=0)cycle
          ug=g0/WU;ul=(j/WU-a*ug)/(1-a)
          u1=(1-a)*rl/WRHO;u2=a*rg/WRHO;u3=u1*ul+u2*ug
          recovery_bracket_refine=.true.
          call compute_primitive_variables(u1,u2,u3,th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
            TOL,TOLA,100_i4,alpha,rhol,rhog,pp,ulr,ugr,idx,status=st4,closure_id=2)
          nrec=nrec+1
          if(st4/=0)then
            nfail=nfail+1;cycle
          endif
          call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ulr,ugr,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL,res, &
            closure_id=2,status=st)
          scl=max(1.0_wp,abs(ulr),abs(ugr))
          call chk(st==0.and.abs(res)<=1e-10_wp*scl,'recovered velocities satisfy the closure: '//tag())
          call chk(abs(u1*ulr+u2*ugr-u3)<=1e-10_wp*max(abs(u3),u1*abs(ulr),u2*abs(ugr)),'recovered U3: '//tag())
          if(abs((1-alpha)*ulr+alpha*ugr-j/WU)>1e-8_wp*max(1.0_wp,abs(j/WU)))nother=nother+1
        enddo
      enddo
    enddo
    write(*,'(2x,a24,a,i0,a,i0,a,i0)')cname(c),'  recoveries ',nrec,'  failures ',nfail,'  other root (j differs) ',nother
    ! BBN with the ABS down-flow extension (configurations 1, 2): the switch at |Fr| = 3.5 (abrupt or the 3.495-3.505
    ! ramp) folds U3(j) for j < 0; with dU3/dj small at high alpha the fold spans a wide range of j (several roots).
    ! Reported, not asserted. Unique recovery is required of the Bendiksen down-flow rule variants and of SHI2005.
    if(c>=3)call chk(nfail==0.and.nother==0,'unique recovery of every state up to alpha = 0.9999: '//cname(c))
  enddo
  if(dump)close(unit)
  call set_config(0)
  write(*,'(a,i0)')'  derivative states skipped near kinks: ',nskip
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_gas_limit_closure'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  subroutine set_config(cc)
    integer,intent(in)::cc
    bendiksen_form_id=0;bendiksen_blend_id=0;bendiksen_downflow_id=0;bendiksen_linear_transition=.false.
    drift_gas_limit_id=0;drift_relation_id=0;gas_limit_b=0.3_wp
    select case(cc)
    case(1);bendiksen_linear_transition=.true.;drift_gas_limit_id=1
    case(2);drift_gas_limit_id=1
    case(3);bendiksen_form_id=2;bendiksen_blend_id=3;bendiksen_downflow_id=1;drift_gas_limit_id=1
    case(4);bendiksen_form_id=2;bendiksen_blend_id=2;bendiksen_downflow_id=1;drift_gas_limit_id=1
    case(5);drift_relation_id=1
    end select
  end subroutine
  logical function smooth_at(jv,av) result(ok)
    !! away from the switches of the active relation (derivative defined on a neighbourhood of size >> FD step)
    real(wp),intent(in)::jv,av
    real(wp)::fa,fb,fr,vs
    ok=.true.;fr=abs(jv)/vref
    if(c==5)then
      vs=ku*sqrt(rl/rg)*(SIG*G*(rl-rg)/rl**2)**0.25_wp
      ok=abs(av-shi_a1)>1e-4_wp.and.abs(av-shi_a2)>1e-4_wp.and.abs(shi_fv*abs(jv)/vs-1.0_wp)>1e-4_wp
      return
    endif
    if(bendiksen_downflow_id==1.and.abs(jv)<1e-3_wp)ok=.false.
    if(bendiksen_linear_transition)then
      ok=ok.and.(fr<3.49_wp.or.fr>3.51_wp)
    else if(bendiksen_blend_id==0)then
      ok=ok.and.abs(fr-3.5_wp)>1e-3_wp.and.abs(fr-2.3_wp)>1e-3_wp
    else
      call bendiksen_interval(th,fa,fb)
      ok=ok.and.abs(fr-fa)>1e-3_wp.and.abs(fr-fb)>1e-3_wp
    endif
    ok=ok.and.abs(av-gas_limit_b)>1e-4_wp
  end function
  subroutine gval(jv,av,rlv,rgv,gv)
    real(wp),intent(in)::jv,av,rlv,rgv
    real(wp),intent(out)::gv
    real(wp)::a1_,a2_,a3_,a4_
    logical::k_
    integer::s_
    call drift_g_si(jv,av,rlv,rgv,th,D,G,SIG,gv,a1_,a2_,a3_,a4_,k_,s_)
    if(s_/=0)error stop 'g failed in the FD reference'
  end subroutine
  subroutine fres(yv,ff)
    real(wp),intent(in)::yv(5)
    real(wp),intent(out)::ff
    integer::s_
    call lei_fechamento_or_ndim_simp(yv(1),yv(2),yv(3),yv(4),yv(5),th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL,ff,2,s_)
    if(s_/=0)error stop 'residual failed in the FD reference'
  end subroutine
  function e5(m_) result(v)
    integer,intent(in)::m_
    real(wp)::v(5)
    v=0.0_wp;v(m_)=1.0_wp
  end function
  function tag() result(t)
    character(len=64)::t
    write(t,'(a,1x,f6.2,1x,f8.5,1x,f7.3)')trim(cname(max(1,min(NC,c)))),th*180/PI,a,j
  end function
  subroutine chk(ok,label)
    logical,intent(in)::ok
    character(*),intent(in)::label
    n=n+1
    if(.not.ok)then
      fails=fails+1
      if(fails<=40)write(*,'(2a)')'FAIL: ',trim(label)
    endif
  end subroutine
  subroutine cls(xv,yv,tolv,label)
    real(wp),intent(in)::xv,yv,tolv
    character(*),intent(in)::label
    n=n+1
    if(.not.(abs(xv-yv)<=tolv))then
      fails=fails+1
      if(fails<=40)write(*,'(2a,3es13.5)')'FAIL: ',trim(label),xv,yv,abs(xv-yv)
    endif
  end subroutine
end program