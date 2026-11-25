program test_muscl
  !! Round 21: MUSCL reconstruction of the implicit residual (spatial_reconstruction='MUSCL').
  !!  1. order of consistency of the spatial operator on a smooth two-phase riser profile (Bendiksen):
  !!     e_i = (F_{i+1/2} - F_{i-1/2})/ds_i - dF(U(s))/ds at the cell centre, interior cells, uniform and
  !!     smoothly stretched meshes, N = 25..400; first order (cell states) against MUSCL (minmod, van
  !!     Leer, MC). Expected: 1 and 2 (the profile is monotone in every conservative variable);
  !!  2. uniform state: zero slopes, face fluxes identical bit for bit to the first-order ones;
  !!  3. face values of each limiter inside [min, max] of the three-cell stencil (hence positive masses)
  !!     for random positive data from 1e-30 to 1, and the two face values of a cell sum to 2 U_i;
  !!  4. derivative of the limited slope against central differences away from the limiter switches;
  !!  5. the stencil is refused (zero slope) across the junction, next to a tracked cell and with a
  !!     different closure.
  use mod_kinds, only: wp
  use module_closure_law, only: STRATIFIED, BENDIKSEN
  use module_config, only: sim_config_t
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t, muscl_slope, muscl_limit, muscl_kind, gaspos_mode, &
       front_cell, head_cell
  implicit none
  real(wp), parameter :: PI=acos(-1.0_wp), D=0.05254_wp, G=9.81_wp, TH=0.8_wp, LPHYS=10.0_wp
  integer, parameter :: NL(5)=[25,50,100,200,400]
  type(sim_config_t) :: cfg
  type(pipeline_riser_simulator_t) :: sim
  real(wp) :: err(0:3,5,2,2), ordv, s_, xx
  integer :: im, lim, nm, fails, nchk, mesh
  character(len=8), parameter :: names(0:3)=['FIRST   ','MINMOD  ','VANLEER ','MC      ']
  fails=0;nchk=0;gaspos_mode=0;front_cell=0;head_cell=0
  do mesh=1,2
    do im=1,5
      do lim=0,3
        call divergence_error(NL(im),lim,mesh,err(lim,im,mesh,1),err(lim,im,mesh,2))
      enddo
    enddo
  enddo
  do mesh=1,2
    print '(a,a)','order of the spatial operator, mesh ',trim(merge('uniform  ','stretched',mesh==1))
    do lim=0,3
      print '(2x,a8,a,5es11.3)',names(lim),' max|e|:',err(lim,:,mesh,1)
      print '(2x,a8,a,5es11.3)',names(lim),'  L1|e|:',err(lim,:,mesh,2)
      do nm=1,2
        ordv=log(err(lim,4,mesh,nm)/err(lim,5,mesh,nm))/log(2.0_wp)
        print '(4x,a,a,f6.3,a,f6.3)',trim(merge('max','L1 ',nm==1)),' order N=100->200: ', &
          log(err(lim,3,mesh,nm)/err(lim,4,mesh,nm))/log(2.0_wp),'  N=200->400: ',ordv
        if(lim==0)call check(abs(ordv-1.0_wp)<0.15_wp,'first order: observed order 1',lim)
        if(lim>=2.and.nm==2)call check(abs(ordv-2.0_wp)<0.2_wp,'MUSCL van Leer / MC: observed L1 order 2',lim)
        if(lim==1.and.nm==2)call check(ordv>1.7_wp,'MUSCL minmod: observed L1 order >= 1.7',lim)
      enddo
    enddo
  enddo
  call uniform_state()
  call limiter_bounds()
  call slope_derivative()
  call refusals()
  if(fails/=0)then
    print '(a,i0,a,i0)','FAIL: test_muscl: checks ',nchk,'  failures ',fails
    error stop 1
  endif
  print '(a,i0,a)','PASS ',nchk,' checks: test_muscl'
