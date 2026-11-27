module module_feed_contracts
  !! SI input contracts. No thermodynamic gamma is used in an isothermal EOS.
  use mod_kinds,only:wp
  use module_config,only:sim_config_t
  use,intrinsic::ieee_arithmetic,only:ieee_is_finite,ieee_value,ieee_quiet_nan
  implicit none
  private
  real(wp),parameter,public::FLOW_UNSET=-huge(1.0_wp)
  integer,parameter,public::FEED_INVALID=120,FEED_CONFLICT=121,FEED_REQUIRED=122
  type,public::feed_contract_t
    character(16)::liquid_mode='MASS',gas_mode='MASS'
    real(wp)::liquid_mass=0,gas_mass=0,liquid_j=0,gas_j=0
  end type
  public::gas_eos_coefficient,resolve_feed,inlet_mass_fluxes,separator_np
  ! Round 23 (inlet_gas_table / separator_pressure_table): values of the current step (new time level), set by
  ! the time loop before the Newton iterations of each attempt; non-dimensional like cfg%mug and cfg%nPs
  logical,save,public::bc_tab_gas_on=.false.,bc_tab_ps_on=.false.
  real(wp),save,public::bc_mug_now=0,bc_nps_now=0
  ! ---------------- Round 24 (opt-in): lumped equipment at the boundaries ----------------
  ! Separator at the riser outlet: rigid vessel of volume Vs holding a liquid mass Ml (liquid EOS of the deck at p)
  ! and a gas mass Mg (ideal gas at Ts):  p = Mg R Ts / (Vs - Ml/rho_l(p)).  Gas leaves through a restriction to
  ! pdown (isentropic nozzle, choked or subcritical); liquid leaves through the level-control valve:
  !   tau_L = 0: ideal level control (liquid outflow = liquid inflow, Ml constant);
  !   tau_L > 0: proportional control  ml_out = max(0, ml_ref + (Ml - Ml_ref)/tau_L)  (a closed valve does not pump).
  ! Gas feed at the pipe inlet: VALVE: m_in = Cf Phi(p_R, p_in, Tf) from a reservoir at constant p_R;
  ! VOLUME_VALVE: volume Vf at Tf filled at the constant supply m_sup (gas mass flow of the deck) and emptied through
  ! the same restriction. The valve coefficients C = Cd A follow from the equilibrium of the deck: the mean gas mass
  ! flow leaves the separator at Ps and enters the pipe at the reference inlet pressure. Nothing is fitted.
  ! Time discretization = the scheme of the pipe-riser step (same gamma and dt_eff of BDF2, or backward Euler):
  !   M - M^n - gamma (M^n - M^{n-1}) - dt_eff (inflow - outflow) = 0,   flows of the new time level.
  ! The separator pressure is the root of this balance solved INSIDE the outlet boundary flux (static condensation of
  ! one scalar unknown): the outlet face flux of the residual and the inflow of the vessel are the same number, and
  ! the finite-difference boundary Jacobian of the pipe-riser residual contains d(p_s)/dU.
  integer,parameter,public::EQ_SEP_NOROOT=9712,EQ_SEP_FLOODED=9713,EQ_SEP_INVALID=9714,EQ_FEED_REVERSE=9721, &
    EQ_FEED_NOROOT=9722
  logical,save,public::sep_dyn_on=.false.,feed_dyn_on=.false.,eq_assembling=.false.
  integer,save,public::feed_kind=0
  real(wp),save,public::sep_p_try=0.0_wp  ! nondimensional separator pressure returned by separator_np
  real(wp),save,public::eq_Cs=0,eq_Cf=0,eq_Ts=0,eq_Tf=0,eq_mg_ref=0,eq_ml_ref=0,eq_Msg_ref=0,eq_Msl_ref=0
  real(wp),save::eq_R=0,eq_gam=1.4_wp,eq_pdown=0,eq_Vs=0,eq_tauL=0,eq_pR=0,eq_Vf=0
  real(wp),save::sc_m=1,sc_p=1,sc_rho=1,e_nrho_l0=0,e_nP_l0=0,e_nCl=1
  ! accepted states of time level n and n-1 (SI: kg, Pa)
  real(wp),save,public::sep_Mg=0,sep_Ml=0,sep_Mg1=0,sep_Ml1=0,sep_p=0,feed_M=0,feed_M1=0,feed_p=0
  real(wp),save::eq_dt=0,eq_gam_h=0
  logical,save::eq_hist=.false.
  ! last evaluation and snapshot of the unperturbed boundary evaluation of the last residual
  ! separator: p, Mg, Ml, Vg, mg_in, ml_in, mg_out, ml_out;  feed: p_f, M_f, m_in, m_supply, p_in
  real(wp),save,public::sol_sep(8)=0,sol_feed(5)=0,acc_sep(8)=0,acc_feed(5)=0
  integer,save,public::sep_last_iters=0,feed_last_iters=0
  integer(8),save,public::sep_solve_total=0,sep_iter_total=0,feed_solve_total=0,feed_iter_total=0
  public::equipment_init,equipment_begin_step,equipment_set_attempt,equipment_snapshot,equipment_commit, &
    separator_residual,nozzle_flow,liquid_density_si
