program test_bendiksen_variants
  !! Round 27.1: Bendiksen-family variants of the riser drift closure (module_closure_law, all opt-in).
  !!  1. defaults: no variant active; the printed BBN 2010 coefficients are returned by the legacy path;
  !!  2. every form x blend: u_g = Cd j + Ud reproduces g; low branch below Fa and high branch above Fb; g continuous
  !!     at Fa and Fb for the continuous blends; dg/dj equals central differences of g; SMOOTH and VBHERM are C1 at
  !!     Fa and Fb; WLINEAR and the abrupt switch flag their kinks;
  !!  3. form values: BBN_SIN2 differs from BBN only in C0L (sin^2); B1984 gives C0L = c0h at 0 deg, C0L = C0H and
  !!     UdL = UdH at 90 deg (no transition effect in vertical flow), interval Fa = 2.3 (<= 30 deg) ... 3.3 (>= 45 deg)
  !!     continuous in the angle; down-flow branch C0 = 0.98 with g continuous at j = 0;
  !!  4. derivatives of the nondimensional closure residual equal central differences for every variant;
  !!  5. conservative recovery (module_find) round trip over the transition for every variant, legacy and BRACKET
  !!     termination: recovered velocities satisfy the closure and reproduce the state.
  !! With the argument 'dump <file>' the program also writes the closure table used by the independent (Python,
  !! multiprecision) mirror of round 27.1; the checks are the same.
  use mod_kinds,only:wp,i4
  use module_closure_law
  use module_find,only:compute_primitive_variables,recovery_bracket_refine
  implicit none
  real(wp),parameter::PI=acos(-1.0_wp),G=9.81_wp,D=0.05254_wp,MUL=8.9e-4_wp,MUG=1.85e-5_wp,SIG=7.28e-2_wp,EPS=4.6e-5_wp
  real(wp),parameter::Cl=1.48597661889987307e2_wp,CG=2.87e1_wp,WRHO=997.05_wp,WU=0.13_wp,TOL=1e-12_wp,TOLA=1e-13_wp
  character(len=8),parameter::fname(0:2)=[character(len=8)::'BBN','BBN_SIN2','B1984']
  character(len=8),parameter::bname(0:3)=[character(len=8)::'LEGACY','WLINEAR','SMOOTH','VBHERM']
  real(wp)::thetas(6)=[2.334_wp,10.0_wp,30.0_wp,37.5_wp,45.0_wp,70.0_wp],alphas(5)=[0.05_wp,0.3_wp,0.5_wp,0.7_wp,0.8_wp]
  real(wp)::area,vref,th,cd,ud,dg,cd2,ud2,dg2,fa,fb,fr,j,h,gp,gm,cl_,ul_,ch_,uh_,s,c,gl,gh
  real(wp)::a,ul,ug,p,rl,rg,u1,u2,u3,alpha,rhol,rhog,pp,ulr,ugr,res,scl,x(3),dfd(3),fp,fm,da,drg,drl,dug,dul
  integer::n,fails,f,b,i,k,m,q,unit,nrec(2),nfail(2),st0
  integer(i4)::idx,st,cdst
  logical::kink,kink2,dump
  character(len=512)::arg,file
  n=0;fails=0;area=PI*D*D/4;vref=sqrt(G*D);dump=.false.
  if(command_argument_count()>=2)then
    call get_command_argument(1,arg);call get_command_argument(2,file)
    dump=trim(arg)=='dump'
  endif
  ! ---------------- 1. defaults ----------------
  call chk(.not.bendiksen_variant_active(),'defaults: no variant active (legacy path)')
  th=30.0_wp*PI/180
  call CdUd_drift(0.3_wp,997.0_wp,2.5_wp,2.0_wp,2.0_wp,th,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,1.0_wp,TOL,cd,ud,BENDIKSEN,st0)
  call chk(st0==0.and.cd==1.05_wp+0.15_wp*sin(th).and.ud==vref*(0.35_wp*sin(th)+0.54_wp*cos(th)),'defaults: printed low branch')
  ! ---------------- 2/3. closure function ----------------
  if(dump)then
    open(newunit=unit,file=trim(file),status='replace',action='write')
    write(unit,'(a)')'form,blend,downflow,theta_deg,fr_signed,Cd,Ud,g,dgdj,kink,Fa,Fb'
  endif
  do f=0,2
    do b=0,3
      bendiksen_form_id=f;bendiksen_blend_id=b;bendiksen_downflow_id=0;bendiksen_linear_transition=.false.
      do i=1,6
        th=thetas(i)*PI/180;s=sin(th);c=cos(th)
        call branches(f,th,cl_,ul_,ch_,uh_)
        if(b==0)then
          fa=3.5_wp
          if(f==2.and.th<=PI/6)fa=2.3_wp
          fb=fa
        else
          call bendiksen_interval(th,fa,fb)
        endif
        ! below / above the interval
        call bendiksen_family_si(0.5_wp*fa*vref,th,D,G,cd,ud,dg,kink)
        call chk(cd==cl_.and.ud==ul_.and.dg==cl_.and..not.kink,'low branch below Fa: '//tag())
        call bendiksen_family_si((fb+0.7_wp)*vref,th,D,G,cd,ud,dg,kink)
        call chk(cd==ch_.and.ud==uh_.and.dg==ch_.and..not.kink,'high branch above Fb: '//tag())
        ! sweep: identity, derivative, monotone weight
        do k=0,400
          fr=0.05_wp+(fb+1.0_wp-0.05_wp)*k/400.0_wp+1.3e-4_wp
          j=fr*vref
          call bendiksen_family_si(j,th,D,G,cd,ud,dg,kink)
          if(kink)cycle
          h=1e-6_wp*vref
          if(b==0.and.abs(fr-fa)<2e-6_wp)cycle
          if(b==1.and.(abs(fr-fa)<2e-6_wp.or.abs(fr-fb)<2e-6_wp))cycle
          call bendiksen_family_si(j+h,th,D,G,cd2,ud2,dg2,kink2);gp=cd2*(j+h)+ud2
          call bendiksen_family_si(j-h,th,D,G,cd2,ud2,dg2,kink2);gm=cd2*(j-h)+ud2
          call cls(dg,(gp-gm)/(2*h),2e-7_wp*max(1.0_wp,abs(dg)),'dg/dj = central difference of g: '//tag())
          if(dump)write(unit,'(3(i0,","),es24.16,",",5(es24.16,","),l1,2(",",es24.16))')f,b,0,thetas(i),fr,cd,ud,cd*j+ud,dg,kink,fa,fb
          ! mirror for j < 0 (ABS extension): same coefficients
          call bendiksen_family_si(-j,th,D,G,cd2,ud2,dg2,kink2)
          call chk(cd2==cd.and.ud2==ud,'ABS down-flow extension: coefficients of |j|: '//tag())
          if(dump)write(unit,'(3(i0,","),es24.16,",",5(es24.16,","),l1,2(",",es24.16))')f,b,0,thetas(i),-fr,cd2,ud2,-cd2*j+ud2,dg2,kink2,fa,fb
        enddo
        if(b>=1)then
          ! continuity of g at Fa, Fb
          h=1e-9_wp
          call bendiksen_family_si((fa+h)*vref,th,D,G,cd,ud,dg,kink);gl=cl_*(fa+h)*vref+ul_
          call cls(cd*(fa+h)*vref+ud,gl,1e-6_wp*vref,'g continuous at Fa: '//tag())
          if(b>=2)call cls(dg,cl_,1e-6_wp*max(1.0_wp,abs(ch_*fb*vref+uh_-cl_*fa*vref-ul_)/((fb-fa)*vref)),'g is C1 at Fa: '//tag())
          call bendiksen_family_si((fb-h)*vref,th,D,G,cd,ud,dg,kink);gh=ch_*(fb-h)*vref+uh_
          call cls(cd*(fb-h)*vref+ud,gh,1e-6_wp*vref,'g continuous at Fb: '//tag())
          if(b>=2)call cls(dg,ch_,1e-6_wp*max(1.0_wp,abs(ch_*fb*vref+uh_-cl_*fa*vref-ul_)/((fb-fa)*vref)),'g is C1 at Fb: '//tag())
          call bendiksen_family_si(fa*vref,th,D,G,cd,ud,dg,kink)
          call chk(kink.eqv.(b==1),'kink flag at Fa only for the piecewise-linear weight: '//tag())
        else
          call bendiksen_family_si(fa*vref,th,D,G,cd,ud,dg,kink)
          call chk(kink,'abrupt switch flags its kink: '//tag())
        endif
      enddo
    enddo
  enddo
  ! form values
  bendiksen_blend_id=2
  do i=1,6
    th=thetas(i)*PI/180
    bendiksen_form_id=0;call bendiksen_family_si(0.5_wp*vref,th,D,G,cd,ud,dg,kink)
    bendiksen_form_id=1;call bendiksen_family_si(0.5_wp*vref,th,D,G,cd2,ud2,dg2,kink)
    call chk(ud2==ud,'BBN_SIN2: same Ud as BBN')
    call cls(cd-cd2,0.15_wp*(sin(th)-sin(th)**2),1e-14_wp,'BBN_SIN2: C0L differs by 0.15 (sin - sin^2)')
  enddo
  bendiksen_form_id=2
  call bendiksen_family_si(0.5_wp*vref,0.0_wp,D,G,cd,ud,dg,kink)
  call chk(cd==bendiksen_c0h.and.abs(ud-bendiksen_v0h*vref)<=1e-15_wp,'B1984: horizontal low branch = (c0h, v0h sqrt(gD))')
  call bendiksen_family_si(0.5_wp*vref,PI/2,D,G,cd,ud,dg,kink)
  call bendiksen_family_si(5.0_wp*vref,PI/2,D,G,cd2,ud2,dg2,kink)
  call cls(cd,cd2,1e-15_wp,'B1984: vertical low C0 = high C0');call cls(ud,ud2,1e-15_wp*vref+1e-16_wp,'B1984: vertical low Ud = high Ud')
  call bendiksen_interval(20.0_wp*PI/180,fa,fb);call chk(fa==2.3_wp.and.fb==3.5_wp,'interval: Fa = 2.3 up to 30 deg')
  call bendiksen_interval(60.0_wp*PI/180,fa,fb);call chk(fa==3.3_wp.and.fb==3.5_wp,'interval: Fa = 3.3 from 45 deg')
  call bendiksen_interval(PI/6+1e-9_wp,fa,fb);call cls(fa,2.3_wp,1e-7_wp,'interval continuous at 30 deg')
  call bendiksen_interval(PI/4-1e-9_wp,fa,fb);call cls(fa,3.3_wp,1e-7_wp,'interval continuous at 45 deg')
  call bendiksen_interval(37.5_wp*PI/180,fa,fb);call cls(fa,2.8_wp,1e-12_wp,'interval linear in the angle between 30 and 45 deg')
  ! down-flow branch of Bendiksen 1984
  bendiksen_downflow_id=1
  do i=1,3
    th=thetas(i)*PI/180
    call bendiksen_family_si(-0.3_wp*vref,th,D,G,cd,ud,dg,kink)
    call bendiksen_family_si(1e-12_wp*vref,th,D,G,cd2,ud2,dg2,kink2)
    call chk(cd==bendiksen_c0_down.and.dg==cd.and.ud==ud2.and..not.kink,'B1984 down-flow: C0 = 0.98, Ud of the low branch, g continuous at j = 0')
    call bendiksen_family_si(-6.0_wp*vref,th,D,G,cd,ud,dg,kink)
    call chk(cd==bendiksen_c0_down.and.ud==ud2,'B1984 down-flow: no transition (valid below the turning velocity only)')
  enddo
  bendiksen_downflow_id=0
  if(dump)then
    do i=1,3
      th=thetas(i)*PI/180
      bendiksen_form_id=2;bendiksen_blend_id=2;bendiksen_downflow_id=1
      do k=0,60
        fr=-1.5_wp+3.0_wp*k/60.0_wp+1.3e-4_wp
        call bendiksen_family_si(fr*vref,th,D,G,cd,ud,dg,kink);call bendiksen_interval(th,fa,fb)
        write(unit,'(3(i0,","),es24.16,",",5(es24.16,","),l1,2(",",es24.16))')2,2,1,thetas(i),fr,cd,ud,cd*fr*vref+ud,dg,kink,fa,fb
      enddo
    enddo
    bendiksen_downflow_id=0
    close(unit)
  endif
  ! ---------------- 4. residual derivatives ----------------
  do f=0,2
    do b=1,3
      bendiksen_form_id=f;bendiksen_blend_id=b
      do i=1,6
        th=thetas(i)*PI/180
        call bendiksen_interval(th,fa,fb)
        do k=1,5
          a=alphas(k)
          do q=1,5
            fr=fa+(fb-fa)*(q-0.5_wp)/5.0_wp
            if(q==5)fr=0.4_wp*fa
            ul=(fr*vref/WU)-a*0.3_wp;ug=ul+0.3_wp
            call Dlei_fechamento_or_ndim_simp(a,1.0_wp,2.4e-3_wp,ul,ug,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL, &
              da,drg,drl,dug,dul,BENDIKSEN,st0)
            call chk(st0==0,'variant derivative evaluated: '//tag())
            x=[a,ul,ug];h=1e-7_wp
            do m=1,3
              call resid(x+h*e3(m),fp);call resid(x-h*e3(m),fm);dfd(m)=(fp-fm)/(2*h)
            enddo
            call cls(da,dfd(1),3e-6_wp*max(1.0_wp,abs(da)),'d/dalpha = central difference: '//tag())
            call cls(dul,dfd(2),3e-6_wp*max(1.0_wp,abs(dul)),'d/du_l = central difference: '//tag())
            call cls(dug,dfd(3),3e-6_wp*max(1.0_wp,abs(dug)),'d/du_g = central difference: '//tag())
            call chk(drg==0.0_wp.and.drl==0.0_wp,'no density dependence: '//tag())
          enddo
        enddo
      enddo
      if(b==1)then
        th=thetas(2)*PI/180;call bendiksen_interval(th,fa,fb)
        ul=(fa*vref/WU)-0.3_wp*0.3_wp;ug=ul+0.3_wp
        call Dlei_fechamento_or_ndim_simp(0.3_wp,1.0_wp,2.4e-3_wp,ul,ug,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL, &
          da,drg,drl,dug,dul,BENDIKSEN,st0)
        call chk(st0==CLOSURE_DERIVATIVE,'WLINEAR: derivative refused at the corner Fa: '//tag())
      endif
    enddo
  enddo
  ! ---------------- 5. conservative recovery round trip ----------------
  p=2.0_wp;rl=1.0_wp+(p-1.0_wp)/(Cl*Cl);rg=p/(CG*CG)
  do f=0,2
    do b=1,3
      bendiksen_form_id=f;bendiksen_blend_id=b
      nrec=0;nfail=0
      do i=1,6
        th=thetas(i)*PI/180
        call bendiksen_interval(th,fa,fb)
        do k=1,5
          a=alphas(k)
          do q=0,120
            fr=0.5_wp*fa+(fb+0.5_wp-0.5_wp*fa)*q/120.0_wp
            j=fr*vref/WU
            call bendiksen_family_si(j*WU,th,D,G,cd,ud,dg,kink)
            ug=cd*j+ud/WU;ul=(j-a*ug)/(1-a)
            u1=(1-a)*rl;u2=a*rg;u3=u1*ul+u2*ug
            do m=1,2
              recovery_bracket_refine=(m==2)
              call compute_primitive_variables(u1,u2,u3,th,CG,Cl,1.0_wp,1.0_wp,D,area,EPS,G,MUL,MUG,SIG,1.0_wp,WU,WRHO, &
                TOL,TOLA,100_i4,alpha,rhol,rhog,pp,ulr,ugr,idx,status=st,closure_id=2)
              nrec(m)=nrec(m)+1
              if(st/=0)then
                nfail(m)=nfail(m)+1;cycle
              endif
              call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ulr,ugr,th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL,res, &
                closure_id=2,status=cdst)
              scl=max(1.0_wp,abs(ulr),abs(ugr))
              call chk(cdst==0.and.abs(res)<=1e-11_wp*scl,'recovered velocities satisfy the closure: '//tag())
              call chk(abs(u1*ulr+u2*ugr-u3)<=1e-11_wp*max(abs(u3),u1*abs(ulr)),'recovered state reproduces U3: '//tag())
            enddo
          enddo
        enddo
      enddo
      write(*,'(2x,a8,1x,a8,a,i0,a,i0,a,i0)')fname(f),bname(b),'  recoveries ',nrec(1),'  failures legacy ',nfail(1),'  BRACKET ',nfail(2)
      call chk(nfail(2)==0,'BRACKET recovers every state of the sweep (alpha <= 0.8): '//trim(fname(f))//' '//trim(bname(b)))
    enddo
  enddo
  recovery_bracket_refine=.false.;bendiksen_form_id=0;bendiksen_blend_id=0
  if(fails==0)then
    write(*,'(a,i0,a)')'PASS ',n,' checks test_bendiksen_variants'
  else
    write(*,'(a,i0,a,i0)')'FAIL ',fails,' of ',n
    error stop 1
  endif
contains
  function tag() result(t)
    character(len=40)::t
    write(t,'(a,1x,a,1x,f6.2)')trim(fname(bendiksen_form_id)),trim(bname(bendiksen_blend_id)),th*180/PI
  end function
  subroutine branches(ff,t,cl,ul,ch,uh)
    integer,intent(in)::ff
    real(wp),intent(in)::t
    real(wp),intent(out)::cl,ul,ch,uh
    select case(ff)
    case(0)
      cl=1.05_wp+0.15_wp*sin(t);ul=vref*(0.35_wp*sin(t)+0.54_wp*cos(t));ch=1.2_wp;uh=0.35_wp*vref*sin(t)
    case(1)
      cl=1.05_wp+0.15_wp*sin(t)*sin(t);ul=vref*(0.35_wp*sin(t)+0.54_wp*cos(t));ch=1.2_wp;uh=0.35_wp*vref*sin(t)
    case default
      cl=bendiksen_c0h+(bendiksen_c0v-bendiksen_c0h)*sin(t)*sin(t);ul=vref*(bendiksen_v0v*sin(t)+bendiksen_v0h*cos(t))
      ch=bendiksen_c0v;uh=vref*bendiksen_v0v*sin(t)
    end select
  end subroutine
  function e3(m_) result(v)
    integer,intent(in)::m_
    real(wp)::v(3)
    v=0.0_wp;v(m_)=1.0_wp
  end function
  subroutine resid(y,ff)
    real(wp),intent(in)::y(3)
    real(wp),intent(out)::ff
    integer::s_
    call lei_fechamento_or_ndim_simp(y(1),1.0_wp,2.4e-3_wp,y(2),y(3),th,D,area,EPS,G,MUL,MUG,SIG,WU,WRHO,TOL,ff,BENDIKSEN,s_)
    if(s_/=0)error stop 'residual failed in the FD reference'
  end subroutine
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
