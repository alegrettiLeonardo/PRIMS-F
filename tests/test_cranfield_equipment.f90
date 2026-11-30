program test_cranfield_equipment
  !! Round 25 (P2.1-P2.3): separator_model='CRANFIELD' (S104 + S101 with level and pressure control) of
  !! module_feed_contracts, verified against closed forms and independent references.
  !!  1. S104 geometry (Montgomery 2002 p. 53): total volume pi a^2 (H + 4b/3), lower-end volume 2/3 pi a^2 b, area
  !!     continuity at the joints, area = dV/dz (central differences), inverse level(V) round trip;
  !!  2. controller step: P, PI, saturated branches (implicit equation solved to round-off, consistency v >= 1 / <= 0),
  !!     continuity of the integral state across the saturation boundary, actuator and derivative filter closed forms;
  !!  3. coupled S104 + S101: the equilibrium of the deck is a fixed point (residual at round-off, p1 = psp, level at the
  !!     set point, valve flows = deck flows) and persists over 50 steps;
  !!  4. conservation of the system inventory (S104 gas + liquid, S101 gas) against the cumulative discrete in/out flows
  !!     of the same scheme, during a liquid slug and a gas surge, backward Euler and BDF2;
  !!  5. temporal order with smooth forcing (no saturation): backward Euler 1, BDF2 2 (reference: BDF2 at dt/32);
  !!  6. anti-windup: long saturation leaves the integral state bounded at the back-calculation equilibrium;
  !!  7. flooding is reported (EQ_SEP_FLOODED), never clipped; 8. exit-remap transfer into S104.
  use mod_kinds,only:wp
  use module_config,only:sim_config_t
  use module_feed_contracts
  implicit none
  type(sim_config_t)::cfg
  real(wp)::a,b,H,vs,z,v,d,e,xI,ef,vv,u,y,c,mref,lref,ps,g,gs,f(3),ord,s0,inc(3),ref(3),tt,ti,kp,xin
  real(wp)::x0a(3),z3(3)=0.0_wp,err(6,2,3),out3(3),dbg_it,dbg_dp
  integer::n,st,i,j,lev,nst,sch
  n=0
  call base_cfg()
  call equipment_init(cfg,st);call check(st==0,'init CRANFIELD')
  ! ---------------- 1. geometry ----------------
  a=0.25_wp;H=0.5_wp;b=0.0762_wp
  vs=acos(-1.0_wp)*a*a*(H+4*b/3)
  call close(s104_vol(2*b+H),vs,4*epsilon(1.0_wp),'S104 total volume pi a^2 (H + 4b/3)')
  call close(vs,0.11812_wp,1e-4_wp,'S104 volume = 0.11812 m3 (Montgomery geometry)')
  call close(s104_vol(b),2*acos(-1.0_wp)*a*a*b/3,4*epsilon(1.0_wp),'lower end volume 2/3 pi a^2 b')
  call close(cran_coef(5),vs,4*epsilon(1.0_wp),'init: Vs of the geometry')
  do i=1,2
    z=merge(b,b+H,i==1)
    call close(s104_area(z*(1-1e-13_wp)),s104_area(z*(1+1e-13_wp)),1e-11_wp,'area continuous at the joints')
  enddo
  do i=1,39
    z=(2*b+H)*i/40.0_wp;d=1e-6_wp
    if(abs(z-b)<2*d.or.abs(z-b-H)<2*d)cycle
    call close(s104_area(z),(s104_vol(z+d)-s104_vol(z-d))/(2*d),1e-8_wp,'area = dV/dz')
    call close(s104_level(s104_vol(z)),z,1e-13_wp,'level(V(z)) = z')
  enddo
  call close(s104_level(1e-9_wp*vs),0.0_wp+s104_level(1e-9_wp*vs),0.0_wp,'level near the bottom defined')
  call check(s104_level(1e-9_wp*vs)>0.0_wp.and.s104_level(1e-9_wp*vs)<b,'level near the bottom in the lower end')
  ! ---------------- 2. controller step ----------------
  kp=2.0_wp;ti=60.0_wp;tt=60.0_wp
  call ctrl_step(0.1_wp,kp,0.0_wp,0.0_wp,0.0_wp,0.0_wp,0.5_wp,0.0_wp,1.0_wp,[0.0_wp,0.0_wp,0.5_wp],[0.0_wp,0.0_wp,0.0_wp], &
    xI,ef,vv,u,y)
  call close(u,0.7_wp,4*epsilon(1.0_wp),'P: u = u0 + Kp e')
  call ctrl_step(0.1_wp,kp,ti,0.0_wp,0.0_wp,tt,0.5_wp,0.0_wp,1.0_wp,[0.3_wp,0.0_wp,0.5_wp],[0.0_wp,0.0_wp,0.0_wp],xI,ef,vv,u,y)
  call close(xI,0.4_wp,4*epsilon(1.0_wp),'PI: xI = xI0 + dt e');call close(u,0.5_wp+kp*(0.1_wp+0.4_wp/ti),4*epsilon(1.0_wp),'PI: u')
  do i=1,2
    e=merge(0.4_wp,-0.4_wp,i==1)
    call ctrl_step(e,kp,ti,0.0_wp,0.0_wp,tt,0.5_wp,0.0_wp,2.0_wp,[1.0_wp,0.0_wp,0.5_wp],[0.0_wp,0.0_wp,0.0_wp],xI,ef,vv,u,y)
    c=ti/(kp*tt)
    call check(abs(xI-1.0_wp-2.0_wp*(e+c*(u-vv)))<=8*epsilon(1.0_wp)*max(1.0_wp,abs(xI)),'saturated: residual at round-off')
    call check(merge(vv>=1.0_wp,vv<=0.0_wp,i==1),'saturated: branch consistent')
    call check(u==merge(1.0_wp,0.0_wp,i==1),'saturated: travel limit')
  enddo
  ! continuity of xI across the upper saturation boundary: v(e*) = 1 for the unsaturated branch
  e=(1.0_wp-0.5_wp-kp*(1.0_wp+2.0_wp*0.0_wp)/ti)/(kp+kp*2.0_wp/ti)
  x0a=[1.0_wp,0.0_wp,0.5_wp]
  call ctrl_step(e*(1-1e-10_wp),kp,ti,0.0_wp,0.0_wp,tt,0.5_wp,0.0_wp,2.0_wp,x0a,z3,xin,ef,vv,u,y)
  call ctrl_step(e*(1+1e-10_wp),kp,ti,0.0_wp,0.0_wp,tt,0.5_wp,0.0_wp,2.0_wp,x0a,z3,xI,ef,vv,u,y)
  call close(xI,xin,1e-8_wp,'integral state continuous across saturation')
  x0a=[0.0_wp,0.05_wp,0.4_wp]
  call ctrl_step(0.2_wp,kp,0.0_wp,3.0_wp,0.5_wp,0.0_wp,0.5_wp,4.0_wp,1.0_wp,x0a,z3,xI,ef,vv,u,y)
  call close(ef,(0.05_wp+0.2_wp/0.5_wp)/(1+1/0.5_wp),4*epsilon(1.0_wp),'derivative filter (implicit)')
  call close(vv,0.5_wp+kp*(0.2_wp+3.0_wp*(0.2_wp-ef)/0.5_wp),4*epsilon(1.0_wp),'PD output')
  call close(y,(0.4_wp+u/4.0_wp)/(1+1/4.0_wp),4*epsilon(1.0_wp),'actuator (implicit)')
  ! ---------------- 3. equilibrium of the deck ----------------
  ps=cfg%nPs*cfg%omega_P;mref=cfg%mug*cfg%AREA*cfg%omega_rho*cfg%omega_u;lref=cfg%mul*cfg%AREA*cfg%omega_rho*cfg%omega_u
  call equipment_init(cfg,st);call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.5_wp,.false.)
  f=[lref,mref,0.0_wp]/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
  call separator_residual(cfg%nPs,f,g,gs,st);call check(st==0,'equilibrium residual')
  call check(abs(g)<=64*epsilon(1.0_wp)*gs,'equilibrium: S104 gas balance at round-off')
  call close(cran_sol(2),cran_coef(4),1e-13_wp,'equilibrium: p1 = psp')
  call close(cran_sol(3),0.0762_wp+0.5_wp*0.5_wp,1e-12_wp,'equilibrium: level at the set point')
  call close(cran_sol(11),lref,1e-12_wp,'equilibrium: V126 flow = deck liquid flow')
  call close(cran_sol(13),mref,1e-12_wp,'equilibrium: vent flow = deck gas flow')
  call close(cran_sol(12),mref,1e-12_wp,'equilibrium: gas line flow = deck gas flow')
  do j=1,50
    call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.5_wp,.false.)
    call solve_sep([lref,mref,0.0_wp]);call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
  enddo
  call close(sep_p,ps,1e-12_wp,'equilibrium persists: p4');call close(cran_x(9),cran_coef(4),1e-12_wp,'equilibrium persists: p1')
  ! ---------------- 4. conservation, slug and gas surge ----------------
  do sch=1,2
    call equipment_init(cfg,st);s0=sep_Mg+sep_Ml;inc=0
    do j=1,400
      tt=0.25_wp*j
      ref=[lref*merge(2.5_wp,0.2_wp,tt>20.and.tt<35),mref*merge(12.0_wp,0.3_wp,tt>45.and.tt<50),0.0_wp]
      if(sch==2.and.j>1)then
        call equipment_begin_step(1.0_wp/3.0_wp);call equipment_set_attempt(0.25_wp*2.0_wp/3.0_wp,.true.)
        call solve_sep(ref);call equipment_snapshot(2)
        inc=0.25_wp*2.0_wp/3.0_wp*[ref(1)+ref(2)-cran_acc(11)-cran_acc(13),0.0_wp,0.0_wp]+inc/3.0_wp
      else
        call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.25_wp,.false.)
        call solve_sep(ref);call equipment_snapshot(2)
        inc=0.25_wp*[ref(1)+ref(2)-cran_acc(11)-cran_acc(13),0.0_wp,0.0_wp]
      endif
      call equipment_commit([0.0_wp,0.0_wp])
      s0=s0+inc(1)
    enddo
    call close(sep_Mg+sep_Ml,s0,1e-12_wp,'system inventory = cumulative discrete in - out')
    write(*,'(a,i1,a,es11.3,a,2f8.4,a,f9.5,a,f8.4)')'scheme ',sch,' balance ',abs(sep_Mg+sep_Ml-s0)/s0,' p4,p1 (bar) ', &
      sep_p/1e5_wp,cran_x(9)/1e5_wp,' level (m) ',s104_level(cran_x(2)/liquid_density_si(sep_p)),' yL ',cran_x(6)
  enddo
  ! ---------------- 5. temporal order (smooth forcing, no saturation) ----------------
  do sch=1,2
    do lev=1,6
      call run_smooth(sch,2**(lev+3),out3)
      err(lev,sch,:)=out3
      write(*,'(a,2i3,3es26.17,a,2es12.4)')'raw ',sch,lev,out3,' maxit/minDp ',dbg_it,dbg_dp
    enddo
  enddo
  call run_smooth(2,16384,ref)
  do sch=1,2
    do lev=1,6
      err(lev,sch,:)=abs(err(lev,sch,:)-ref)
    enddo
    do i=1,3
      ord=log(err(5,sch,i)/err(6,sch,i))/log(2.0_wp)
      write(*,'(a,i1,a,i1,a,6es10.2,a,f6.3,a,f6.3)')'order scheme ',sch,' var ',i,' err ',err(:,sch,i),' order ',ord, &
        ' mean order (levels 2-6) ',log(err(2,sch,i)/err(6,sch,i))/log(16.0_wp)
    enddo
  enddo
  do sch=1,2
    do i=1,3
      ! last pair of levels (dt 0.156 -> 0.078 s): the backward-Euler error of p1 changes sign near dt = 5 s
      ord=log(err(5,sch,i)/err(6,sch,i))/log(2.0_wp)
      call check(ord>merge(0.85_wp,1.85_wp,sch==1).and.ord<merge(1.15_wp,2.2_wp,sch==1),'temporal order (p4, p1, level)')
    enddo
  enddo
  ! ---------------- 6. anti-windup ----------------
  cfg%cran_lc_tt_s=2.0_wp;call equipment_init(cfg,st)
  do j=1,600
    call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.25_wp,.false.)
    call solve_sep([2.2_wp*lref,mref,0.0_wp]);call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
  enddo
  call check(cran_acc(15)==1.0_wp,'anti-windup: valve fully open');call check(cran_acc(14)>1.0_wp,'anti-windup: v > 1')
  ! back-calculation equilibrium: e + Ti/(Kp Tt) (1 - v) = 0  ->  v = 1 + e Kp Tt/Ti (bounded integral state; without
  ! anti-windup the integral of e over 150 s would push v far above 1)
  write(*,'(a,3f10.5)')'anti-windup: e, v, 1 + e Kp Tt/Ti = ',cran_acc(4),cran_acc(14),1.0_wp+cran_acc(4)*2.0_wp*2.0_wp/60.0_wp
  call check(abs(cran_acc(14)-(1.0_wp+cran_acc(4)*2.0_wp*2.0_wp/60.0_wp))<=1e-2_wp,'anti-windup: bounded integral state')
  cfg%cran_lc_tt_s=0.0_wp
  ! ---------------- 7. flooding ----------------
  call equipment_init(cfg,st);st=0
  do j=1,2000
    call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.25_wp,.false.)
    f=[40*lref,mref,0.0_wp]/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
    call separator_residual(sep_p/cfg%omega_P,f,g,gs,st)
    if(st/=0)exit
    call solve_sep([40*lref,mref,0.0_wp]);call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
  enddo
  call check(st==EQ_SEP_FLOODED,'flooding reported (not clipped)')
  ! ---------------- 8. exit-remap transfer ----------------
  call equipment_init(cfg,st);call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.1_wp,.false.)
  call solve_sep([lref,mref,0.0_wp]);call equipment_snapshot(2);v=cran_acc(6)
  call equipment_commit([2e-3_wp,1e-5_wp])
  call close(cran_x(1),v+1e-5_wp,4*epsilon(1.0_wp),'exit remap: S104 gas added')
  call close(sep_p,cran_x(1)*cfg%eq_Rg*cfg%eq_Tgas/(cran_coef(5)-cran_x(2)/liquid_density_si(cran_acc(1))),1e-12_wp, &
    'exit remap: S104 pressure of the inventory')
  write(*,'(a,i0,a)')'PASS ',n,' checks test_cranfield_equipment'