contains
  subroutine setup(n,mesh)
    integer,intent(in)::n,mesh
    integer::i
    real(wp)::w(n),x
    cfg%omega_u=.53_wp;cfg%omega_rho=997.05_wp;cfg%omega_P=101325.0_wp
    cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P);cfg%nCg=343.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
    cfg%nrho_l0=1;cfg%nP_l0=1
    cfg%D_H=D;cfg%AREA=PI*D*D/4;cfg%eps=4.6e-5_wp;cfg%G=G;cfg%Lr=12.546253993197080_wp
    cfg%mu_l=.00089_wp;cfg%mu_g=.0000185_wp;cfg%sigma=.0728_wp
    cfg%tol=1e-13_wp;cfg%tola=1e-13_wp;cfg%maxit=100
    cfg%N_pipe=0;cfg%num_dummy_cells=1;cfg%nCells=n+2
    cfg%closure_pipe=STRATIFIED;cfg%closure_riser=BENDIKSEN;cfg%junction_model='MATCHED'
    if(allocated(cfg%cell_width))deallocate(cfg%cell_width)
    if(allocated(cfg%thetav))deallocate(cfg%thetav)
    allocate(cfg%cell_width(n+2),cfg%thetav(n+2))
    do i=1,n
      x=(i-0.5_wp)/n
      w(i)=1.0_wp
      if(mesh==2)w(i)=1.0_wp+0.5_wp*sin(PI*x)   ! smooth stretching, ratio of neighbours 1 + O(1/n)
    enddo
    w=w/sum(w)*LPHYS/cfg%Lr
    cfg%cell_width(2:n+1)=w;cfg%cell_width(1)=w(1);cfg%cell_width(n+2)=w(n)
    cfg%thetav=TH
    call sim%init(cfg)
  end subroutine
  subroutine profile(s,u)
    !! smooth two-phase state at nondimensional position s: alpha, p, u_l monotone, Bendiksen branch Fr < 3.5
    real(wp),intent(in)::s
    real(wp),intent(out)::u(3)
    real(wp)::x,al,p,ul
    integer::code
    x=s*cfg%Lr/LPHYS
    al=0.10_wp+0.15_wp*x+0.05_wp*x*x
    p=(2.6e5_wp-0.6e5_wp*x)/cfg%omega_P
    ul=(0.6_wp+0.8_wp*x)/cfg%omega_u
    call make_state(al,p,ul,u,code)
    if(code/=0)error stop 'profile state'
  end subroutine
  subroutine make_state(alpha,p,ul,uo,code)
    real(wp),intent(in)::alpha,p,ul
    real(wp),intent(out)::uo(3)
    integer,intent(out)::code
    real(wp)::rl,rg,vv(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1
    integer::j
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    uo=[(1-alpha)*rl,alpha*rg,(1-alpha)*rl*ul]
    m0=uo(3);call sim%point_state(uo,TH,vv,f,s,a,ds,code,.false.,BENDIKSEN);if(code/=0)return
    g0=vv(5)-ul;m1=m0*1.01_wp+1e-6_wp
    do j=1,80
      uo(3)=m1;call sim%point_state(uo,TH,vv,f,s,a,ds,code,.false.,BENDIKSEN);if(code/=0)return
      g1=vv(5)-ul
      if(abs(g1)<1e-15_wp.or.g1==g0)exit
      m2=m1-g1*(m1-m0)/(g1-g0);m0=m1;g0=g1;m1=m2
    enddo
  end subroutine
  function flux_of(s) result(f)
    real(wp),intent(in)::s
    real(wp)::f(3),u(3),vv(6),ss(3),a(3,3),ds(3,3)
    integer::code
    call profile(s,u)
    call sim%point_state(u,TH,vv,f,ss,a,ds,code,.false.,BENDIKSEN)
    if(code/=0)error stop 'flux_of'
  end function
  subroutine divergence_error(n,lim,mesh,emax,el1)
    integer,intent(in)::n,lim,mesh
    real(wp),intent(out)::emax,el1
    real(wp),allocatable::U(:,:),sc(:),fh(:,:)
    real(wp)::ua(3),ub(3),fm(3),fp(3),sig(3,2),dsg(3,3),de(3),dex(3),dd,sca(3),il(3),ir(3)
    logical::ok1,ok2
    integer::i,code
    call setup(n,mesh)
    muscl_kind=max(lim,1)
    allocate(U(n+2,3),sc(n+2),fh(3,n+1))
    sc(2)=0.5_wp*cfg%cell_width(2)
    do i=3,n+1
      sc(i)=sc(i-1)+0.5_wp*(cfg%cell_width(i-1)+cfg%cell_width(i))
    enddo
    do i=2,n+1
      call profile(sc(i),U(i,:))
    enddo
    U(1,:)=U(2,:);U(n+2,:)=U(n+1,:)
    do i=2,n
      ua=U(i,:);ub=U(i+1,:)
      if(lim>0)then
        call muscl_slope(sim,U,i,sig(:,1),dsg,ok1,incl=il,incr=ir)
        if(ok1)ua=U(i,:)+ir
        call muscl_slope(sim,U,i+1,sig(:,2),dsg,ok2,incl=il,incr=ir)
        if(ok2)ub=U(i+1,:)-il
      endif
      call sim%face_pair(ua,ub,TH,TH,fm,fp,code)
      if(code/=0)error stop 'face_pair'
      fh(:,i)=fm
    enddo
    emax=0;el1=0
    sca=[1.0_wp,maxval(U(2:n+1,2)),maxval(abs(U(2:n+1,3)))]
    dd=1e-3_wp*LPHYS/cfg%Lr
    do i=5,n-2
      de=(fh(:,i)-fh(:,i-1))/cfg%cell_width(i)
      dex=(-flux_of(sc(i)+2*dd)+8*flux_of(sc(i)+dd)-8*flux_of(sc(i)-dd)+flux_of(sc(i)-2*dd))/(12*dd)
      emax=max(emax,maxval(abs(de-dex)/sca))
      el1=el1+cfg%cell_width(i)*maxval(abs(de-dex)/sca)
    enddo
  end subroutine
  subroutine uniform_state()
    real(wp),allocatable::U(:,:)
    real(wp)::sig(3),dsg(3,3),u0(3),f1(3),f2(3),fp(3),ua(3),ub(3)
    logical::ok
    integer::i,code,lim
    call setup(20,1)
    allocate(U(22,3))
    call profile(0.3_wp,u0)
    do i=1,22
      U(i,:)=u0
    enddo
    do lim=1,3
      muscl_kind=lim
      do i=3,20
        call muscl_slope(sim,U,i,sig,dsg,ok)
        call check(ok.and.all(sig==0.0_wp),'uniform state: zero slope',lim)
        ua=U(i,:)+0.5_wp*cfg%cell_width(i)*sig;ub=U(i+1,:)
        call sim%face_pair(U(i,:),U(i+1,:),TH,TH,f1,fp,code)
        call sim%face_pair(ua,ub,TH,TH,f2,fp,code)
        call check(all(f1==f2),'uniform state: MUSCL flux identical to first order',lim)
      enddo
    enddo
  end subroutine
  subroutine limiter_bounds()
    real(wp),allocatable::U(:,:)
    real(wp)::sig(3),dsg(3,3),r(3),fl(3),fr(3),mn,mx,il(3),ir(3),tol
    logical::ok
    integer::i,k,lim,trial,seed(8)
    call setup(30,1)
    allocate(U(32,3))
    seed=12345;call random_seed(put=seed)
    do trial=1,200
      do i=1,32
        call random_number(r)
        U(i,1)=0.5_wp+r(1);U(i,2)=10.0_wp**(-30.0_wp*r(2));U(i,3)=r(3)-0.5_wp
      enddo
      do lim=1,3
        muscl_kind=lim
        do i=3,30
          call muscl_slope(sim,U,i,sig,dsg,ok,incl=il,incr=ir)
          if(.not.ok)cycle
          fl=U(i,:)-il;fr=U(i,:)+ir
          do k=1,3
            mn=minval(U(i-1:i+1,k));mx=maxval(U(i-1:i+1,k));tol=4*spacing(maxval(abs(U(i-1:i+1,k))))
            call check(fl(k)>=mn-tol.and.fl(k)<=mx+tol.and.fr(k)>=mn-tol.and.fr(k)<=mx+tol, &
              'face values inside the stencil range (rounding of the largest value)',lim)
          enddo
          call check(fl(2)>=0.0_wp.and.fr(2)>=0.0_wp,'reconstructed gas mass non-negative (exact, floating point)',lim)
          call check(abs((fl(2)+fr(2))-2*U(i,2))<=8*spacing(maxval(U(i-1:i+1,2))),'the two face values sum to 2 U_i',lim)
        enddo
      enddo
    enddo
  end subroutine
  subroutine slope_derivative()
    real(wp),allocatable::U(:,:)
    real(wp)::sig(3),dsg(3,3),sp(3),sm(3),dd(3,3),h,r(3)
    logical::ok
    integer::i,j,k,lim,trial
    real(wp)::mx
    call setup(10,2)
    allocate(U(12,3))
    mx=0
    do trial=1,50
      do i=1,12
        call random_number(r)
        U(i,1)=0.5_wp+0.1_wp*i+0.05_wp*r(1);U(i,2)=0.01_wp*i+0.004_wp*r(2);U(i,3)=0.1_wp*i*i+0.05_wp*r(3)
      enddo
      do lim=1,3
        muscl_kind=lim
        i=6
        call muscl_slope(sim,U,i,sig,dsg,ok)
        do j=1,3
          do k=1,3
            h=1e-7_wp*max(abs(U(i-2+j,k)),1e-3_wp)
            U(i-2+j,k)=U(i-2+j,k)+h;call muscl_slope(sim,U,i,sp,dd,ok)
            U(i-2+j,k)=U(i-2+j,k)-2*h;call muscl_slope(sim,U,i,sm,dd,ok)
            U(i-2+j,k)=U(i-2+j,k)+h
            ! skip a column across which the limiter switches branch
            if(abs((sp(k)-sm(k))/(2*h)-dsg(k,j))>1e-5_wp*max(1.0_wp,abs(dsg(k,j))))then
              call muscl_slope(sim,U,i,sig,dd,ok)
              if(abs(sp(k)-sig(k)-(sig(k)-sm(k)))>1e-6_wp*max(abs(sp(k)-sig(k)),1e-12_wp))cycle
            endif
            mx=max(mx,abs((sp(k)-sm(k))/(2*h)-dsg(k,j))/max(1.0_wp,abs(dsg(k,j))))
          enddo
        enddo
      enddo
    enddo
    print '(a,es10.3)','slope derivative against central differences (smooth branches): max relative difference ',mx
    call check(mx<1e-5_wp,'slope derivative')
  end subroutine
  subroutine refusals()
    real(wp),allocatable::U(:,:)
    real(wp)::sig(3),dsg(3,3),u0(3)
    logical::ok
    integer::i,sd
    call setup(20,1)
    allocate(U(22,3))
    do i=1,22
      call profile(0.02_wp*i,u0);U(i,:)=u0
    enddo
    call muscl_slope(sim,U,2,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==2,'boundary cell: one-sided slope toward the interior')
    call muscl_slope(sim,U,21,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==1,'boundary cell: one-sided slope toward the interior')
    head_cell=10
    call muscl_slope(sim,U,9,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'neighbour of a tracked cell: zero slope')
    call muscl_slope(sim,U,10,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'tracked cell: no slope')
    call muscl_slope(sim,U,13,sig,dsg,ok);call check(ok,'two cells away from a tracked cell: slope')
    head_cell=0
    cfg%N_pipe=8;call sim%init(cfg)
    call muscl_slope(sim,U,9,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'last pipe cell: zero slope')
    call muscl_slope(sim,U,10,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'first riser cell: zero slope')
    U(15,2)=0.0_wp;cfg%N_pipe=0;call sim%init(cfg)
    call muscl_slope(sim,U,14,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'neighbour without gas: zero slope')
    call muscl_slope(sim,U,15,sig,dsg,ok,side=sd);call check(.not.ok.and.sd==0,'cell without gas: no slope')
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
end program test_muscl
