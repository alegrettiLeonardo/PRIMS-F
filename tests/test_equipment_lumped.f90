program test_equipment_lumped
  !! Round 24 (P2.3/P2.4): lumped equipment of module_feed_contracts, verified against closed-form solutions.
  !!  1. isentropic nozzle: choked value (closed form), independence of the downstream pressure below the critical
  !!     ratio, continuity at the critical ratio, subcritical value (independent formula), antisymmetry, derivative
  !!     with respect to the upstream pressure (central differences), equilibrium coefficients of equipment_init;
  !!  2. separator, empty of liquid, choked gas valve, step of the gas inflow: dp/dt = (R T/V)(m_in - K p) has the
  !!     exponential solution; the module's backward Euler converges with order 1 and its BDF2 (same gamma/dt_eff
  !!     as the pipe-riser step) with order 2; the gas inventory closes the discrete balance to round-off;
  !!  3. separator level control (tau_L > 0), step of the liquid inflow: exponential response, order 1 (BE); the
  !!     closed-valve branch (ml_out = 0) never drains and conserves the liquid;
  !!  4. feed volume (VOLUME_VALVE, choked restriction) relaxing from +10 % inventory: exponential, order 1;
  !!     VALVE: m_in(p_in,ref) = deck flow and m_in decreasing in p_in;
  !!  5. exit-remap transfer in equipment_commit: the gas mass is added and p = Mg R T / Vg.
  use mod_kinds,only:wp
  use module_config,only:sim_config_t
  use module_feed_contracts
  implicit none
  type(sim_config_t)::cfg
  real(wp)::R,T,g,rc,psic,m,m1,m2,d,h,a,b,ps,k,tau,pinf,p0,err(3,2),ord,mref,dpsi
  real(wp)::gl,gg
  integer::st,n,i,j,lev,nst,sch
  n=0;R=287.0_wp;T=293.25_wp;g=1.4_wp
  call base_cfg()
  ! ---------------- 1. nozzle ----------------
  call equipment_init(cfg,st);call check(st==0,'init (separator + volume feed)')
  rc=(2/(g+1))**(g/(g-1));psic=sqrt(g*(2/(g+1))**((g+1)/(g-1)))
  m=nozzle_flow(2e-6_wp,3e5_wp,1e5_wp,T)
  call close(m,2e-6_wp*3e5_wp*psic/sqrt(R*T),4e-16_wp,'choked value')
  call close(nozzle_flow(2e-6_wp,3e5_wp,0.5e5_wp,T),m,0.0_wp,'choked: independent of p_down')
  m1=nozzle_flow(2e-6_wp,3e5_wp,3e5_wp*rc*(1-1e-12_wp),T);m2=nozzle_flow(2e-6_wp,3e5_wp,3e5_wp*rc*(1+1e-12_wp),T)
  call close(m1,m2,1e-11_wp,'continuity at the critical ratio')
  a=0.8_wp;m=nozzle_flow(2e-6_wp,3e5_wp,a*3e5_wp,T)
  call close(m,2e-6_wp*3e5_wp/sqrt(R*T)*sqrt(2*g/(g-1)*(a**(2/g)-a**((g+1)/g))),4e-15_wp,'subcritical value')
  call close(nozzle_flow(2e-6_wp,a*3e5_wp,3e5_wp,T),-m,0.0_wp,'antisymmetry')
  do i=1,2
    b=merge(0.8_wp,0.3_wp,i==1)
    m=nozzle_flow(2e-6_wp,3e5_wp,b*3e5_wp,T,dpsi);h=1.0_wp
    d=(nozzle_flow(2e-6_wp,3e5_wp+h,b*3e5_wp,T)-nozzle_flow(2e-6_wp,3e5_wp-h,b*3e5_wp,T))/(2*h)
    call close(dpsi,d,1e-7_wp,'d m / d p_up')
  enddo
  ps=cfg%nPs*cfg%omega_P;mref=cfg%mug*cfg%AREA*cfg%omega_rho*cfg%omega_u
  call close(eq_Cs*nozzle_flow(1.0_wp,ps,cfg%separator_downstream_Pa,T),mref,4e-16_wp,'separator valve: deck flow at Ps')
  call close(eq_Cf*nozzle_flow(1.0_wp,cfg%feed_pressure_Pa,cfg%eq_pin_steady,T),mref,4e-16_wp,'feed valve: deck flow at p_in,ref')
  ! ---------------- 2. separator gas, BE and BDF2 against the exponential ----------------
  k=eq_Cs*psic/sqrt(R*T)                       ! choked valve: m_out = k p
  tau=cfg%separator_volume_m3/(R*T*k);p0=ps;pinf=2*mref/k
  do sch=1,2
    do lev=1,3
      call equipment_init(cfg,st)
      nst=20*2**(lev-1);h=tau/nst
      do j=1,nst
        if(sch==2.and.j>1)then
          call equipment_begin_step(1.0_wp/3.0_wp);call equipment_set_attempt(h*2.0_wp/3.0_wp,.true.)
        else
          call equipment_begin_step(0.0_wp);call equipment_set_attempt(h,.false.)
        endif
        call solve_sep([0.0_wp,2*mref,0.0_wp])
        call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
      enddo
      err(lev,sch)=abs(sep_p-(pinf+(p0-pinf)*exp(-1.0_wp)))/abs(p0-pinf)
    enddo
    ord=log(err(2,sch)/err(3,sch))/log(2.0_wp)
    write(*,'(a,i1,a,3es11.3,a,f6.3)')'separator scheme ',sch,' error ',err(:,sch),' order ',ord
    call check(ord>merge(0.95_wp,1.9_wp,sch==1).and.ord<merge(1.1_wp,2.2_wp,sch==1),'separator gas: temporal order')
    call check(abs(sep_Mg-sep_p*cfg%separator_volume_m3/(R*T))<=8*epsilon(1.0_wp)*sep_Mg,'separator gas: p = Mg R T / V')
  enddo
  ! ---------------- 3. level control ----------------
  cfg%separator_liquid_m3=0.2_wp;cfg%separator_level_tau_s=30.0_wp;cfg%mul=1.0_wp/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
  do lev=1,3
    call equipment_init(cfg,st);nst=20*2**(lev-1);h=30.0_wp/nst;m=eq_Msl_ref
    do j=1,nst
      call equipment_begin_step(0.0_wp);call equipment_set_attempt(h,.false.)
      call solve_sep([2.0_wp,mref,0.0_wp]);call equipment_snapshot(2);call equipment_commit([0.0_wp,0.0_wp])
    enddo
    err(lev,1)=abs(sep_Ml-(m+30.0_wp*(2.0_wp-1.0_wp)*(1-exp(-1.0_wp))))/(30.0_wp*1.0_wp)
  enddo
  ord=log(err(2,1)/err(3,1))/log(2.0_wp)
  write(*,'(a,3es11.3,a,f6.3)')'level control error ',err(:,1),' order ',ord
  call check(ord>0.95_wp.and.ord<1.1_wp,'level control: order 1 (BE)')
  call equipment_init(cfg,st);m=sep_Ml
  do j=1,200
    call equipment_begin_step(0.0_wp);call equipment_set_attempt(1.0_wp,.false.)
    call solve_sep([0.0_wp,mref,0.0_wp]);call equipment_snapshot(2)
    call check(acc_sep(8)>=0.0_wp,'closed valve: ml_out >= 0')
    m=m-acc_sep(8)*1.0_wp;call equipment_commit([0.0_wp,0.0_wp])
  enddo
  call close(sep_Ml,m,64*epsilon(1.0_wp),'closed valve: liquid balance')
  call check(sep_Ml>0.0_wp,'closed valve: inventory stays positive')
  ! ---------------- 4. feed volume ----------------
  cfg%separator_model='CONSTANT';cfg%separator_level_tau_s=0.0_wp
  k=psic/sqrt(R*T)
  do lev=1,3
    call equipment_init(cfg,st);tau=cfg%feed_volume_m3/(R*T*eq_Cf*k);p0=1.1_wp*cfg%feed_pressure_Pa
    feed_M=1.1_wp*feed_M;feed_M1=feed_M;feed_p=p0
    nst=20*2**(lev-1);h=tau/nst
    do j=1,nst
      call equipment_begin_step(0.0_wp);call equipment_set_attempt(h,.false.)
      call inlet_mass_fluxes(cfg%eq_pin_steady/cfg%omega_P,cfg,gl,gg,st);call check(st==0,'feed solve')
      call equipment_snapshot(1);call equipment_commit([0.0_wp,0.0_wp])
    enddo
    err(lev,1)=abs(feed_p-(cfg%feed_pressure_Pa+(p0-cfg%feed_pressure_Pa)*exp(-1.0_wp)))/abs(p0-cfg%feed_pressure_Pa)
  enddo
  ord=log(err(2,1)/err(3,1))/log(2.0_wp)
  write(*,'(a,3es11.3,a,f6.3)')'feed volume error ',err(:,1),' order ',ord
  call check(ord>0.95_wp.and.ord<1.1_wp,'feed volume: order 1 (BE)')
  call close(feed_M,feed_p*cfg%feed_volume_m3/(R*T),8*epsilon(1.0_wp),'feed: p = M R T / V')
  cfg%gas_feed_model='VALVE';cfg%eq_pin_steady=3.0e5_wp;cfg%feed_pressure_Pa=3.4e5_wp
  call equipment_init(cfg,st);call equipment_set_attempt(0.1_wp,.false.)
  call inlet_mass_fluxes(3.0e5_wp/cfg%omega_P,cfg,gl,gg,st)
  call close(gg*cfg%AREA*cfg%omega_rho*cfg%omega_u,mref,4e-16_wp,'VALVE: deck flow at p_in,ref')
  call inlet_mass_fluxes(3.1e5_wp/cfg%omega_P,cfg,gl,m1,st)
  call check(m1<gg,'VALVE: flow decreases with the inlet pressure')
  call inlet_mass_fluxes(3.5e5_wp/cfg%omega_P,cfg,gl,m1,st)
  call check(st==EQ_FEED_REVERSE,'VALVE: reverse flow refused')
  ! ---------------- 5. exit-remap transfer ----------------
  cfg%gas_feed_model='CONSTANT';cfg%separator_model='DYNAMIC';cfg%separator_liquid_m3=0.0_wp
  call equipment_init(cfg,st);call equipment_begin_step(0.0_wp);call equipment_set_attempt(0.1_wp,.false.)
  call solve_sep([0.0_wp,mref,0.0_wp]);call equipment_snapshot(2);m=acc_sep(2)
  call equipment_commit([0.0_wp,1e-4_wp])
  call close(sep_Mg,m+1e-4_wp,0.0_wp,'exit remap: gas added')
  call close(sep_p,sep_Mg*R*T/cfg%separator_volume_m3,4*epsilon(1.0_wp),'exit remap: pressure of the inventory')
  write(*,'(a,i0,a)')'PASS ',n,' checks test_equipment_lumped'