contains
  subroutine equipment_init(cfg,status)
    type(sim_config_t),intent(in)::cfg
    integer,intent(out)::status
    real(wp)::ps
    status=0
    sep_dyn_on=trim(cfg%separator_model)=='DYNAMIC'
    feed_kind=0
    if(trim(cfg%gas_feed_model)=='VALVE')feed_kind=1
    if(trim(cfg%gas_feed_model)=='VOLUME_VALVE')feed_kind=2
    feed_dyn_on=feed_kind>0
    if(.not.(sep_dyn_on.or.feed_dyn_on))return
    status=EQ_SEP_INVALID
    sc_m=cfg%AREA*cfg%omega_rho*cfg%omega_u;sc_p=cfg%omega_P;sc_rho=cfg%omega_rho
    e_nrho_l0=cfg%nrho_l0;e_nP_l0=cfg%nP_l0;e_nCl=cfg%nCl
    eq_R=cfg%eq_Rg;eq_gam=cfg%valve_gamma
    eq_Ts=cfg%separator_temperature_K;if(eq_Ts<=0.0_wp)eq_Ts=cfg%eq_Tgas
    eq_Tf=cfg%feed_temperature_K;if(eq_Tf<=0.0_wp)eq_Tf=cfg%eq_Tgas
    if(.not.all(ieee_is_finite([sc_m,sc_p,sc_rho,eq_R,eq_Ts,eq_Tf,cfg%mug,cfg%mul,cfg%nPs])))return
    if(min(sc_m,sc_p,sc_rho,eq_R,eq_Ts,eq_Tf,e_nCl)<=0.0_wp.or.eq_gam<=1.0_wp)return
    eq_mg_ref=cfg%mug*sc_m;eq_ml_ref=cfg%mul*sc_m
    if(.not.(eq_mg_ref>0.0_wp))return
    ps=cfg%nPs*sc_p
    if(sep_dyn_on)then
      eq_Vs=cfg%separator_volume_m3;eq_tauL=cfg%separator_level_tau_s;eq_pdown=cfg%separator_downstream_Pa
      eq_Msl_ref=liquid_density_si(ps)*cfg%separator_liquid_m3
      eq_Msg_ref=ps*(eq_Vs-cfg%separator_liquid_m3)/(eq_R*eq_Ts)
      eq_Cs=eq_mg_ref/nozzle_flow(1.0_wp,ps,eq_pdown,eq_Ts)
      if(.not.(eq_Cs>0.0_wp.and.eq_Msg_ref>0.0_wp))return
      sep_Mg=eq_Msg_ref;sep_Ml=eq_Msl_ref;sep_Mg1=sep_Mg;sep_Ml1=sep_Ml;sep_p=ps;sep_p_try=cfg%nPs
      acc_sep=[ps,sep_Mg,sep_Ml,eq_Vs-cfg%separator_liquid_m3,eq_mg_ref,eq_ml_ref,eq_mg_ref,eq_ml_ref];sol_sep=acc_sep
    endif
    if(feed_dyn_on)then
      eq_pR=cfg%feed_pressure_Pa;eq_Vf=cfg%feed_volume_m3
      if(.not.(cfg%eq_pin_steady>0.0_wp.and.cfg%eq_pin_steady<eq_pR))return
      eq_Cf=eq_mg_ref/nozzle_flow(1.0_wp,eq_pR,cfg%eq_pin_steady,eq_Tf)
      if(.not.(eq_Cf>0.0_wp))return
      feed_p=eq_pR;feed_M=0.0_wp
      if(feed_kind==2)feed_M=eq_pR*eq_Vf/(eq_R*eq_Tf)
      feed_M1=feed_M
      acc_feed=[eq_pR,feed_M,eq_mg_ref,eq_mg_ref,cfg%eq_pin_steady];sol_feed=acc_feed
    endif
    status=0
  end subroutine
  real(wp) function liquid_density_si(p) result(rl)
    !! liquid EOS of the pipe-riser model (kg/m3) at the pressure p (Pa)
    real(wp),intent(in)::p
    rl=(e_nrho_l0+(p/sc_p-e_nP_l0)/e_nCl**2)*sc_rho
  end function
  real(wp) function nozzle_flow(c,pu,pd,t,dmdpu) result(m)
    !! isentropic nozzle: m = c pu psi(pd/pu)/sqrt(R t), choked below the critical pressure ratio; antisymmetric
    !! when pd > pu. Optional dmdpu: derivative with respect to the upstream pressure (for pd <= pu).
    real(wp),intent(in)::c,pu,pd,t
    real(wp),intent(out),optional::dmdpu
    real(wp)::a,b,s,r,rc,psi,dpsi,g,e1,e2
    g=eq_gam;a=pu;b=pd;s=1.0_wp
    if(pd>pu)then
      a=pd;b=pu;s=-1.0_wp
    endif
    m=ieee_value(0.0_wp,ieee_quiet_nan)
    if(present(dmdpu))dmdpu=m
    if(.not.(a>0.0_wp.and.b>=0.0_wp))return
    r=b/a;rc=(2.0_wp/(g+1.0_wp))**(g/(g-1.0_wp))
    if(r<=rc)then
      psi=sqrt(g*(2.0_wp/(g+1.0_wp))**((g+1.0_wp)/(g-1.0_wp)));dpsi=0.0_wp
    else
      e1=r**(2.0_wp/g);e2=r**((g+1.0_wp)/g)
      psi=sqrt(2.0_wp*g/(g-1.0_wp)*(e1-e2))
      dpsi=0.0_wp
      if(psi>0.0_wp)dpsi=g/(g-1.0_wp)*(2.0_wp/g*e1/r-(g+1.0_wp)/g*e2/r)/psi
    endif
    m=s*c*a*psi/sqrt(eq_R*t)
    ! d(a psi(b/a))/da = psi - r psi'(r)
    if(present(dmdpu).and.s>0.0_wp)dmdpu=c*(psi-r*dpsi)/sqrt(eq_R*t)
  end function
  subroutine equipment_begin_step(gam_h)
    !! BDF2 coefficient gamma of the attempt (0 for backward Euler)
    real(wp),intent(in)::gam_h
    eq_gam_h=gam_h
  end subroutine
  subroutine equipment_set_attempt(dt_s,hist)
    !! effective step of the residual being assembled (s) and whether it carries the BDF2 history
    real(wp),intent(in)::dt_s
    logical,intent(in)::hist
    eq_dt=dt_s;eq_hist=hist;eq_assembling=.true.
  end subroutine
  subroutine equipment_snapshot(q)
    integer,intent(in)::q
    if(q==1.and.feed_dyn_on)acc_feed=sol_feed
    if(q==2.and.sep_dyn_on)acc_sep=sol_sep
  end subroutine
  subroutine separator_residual(p_nd,f,g,gscale,status)
    !! balance of the separator gas for the trial pressure p_nd (nondimensional) and the outlet face flux f of that
    !! pressure (nondimensional); g in kg, gscale = mass scale of the convergence test
    real(wp),intent(in)::p_nd,f(3)
    real(wp),intent(out)::g,gscale
    integer,intent(out)::status
    real(wp)::p,rl,mlin,mgin,ml,mlout,vg,mg,mgout,hl,hg
    status=EQ_SEP_INVALID;g=ieee_value(0.0_wp,ieee_quiet_nan);gscale=g
    p=p_nd*sc_p
    if(.not.(p>0.0_wp).or..not.all(ieee_is_finite(f)))return
    mlin=f(1)*sc_m;mgin=f(2)*sc_m
    rl=liquid_density_si(p)
    if(.not.(rl>0.0_wp))return
    hl=0.0_wp;hg=0.0_wp
    if(eq_hist)then
      hl=eq_gam_h*(sep_Ml-sep_Ml1);hg=eq_gam_h*(sep_Mg-sep_Mg1)
    endif
    if(eq_tauL<=0.0_wp)then
      ml=sep_Ml;mlout=mlin
    else
      ml=(sep_Ml+hl+eq_dt*(mlin-eq_ml_ref+eq_Msl_ref/eq_tauL))/(1.0_wp+eq_dt/eq_tauL)
      mlout=eq_ml_ref+(ml-eq_Msl_ref)/eq_tauL
      if(mlout<0.0_wp)then
        mlout=0.0_wp;ml=sep_Ml+hl+eq_dt*mlin
      endif
      if(ml<0.0_wp)return
    endif
    vg=eq_Vs-ml/rl
    if(.not.(vg>0.0_wp))then
      status=EQ_SEP_FLOODED;return
    endif
    mg=p*vg/(eq_R*eq_Ts)
    mgout=eq_Cs*nozzle_flow(1.0_wp,p,eq_pdown,eq_Ts)
    g=mg-sep_Mg-hg-eq_dt*(mgin-mgout)
    gscale=max(mg,sep_Mg)
    sol_sep=[p,mg,ml,vg,mgin,mlin,mgout,mlout]
    status=0
  end subroutine
  subroutine feed_inlet_gas(p_nd,gg,status)
    !! gas mass flux (nondimensional) entering the pipe at the inlet pressure p_nd (nondimensional)
    real(wp),intent(in)::p_nd
    real(wp),intent(out)::gg
    integer,intent(out)::status
    real(wp)::pin,pf,m,mf,h,res,der,phi,dphi,dp
    integer::it
    status=EQ_FEED_REVERSE;gg=ieee_value(0.0_wp,ieee_quiet_nan)
    if(.not.eq_assembling)then
      ! reports after the step: the inlet gas flow of the accepted step
      gg=acc_feed(3)/sc_m;status=0;return
    endif
    pin=p_nd*sc_p
    if(.not.(pin>0.0_wp))return
    if(feed_kind==1)then
      pf=eq_pR;mf=0.0_wp;it=0
      m=eq_Cf*nozzle_flow(1.0_wp,pf,pin,eq_Tf)
    else
      ! h(pf) = pf Vf/(R Tf) - M^n - gamma(M^n - M^{n-1}) - dt (m_sup - Cf Phi(pf, p_in)): increasing in pf
      h=0.0_wp
      if(eq_hist)h=eq_gam_h*(feed_M-feed_M1)
      pf=feed_p
      do it=1,60
        phi=nozzle_flow(1.0_wp,pf,pin,eq_Tf,dphi)
        res=pf*eq_Vf/(eq_R*eq_Tf)-feed_M-h-eq_dt*(eq_mg_ref-eq_Cf*phi)
        der=eq_Vf/(eq_R*eq_Tf)+eq_dt*eq_Cf*dphi
        if(.not.(der>0.0_wp).or..not.ieee_is_finite(res))then
          status=EQ_FEED_NOROOT;return
        endif
        dp=-res/der;pf=pf+dp
        if(abs(dp)<=4.0_wp*epsilon(1.0_wp)*abs(pf))exit
      enddo
      if(it>60)then
        status=EQ_FEED_NOROOT;return
      endif
      m=eq_Cf*nozzle_flow(1.0_wp,pf,pin,eq_Tf);mf=pf*eq_Vf/(eq_R*eq_Tf)
    endif
    feed_last_iters=it;feed_solve_total=feed_solve_total+1;feed_iter_total=feed_iter_total+it
    ! reverse flow (gas leaving the pipe through the inlet) is outside the qualified domain
    if(.not.(m>0.0_wp))return
    gg=m/sc_m
    sol_feed=[pf,mf,m,merge(eq_mg_ref,m,feed_kind==2),pin]
    status=0
  end subroutine
  subroutine equipment_commit(corr)
    !! accepts the snapshot of the step; corr(1:2) = liquid/gas mass (kg) moved through the outlet by the exit remap
    real(wp),intent(in)::corr(2)
    real(wp)::rl
    eq_assembling=.false.
    if(sep_dyn_on)then
      sep_Mg1=sep_Mg;sep_Ml1=sep_Ml
      sep_Mg=acc_sep(2)+corr(2);sep_Ml=acc_sep(3);sep_p=acc_sep(1)
      if(eq_tauL>0.0_wp)sep_Ml=sep_Ml+corr(1)
      if(corr(2)/=0.0_wp.or.(eq_tauL>0.0_wp.and.corr(1)/=0.0_wp))then
        rl=liquid_density_si(sep_p);sep_p=sep_Mg*eq_R*eq_Ts/(eq_Vs-sep_Ml/rl)
      endif
      sep_p_try=sep_p/sc_p
    endif
    if(feed_dyn_on)then
      feed_M1=feed_M;feed_M=acc_feed(2);feed_p=acc_feed(1)
    endif
  end subroutine
  subroutine gas_eos_coefficient(eos,R,T,c_fixed,c,status)
    character(*),intent(in)::eos
    real(wp),intent(in)::R,T,c_fixed
    real(wp),intent(out)::c
    integer,intent(out)::status
    status=FEED_INVALID;c=0
    select case(trim(eos))
    case('ISOTHERMAL')
      if(.not.all(ieee_is_finite([R,T])))return
      if(min(R,T)<=0)return
      c=sqrt(R*T)
    case('BAROTROPIC')
      if(.not.ieee_is_finite(c_fixed))return
      if(c_fixed<=0)return
      c=c_fixed
    case default
      return
    end select
    status=0
  end subroutine

  subroutine resolve_feed(lb,gb,jl,jg,ml,mg,rho_l0,ps,cg,R,Tstd,Pstd,feed,status)
    character(*),intent(in)::lb,gb
    real(wp),intent(in)::jl,jg,ml,mg,rho_l0,ps,cg,R,Tstd,Pstd
    type(feed_contract_t),intent(out)::feed
    integer,intent(out)::status
    status=FEED_INVALID
    if(.not.all(ieee_is_finite([jl,jg,ml,mg,rho_l0,ps,cg,R,Tstd,Pstd])))return
    if(min(rho_l0,ps,cg,R,Tstd,Pstd)<=0)return
    feed%liquid_j=jl;feed%gas_j=jg
    select case(trim(lb))
    case('LEGACY')
      feed%liquid_mass=rho_l0*jl
      if(ml>=0)feed%liquid_mass=ml
    case('MASS')
      if(ml==FLOW_UNSET)then
        status=FEED_REQUIRED;return
      endif
      feed%liquid_mass=ml
    case('LOCAL_VOLUME')
      if(ml/=FLOW_UNSET)then
        status=FEED_CONFLICT;return
      endif
      feed%liquid_mode='LOCAL_VOLUME';feed%liquid_mass=rho_l0*jl ! IC guess only
    case default
      return
    end select
    select case(trim(gb))
    case('STANDARD')
      feed%gas_mass=Pstd/(R*Tstd)*jg
      if(mg>=0)feed%gas_mass=mg ! explicit historical mass override
    case('SEPARATOR')
      feed%gas_mass=ps/(cg*cg)*jg
      if(mg>=0)feed%gas_mass=mg ! explicit historical mass override
    case('MASS')
      if(mg==FLOW_UNSET)then
        status=FEED_REQUIRED;return
      endif
      feed%gas_mass=mg
    case('LOCAL_VOLUME')
      if(mg/=FLOW_UNSET)then
        status=FEED_CONFLICT;return
      endif
      feed%gas_mode='LOCAL_VOLUME';feed%gas_mass=ps/(cg*cg)*jg ! IC guess only
    case default
      return
    end select
    status=0
  end subroutine

  subroutine inlet_mass_fluxes(p,cfg,gl,gg,status)
    real(wp),intent(in)::p
    type(sim_config_t),intent(in)::cfg
    real(wp),intent(out)::gl,gg
    integer,intent(out)::status
    real(wp)::rl,rg
    gl=cfg%mul;gg=cfg%mug;status=FEED_INVALID
    if(bc_tab_gas_on)gg=bc_mug_now
    if(.not.all(ieee_is_finite([p,cfg%nCl,cfg%nCg,cfg%mul,cfg%mug,cfg%njl,cfg%njg])))return
    if(min(p,cfg%nCl,cfg%nCg)<=0)return
    rl=cfg%nrho_l0+(p-cfg%nP_l0)/cfg%nCl**2;rg=p/cfg%nCg**2
    if(min(rl,rg)<=0)return
    select case(trim(cfg%liquid_inlet_basis))
    case('MASS')
    case('LOCAL_VOLUME');gl=rl*cfg%njl
    case default;return
    end select
    select case(trim(cfg%gas_inlet_basis))
    case('MASS')
      if(bc_tab_gas_on)gg=bc_mug_now
      if(feed_dyn_on)then
        ! round 24: gas mass flow through the feed restriction at the inlet pressure p
        call feed_inlet_gas(p,gg,status)
        if(status/=0)return
        status=FEED_INVALID
      endif
    case('LOCAL_VOLUME')
      if(feed_dyn_on)return
      gg=rg*cfg%njg
    case default;return
    end select
    status=0
  end subroutine
  real(wp) function separator_np(cfg) result(p)
    !! separator (outlet) pressure of the current step: the table value when separator_pressure_table is active
    type(sim_config_t),intent(in)::cfg
    p=cfg%nPs
    if(bc_tab_ps_on)p=bc_nps_now
    ! round 24: trial pressure of the implicit separator solve (the accepted pressure outside the assembly)
    if(sep_dyn_on)p=sep_p_try
  end function
end module