contains
  subroutine base_cfg()
    cfg%AREA=acos(-1.0_wp)*0.0525018_wp**2/4;cfg%omega_rho=1000.0_wp;cfg%omega_u=1.0_wp;cfg%omega_P=1.0e5_wp
    cfg%nrho_l0=997.05_wp/cfg%omega_rho;cfg%nP_l0=101325.0_wp/cfg%omega_P;cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
    cfg%mug=2.87e-4_wp/(cfg%AREA*cfg%omega_rho*cfg%omega_u);cfg%mul=1.14_wp/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
    cfg%nPs=2.08e5_wp/cfg%omega_P;cfg%eq_Rg=287.0_wp;cfg%eq_Tgas=292.85_wp;cfg%valve_gamma=1.4_wp
    cfg%nCg=sqrt(287.0_wp*292.85_wp*cfg%omega_rho/cfg%omega_P);cfg%liquid_inlet_basis='MASS';cfg%gas_inlet_basis='MASS'
    cfg%separator_model='CRANFIELD';cfg%separator_downstream_Pa=101325.0_wp;cfg%gas_feed_model='CONSTANT'
    cfg%cran_level_sp=0.5_wp;cfg%cran_lc_kp=2.0_wp;cfg%cran_lc_ti_s=60.0_wp;cfg%cran_lv_tau_s=2.0_wp
    cfg%cran_lv_open_eq=0.5_wp;cfg%cran_ret_dz_m=8.0_wp;cfg%cran_gasline_dp_Pa=2000.0_wp;cfg%cran_s101_gas_m3=1.0_wp
    cfg%cran_pc_kc_perbar=1.0_wp;cfg%cran_pc_ti_s=120.0_wp;cfg%cran_pc_tau_s=5.0_wp;cfg%cran_pc_open_eq=0.4_wp
  end subroutine
  subroutine run_smooth(sch,m,out)
    !! T = 40 s with m steps; forcing ml = l (1 + 0.05 sin(2 pi t/40)), mg = g (1 + 0.3 sin(2 pi t/25)); out: p4, p1, z
    integer,intent(in)::sch,m
    real(wp),intent(out)::out(3)
    real(wp)::h_,t_
    integer::k
    call equipment_init(cfg,st);h_=40.0_wp/m;dbg_it=0;dbg_dp=huge(1.0_wp)
    do k=1,m
      t_=k*h_
      if(sch==2.and.k>1)then
        call equipment_begin_step(1.0_wp/3.0_wp);call equipment_set_attempt(h_*2.0_wp/3.0_wp,.true.)
      else
        call equipment_begin_step(0.0_wp);call equipment_set_attempt(h_,.false.)
      endif
      call solve_sep([lref*(1+0.05_wp*sin(2*acos(-1.0_wp)*t_/40)),mref*(1+0.3_wp*sin(2*acos(-1.0_wp)*t_/25)),0.0_wp])
      call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
      dbg_it=max(dbg_it,cran_acc(24));dbg_dp=min(dbg_dp,cran_acc(1)-cran_acc(2))
      call check(cran_acc(15)>0.0_wp.and.cran_acc(15)<1.0_wp.and.cran_acc(20)>0.0_wp.and.cran_acc(20)<1.0_wp, &
        'smooth forcing: no saturation')
      ! the orifice law is not differentiable at zero flow (sqrt of dp): the order test stays in forward gas-line flow
      call check(cran_acc(1)>cran_acc(2),'smooth forcing: no gas-line reversal')
    enddo
    out=[sep_p,cran_x(9),s104_level(cran_x(2)/liquid_density_si(sep_p))]
  end subroutine
  subroutine solve_sep(fdim)
    !! secant on the S104 pressure for a prescribed inflow (kg/s: liquid, gas, -), as the solver's bflux does
    real(wp),intent(in)::fdim(3)
    real(wp)::ff(3),pa,pb,pc,ga,gb,sa,sb
    integer::it,s1
    ff=fdim/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
    pa=sep_p/cfg%omega_P;call separator_residual(pa,ff,ga,sa,s1);call check(s1==0,'S104 residual')
    if(abs(ga)<=4*epsilon(1.0_wp)*sa)return
    pb=pa*(1+1e-6_wp)
    do it=1,40
      call separator_residual(pb,ff,gb,sb,s1);call check(s1==0,'S104 residual')
      if(abs(gb)<=4*epsilon(1.0_wp)*sb.or.gb==ga)exit
      pc=pb-gb*(pb-pa)/(gb-ga)
      if(abs(pc-pb)<=2*epsilon(1.0_wp)*abs(pb))exit
      pa=pb;ga=gb;pb=pc
    enddo
    call check(it<=40.and.abs(gb)<=64*epsilon(1.0_wp)*sb,'S104 secant converged')
  end subroutine
  subroutine check(ok,what)
    logical,intent(in)::ok
    character(*),intent(in)::what
    n=n+1
    if(.not.ok)then
      write(*,'(2a)')'FAIL ',what;error stop 1
    endif
  end subroutine
  subroutine close(x,y,tol,what)
    real(wp),intent(in)::x,y,tol
    character(*),intent(in)::what
    n=n+1
    if(.not.(abs(x-y)<=tol*max(abs(x),abs(y),tiny(1.0_wp))))then
      write(*,'(2a,3es24.16)')'FAIL ',what,x,y,abs(x-y)/max(abs(x),abs(y));error stop 1
    endif
  end subroutine
end program