contains
  subroutine base_cfg()
    cfg%AREA=acos(-1.0_wp)*0.05254_wp**2/4;cfg%omega_rho=1000.0_wp;cfg%omega_u=1.0_wp;cfg%omega_P=1.0e5_wp
    cfg%nrho_l0=997.05_wp/cfg%omega_rho;cfg%nP_l0=101325.0_wp/cfg%omega_P;cfg%nCl=1498.0_wp*sqrt(cfg%omega_rho/cfg%omega_P)
    cfg%mug=2.87e-4_wp/(cfg%AREA*cfg%omega_rho*cfg%omega_u);cfg%mul=1.2_wp/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
    cfg%nPs=2.08e5_wp/cfg%omega_P;cfg%eq_Rg=287.0_wp;cfg%eq_Tgas=293.25_wp;cfg%valve_gamma=1.4_wp
    cfg%nCg=sqrt(287.0_wp*293.25_wp*cfg%omega_rho/cfg%omega_P);cfg%liquid_inlet_basis='MASS';cfg%gas_inlet_basis='MASS'
    cfg%separator_model='DYNAMIC';cfg%separator_volume_m3=0.3_wp;cfg%separator_liquid_m3=0.0_wp
    cfg%separator_level_tau_s=0.0_wp;cfg%separator_downstream_Pa=101325.0_wp
    cfg%gas_feed_model='VOLUME_VALVE';cfg%feed_pressure_Pa=4.0e5_wp;cfg%feed_volume_m3=0.05_wp;cfg%eq_pin_steady=1.5e5_wp
  end subroutine
  subroutine solve_sep(fdim)
    !! secant on the separator pressure for a prescribed inflow (kg/s: liquid, gas, -), as the solver's bflux does
    real(wp),intent(in)::fdim(3)
    real(wp)::f(3),pa,pb,pc,ga,gb,sa,sb
    integer::it,s1
    f=fdim/(cfg%AREA*cfg%omega_rho*cfg%omega_u)
    pa=sep_p/cfg%omega_P;call separator_residual(pa,f,ga,sa,s1);call check(s1==0,'separator residual')
    if(abs(ga)<=64*epsilon(1.0_wp)*sa)return
    pb=pa*(1+1e-6_wp)
    do it=1,40
      call separator_residual(pb,f,gb,sb,s1)
      if(abs(gb)<=64*epsilon(1.0_wp)*sb)exit
      pc=pb-gb*(pb-pa)/(gb-ga);pa=pb;ga=gb;pb=pc
    enddo
    call check(it<=40,'separator secant converged')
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
