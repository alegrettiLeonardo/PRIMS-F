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
  ! ---------------- Round 25 (opt-in, separator_model='CRANFIELD'): S104 top separator + S101 ----------------
  ! S104 (Montgomery 2002, p. 53): vertical cylinder of radius a and height H with semi-ellipsoidal ends of height b;
  ! liquid volume V(z) exact in the three sections (z from the bottom of the lower end, area continuous). Level
  ! measured by the d/p cell over the span: e = (z - z0 - sp*span)/span. Level controller (Control and Readout 452+,
  ! PID, direct action):  v = u0 + Kp (e + xI/Ti + Td def/dt),  def/dt = (e - ef)/Tf,  u = min(1, max(0, v)) (valve
  ! travel), dxI/dt = e + Ti/(Kp Tt) (u - v) (back-calculation anti-windup), dyL/dt = (u - yL)/tauL (actuator).
  ! V126 (linear characteristic, hypothesis): ml_out = Kv yL sgn(dpl) sqrt(rho_l |dpl|), dpl = p4 + rho_l g (z + dz) - p1
  ! (dz: S104 bottom above the S101 inlet). Gas line S104 -> S101: m_gl = Cg Phi(p4, p1) (isentropic restriction).
  ! S101 gas: M1 = p1 V1/(R T), V1 constant (ideal level control of S101: hypothesis); pressure controller (Masoneilan
  ! 2700, PI, direct action): v = u0P + Kc ((p1 - psp)/1e5 Pa + xP/TiP), same anti-windup/travel/actuator; vent to the
  ! atmosphere: m_v = Cv yP Phi(p1, p_atm). Equilibrium of the deck (p4 = Ps, mean flows, level at the set point, valves
  ! at the given openings) gives Kv, Cg, Cv and psp = Ps - dp_gasline: nothing is fitted.
  ! Implicit step for a trial p4 (outer secant of the outlet flux): (1) S101 balance in p1 (monotone scalar), (2) S104
  ! liquid balance in Ml (monotone scalar), (3) residual = S104 gas balance. Every ODE (masses and controller states)
  ! uses the scheme of the step: x - x^n - gamma (x^n - x^{n-1}) - dt_eff F(x^{n+1}) = 0.
  ! System inventory seen by the pipe-riser balance: sep_Mg = Mg4 + Mg1, sep_Ml = Ml4; discharges: vent gas and V126
  ! liquid (passed on by the ideal level control of S101).
  integer,parameter,public::NCX=9,NCS=24
  logical,save,public::cran_on=.false.
  ! states: 1 Mg4, 2 Ml4, 3 Mg1, 4 xI, 5 ef, 6 yL, 7 xP, 8 yP, 9 p1 (accepted; algebraic, starting guess only)
  real(wp),save,public::cran_x(NCX)=0,cran_x1(NCX)=0
  ! evaluation: 1 p4, 2 p1, 3 z, 4 e, 5 Ml4, 6 Mg4, 7 Mg1, 8 Vg4, 9 mg_in, 10 ml_in, 11 ml_out, 12 m_gl, 13 m_vent,
  ! 14 vL, 15 uL, 16 yL, 17 xI, 18 ef, 19 vP, 20 uP, 21 yP, 22 xP, 23 dpl, 24 inner iterations
  real(wp),save,public::cran_sol(NCS)=0,cran_acc(NCS)=0
  ! coefficients: Kv (m2), Cg (m2), Cv (m2), psp (Pa), Vs (m3), z0 (m)
  real(wp),save,public::cran_coef(6)=0
  real(wp),save::c_a=0,c_H=0,c_b=0,c_z0=0,c_span=0,c_sp=0,c_kp=0,c_ti=0,c_td=0,c_tf=0,c_tt=0,c_tauL=0,c_u0L=0, &
    c_dz=0,c_V1=0,c_kc=0,c_tiP=0,c_ttP=0,c_tauP=0,c_u0P=0,c_patm=0
  real(wp),parameter::c_pi=3.14159265358979323846264338327950288_wp,c_grav=9.80665_wp
  ! working values of the inner solves (set by cran_r)
  ! w_s1: p1, m_gl, m_vent, vP, uP, yP, xP;  w_s2: z, e, ml_out, vL, uL, yL, xI, ef, dpl
  real(wp),save::w_p4=0,w_p1=0,w_mlin=0,w_rl=0,w_h(NCX)=0,w_s1(7)=0,w_s2(9)=0
  integer,save::w_it=0
  public::s104_vol,s104_area,s104_level,ctrl_step
  public::equipment_init,equipment_begin_step,equipment_set_attempt,equipment_snapshot,equipment_commit, &
    separator_residual,nozzle_flow,liquid_density_si
contains
  subroutine equipment_init(cfg,status)
    type(sim_config_t),intent(in)::cfg
    integer,intent(out)::status
    real(wp)::ps
    status=0
    sep_dyn_on=trim(cfg%separator_model)=='DYNAMIC'.or.trim(cfg%separator_model)=='CRANFIELD'
    cran_on=trim(cfg%separator_model)=='CRANFIELD'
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
    if(cran_on)then
      call cran_init(cfg,ps,status)
      if(status/=0)return
      status=EQ_SEP_INVALID
    else if(sep_dyn_on)then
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
    if(q==2.and.cran_on)cran_acc=cran_sol
  end subroutine
  subroutine separator_residual(p_nd,f,g,gscale,status)
    !! balance of the separator gas for the trial pressure p_nd (nondimensional) and the outlet face flux f of that
    !! pressure (nondimensional); g in kg, gscale = mass scale of the convergence test
    real(wp),intent(in)::p_nd,f(3)
    real(wp),intent(out)::g,gscale
    integer,intent(out)::status
    real(wp)::p,rl,mlin,mgin,ml,mlout,vg,mg,mgout,hl,hg
    if(cran_on)then
      call cran_residual(p_nd,f,g,gscale,status);return
    endif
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
    if(cran_on)then
      ! S104 receives the exit-remap transfer (liquid and gas); controller states and S101 from the snapshot
      cran_x1=cran_x
      cran_x=[cran_acc(6)+corr(2),cran_acc(5)+corr(1),cran_acc(7),cran_acc(17),cran_acc(18),cran_acc(16), &
        cran_acc(22),cran_acc(21),cran_acc(2)]
      sep_Mg1=sep_Mg;sep_Ml1=sep_Ml
      sep_Mg=cran_x(1)+cran_x(3);sep_Ml=cran_x(2);sep_p=cran_acc(1)
      if(corr(1)/=0.0_wp.or.corr(2)/=0.0_wp)then
        rl=liquid_density_si(sep_p);sep_p=cran_x(1)*eq_R*eq_Ts/(eq_Vs-cran_x(2)/rl)
      endif
      sep_p_try=sep_p/sc_p
    else if(sep_dyn_on)then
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
  ! ---------------- Round 25: CRANFIELD S104 + S101 ----------------
  real(wp) function s104_vol(z) result(v)
    !! liquid volume (m3) below the height z (m) above the bottom of the lower semi-ellipsoidal end of S104
    real(wp),intent(in)::z
    real(wp)::w,a2
    a2=c_a*c_a
    if(z<=0.0_wp)then
      v=0.0_wp
    else if(z<=c_b)then
      v=c_pi*a2*(z*z/c_b-z**3/(3.0_wp*c_b*c_b))
    else if(z<=c_b+c_H)then
      v=c_pi*a2*(2.0_wp*c_b/3.0_wp+(z-c_b))
    else if(z<2.0_wp*c_b+c_H)then
      w=z-c_b-c_H
      v=c_pi*a2*(2.0_wp*c_b/3.0_wp+c_H+w-w**3/(3.0_wp*c_b*c_b))
    else
      v=c_pi*a2*(c_H+4.0_wp*c_b/3.0_wp)
    endif
  end function
  real(wp) function s104_area(z) result(ar)
    !! horizontal cross-section (m2) of S104 at the height z: dV/dz, continuous at the end/cylinder joints
    real(wp),intent(in)::z
    real(wp)::w
    if(z<=0.0_wp.or.z>=2.0_wp*c_b+c_H)then
      ar=0.0_wp
    else if(z<=c_b)then
      ar=c_pi*c_a*c_a*(2.0_wp*z/c_b-z*z/(c_b*c_b))
    else if(z<=c_b+c_H)then
      ar=c_pi*c_a*c_a
    else
      w=z-c_b-c_H;ar=c_pi*c_a*c_a*(1.0_wp-w*w/(c_b*c_b))
    endif
  end function
  real(wp) function s104_level(v) result(z)
    !! inverse of s104_vol: Newton safeguarded by bisection (V is strictly increasing in z)
    real(wp),intent(in)::v
    real(wp)::lo,hi,f,ar,dz,vs
    integer::it
    lo=0.0_wp;hi=2.0_wp*c_b+c_H;vs=s104_vol(hi)
    if(v<=0.0_wp)then
      z=0.0_wp;return
    endif
    if(v>=vs)then
      z=hi;return
    endif
    z=c_b+(v-2.0_wp/3.0_wp*c_pi*c_a*c_a*c_b)/(c_pi*c_a*c_a);z=min(max(z,lo),hi)
    do it=1,200
      f=s104_vol(z)-v
      if(f==0.0_wp)exit
      if(f>0.0_wp)then
        hi=z
      else
        lo=z
      endif
      ar=s104_area(z);dz=0.0_wp
      if(ar>0.0_wp)dz=-f/ar
      if(.not.(ar>0.0_wp).or.z+dz<=lo.or.z+dz>=hi)dz=0.5_wp*(lo+hi)-z
      z=z+dz
      if(abs(dz)<=4.0_wp*epsilon(1.0_wp)*max(z,c_b).or.hi-lo<=4.0_wp*epsilon(1.0_wp)*hi)exit
    enddo
  end function
  subroutine ctrl_step(e,kp,ti,td,tf,tt,u0,tau,dt,x0,h,xI,ef,v,u,y)
    !! one implicit step (scheme of the pipe-riser step) of a PI(D) controller for the new-level error e:
    !! derivative filter, back-calculation anti-windup, valve travel [0,1], first-order actuator.
    !! x0 = [xI, ef, y] at level n; h = BDF2 history terms gamma (x^n - x^{n-1}) (0 for backward Euler).
    !! The integral equation phi(xI) = xI - xI^n - hI - dt (e + Ti/(Kp Tt) (sat(v) - v)) = 0 is strictly increasing in
    !! xI: its root is the unsaturated value or, when that value saturates, the root of the saturated branch.
    real(wp),intent(in)::e,kp,ti,td,tf,tt,u0,tau,dt,x0(3),h(3)
    real(wp),intent(out)::xI,ef,v,u,y
    real(wp)::a,b,c
    ef=e
    if(tf>0.0_wp)ef=(x0(2)+h(2)+dt*e/tf)/(1.0_wp+dt/tf)
    a=u0+kp*e
    if(td>0.0_wp)a=a+kp*td*(e-ef)/tf
    if(ti>0.0_wp)then
      b=kp/ti;c=ti/(kp*tt)
      xI=x0(1)+h(1)+dt*e;v=a+b*xI
      if(v>1.0_wp)then
        xI=(x0(1)+h(1)+dt*(e+c*(1.0_wp-a)))/(1.0_wp+dt*c*b);v=a+b*xI
      else if(v<0.0_wp)then
        xI=(x0(1)+h(1)+dt*(e-c*a))/(1.0_wp+dt*c*b);v=a+b*xI
      endif
    else
      xI=x0(1)+h(1);v=a
    endif
    u=min(1.0_wp,max(0.0_wp,v))
    y=u
    if(tau>0.0_wp)y=(x0(3)+h(3)+dt*u/tau)/(1.0_wp+dt/tau)
  end subroutine
  real(wp) function cran_r(k,x) result(r)
    !! k=1: S101 gas balance at the trial p1 = x (Pa), for the trial p4 in w_p4;
    !! k=2: S104 liquid balance at the trial liquid mass Ml = x (kg), for w_p4, w_p1, w_mlin
    integer,intent(in)::k
    real(wp),intent(in)::x
    real(wp)::e,xI,ef,v,u,y,mgl,mv,z,dpl,mlo
    if(k==1)then
      e=(x-cran_coef(4))/1.0e5_wp
      call ctrl_step(e,c_kc,c_tiP,0.0_wp,0.0_wp,c_ttP,c_u0P,c_tauP,eq_dt,[cran_x(7),0.0_wp,cran_x(8)], &
        [w_h(7),0.0_wp,w_h(8)],xI,ef,v,u,y)
      mgl=cran_coef(2)*nozzle_flow(1.0_wp,w_p4,x,eq_Ts)
      mv=cran_coef(3)*y*nozzle_flow(1.0_wp,x,c_patm,eq_Ts)
      r=x*c_V1/(eq_R*eq_Ts)-cran_x(3)-w_h(3)-eq_dt*(mgl-mv)
      w_s1=[x,mgl,mv,v,u,y,xI]
    else
      z=s104_level(x/w_rl)
      e=(z-c_z0-c_sp*c_span)/c_span
      call ctrl_step(e,c_kp,c_ti,c_td,c_tf,c_tt,c_u0L,c_tauL,eq_dt,cran_x(4:6),w_h(4:6),xI,ef,v,u,y)
      dpl=w_p4+w_rl*c_grav*(z+c_dz)-w_p1
      mlo=cran_coef(1)*y*sign(sqrt(w_rl*abs(dpl)),dpl)
      r=x-cran_x(2)-w_h(2)-eq_dt*(w_mlin-mlo)
      w_s2=[z,e,mlo,v,u,y,xI,ef,dpl]
    endif
  end function
  subroutine cran_root(k,x0,xmin,xmax,fscale,x,status)
    !! root of the strictly increasing cran_r(k,.) in [xmin,xmax]: geometric bracketing from x0, then Illinois regula
    !! falsi with bisection safeguard; converged when the bracket is at round-off or |f| <= 4 eps fscale
    integer,intent(in)::k
    real(wp),intent(in)::x0,xmin,xmax,fscale
    real(wp),intent(out)::x
    integer,intent(out)::status
    real(wp)::a,b,c,fa,fb,fc,d
    integer::it,side
    status=EQ_SEP_NOROOT;x=x0
    a=min(max(x0,xmin),xmax);fa=cran_r(k,a);w_it=w_it+1
    if(.not.ieee_is_finite(fa))return
    if(abs(fa)<=4.0_wp*epsilon(1.0_wp)*fscale)then
      x=a;status=0;return
    endif
    d=max(abs(a),1.0e-30_wp)*1.0e-4_wp;b=a;fb=fa
    do it=1,400
      if(fa>0.0_wp)then
        b=max(xmin,a-d)
      else
        b=min(xmax,a+d)
      endif
      fb=cran_r(k,b);w_it=w_it+1
      if(.not.ieee_is_finite(fb))return
      if((fa>0.0_wp).neqv.(fb>0.0_wp))exit
      if(fb==0.0_wp)exit
      if(b==xmin.or.b==xmax)return
      a=b;fa=fb;d=2.0_wp*d
    enddo
    if(((fa>0.0_wp).eqv.(fb>0.0_wp)).and.fb/=0.0_wp)return
    if(fb==0.0_wp.or.abs(fb)<=4.0_wp*epsilon(1.0_wp)*fscale)then
      x=b;status=0;return
    endif
    side=0;c=b;fc=fb
    do it=1,400
      c=b-fb*(b-a)/(fb-fa)
      if(.not.(c>min(a,b).and.c<max(a,b)))c=0.5_wp*(a+b)
      fc=cran_r(k,c);w_it=w_it+1
      if(.not.ieee_is_finite(fc))return
      if(fc==0.0_wp.or.abs(fc)<=4.0_wp*epsilon(1.0_wp)*fscale)exit
      if((fc>0.0_wp).eqv.(fb>0.0_wp))then
        b=c;fb=fc
        if(side==-1)fa=0.5_wp*fa
        side=-1
      else
        a=b;fa=fb;b=c;fb=fc
        side=+1
      endif
      if(abs(b-a)<=4.0_wp*epsilon(1.0_wp)*max(abs(a),abs(b)))exit
    enddo
    if(it>400)return
    x=c;status=0
  end subroutine
  subroutine cran_init(cfg,ps,status)
    !! equilibrium of the deck: p4 = Ps, mean flows, level at the set point, valves at the given openings
    type(sim_config_t),intent(in)::cfg
    real(wp),intent(in)::ps
    integer,intent(out)::status
    real(wp)::rl,z,vl,vg,p1,dpl
    status=EQ_SEP_INVALID
    c_a=0.5_wp*cfg%cran_s104_diameter_m;c_H=cfg%cran_s104_height_m;c_b=cfg%cran_s104_head_m
    if(.not.(min(c_a,c_H,c_b)>0.0_wp))return
    eq_Vs=s104_vol(2.0_wp*c_b+c_H)
    c_z0=cfg%cran_level_zero_m;if(c_z0<0.0_wp)c_z0=c_b
    c_span=cfg%cran_level_span_m;c_sp=cfg%cran_level_sp
    c_kp=cfg%cran_lc_kp;c_ti=cfg%cran_lc_ti_s;c_td=cfg%cran_lc_td_s;c_tf=cfg%cran_lc_tf_s
    c_tt=cfg%cran_lc_tt_s;if(.not.(c_tt>0.0_wp))c_tt=c_ti
    c_tauL=cfg%cran_lv_tau_s;c_u0L=cfg%cran_lv_open_eq;c_dz=cfg%cran_ret_dz_m
    c_V1=cfg%cran_s101_gas_m3;c_kc=cfg%cran_pc_kc_perbar;c_tiP=cfg%cran_pc_ti_s
    c_ttP=cfg%cran_pc_tt_s;if(.not.(c_ttP>0.0_wp))c_ttP=c_tiP
    c_tauP=cfg%cran_pc_tau_s;c_u0P=cfg%cran_pc_open_eq;c_patm=cfg%separator_downstream_Pa
    z=c_z0+c_sp*c_span
    if(.not.(z>0.0_wp.and.z<2.0_wp*c_b+c_H))return
    rl=liquid_density_si(ps);vl=s104_vol(z);vg=eq_Vs-vl
    if(.not.(rl>0.0_wp.and.vg>0.0_wp))return
    p1=ps-cfg%cran_gasline_dp_Pa
    if(.not.(p1>c_patm))return
    dpl=ps+rl*c_grav*(z+c_dz)-p1
    if(.not.(dpl>0.0_wp))return
    cran_coef(1)=eq_ml_ref/(c_u0L*sqrt(rl*dpl))
    cran_coef(2)=eq_mg_ref/nozzle_flow(1.0_wp,ps,p1,eq_Ts)
    cran_coef(3)=eq_mg_ref/(c_u0P*nozzle_flow(1.0_wp,p1,c_patm,eq_Ts))
    cran_coef(4)=p1;cran_coef(5)=eq_Vs;cran_coef(6)=c_z0
    if(.not.(cran_coef(1)>0.0_wp.and.cran_coef(2)>0.0_wp.and.cran_coef(3)>0.0_wp))return
    if(.not.all(ieee_is_finite(cran_coef)))return
    cran_x=[ps*vg/(eq_R*eq_Ts),rl*vl,p1*c_V1/(eq_R*eq_Ts),0.0_wp,0.0_wp,c_u0L,0.0_wp,c_u0P,p1]
    cran_x1=cran_x
    eq_Cs=cran_coef(3)
    sep_Mg=cran_x(1)+cran_x(3);sep_Ml=cran_x(2);sep_Mg1=sep_Mg;sep_Ml1=sep_Ml;sep_p=ps;sep_p_try=cfg%nPs
    acc_sep=[ps,sep_Mg,sep_Ml,vg,eq_mg_ref,eq_ml_ref,eq_mg_ref,eq_ml_ref];sol_sep=acc_sep
    cran_sol=[ps,p1,z,0.0_wp,cran_x(2),cran_x(1),cran_x(3),vg,eq_mg_ref,eq_ml_ref,eq_ml_ref,eq_mg_ref,eq_mg_ref, &
      c_u0L,c_u0L,c_u0L,0.0_wp,0.0_wp,c_u0P,c_u0P,c_u0P,0.0_wp,dpl,0.0_wp]
    cran_acc=cran_sol
    status=0
  end subroutine
  subroutine cran_residual(p_nd,f,g,gscale,status)
    !! S104 gas balance for the trial S104 pressure p_nd (nondimensional) and the outlet face flux f of that pressure,
    !! after the implicit S101 pressure (p1) and S104 liquid (Ml) solves of the same trial
    real(wp),intent(in)::p_nd,f(3)
    real(wp),intent(out)::g,gscale
    integer,intent(out)::status
    real(wp)::p4,p1,ml,vg,mg4,m1,r
    integer::st
    status=EQ_SEP_INVALID;g=ieee_value(0.0_wp,ieee_quiet_nan);gscale=g
    p4=p_nd*sc_p
    if(.not.(p4>0.0_wp).or..not.all(ieee_is_finite(f)))return
    w_p4=p4;w_mlin=f(1)*sc_m;w_rl=liquid_density_si(p4)
    if(.not.(w_rl>0.0_wp))return
    w_h=0.0_wp
    if(eq_hist)w_h=eq_gam_h*(cran_x-cran_x1)
    w_it=0
    ! (1) S101 pressure: f increasing in p1 (inventory, vent opening and vent flow up; gas-line inflow down)
    call cran_root(1,cran_x(9),1.0e-3_wp*c_patm,1.0e3_wp*max(p4,c_patm),cran_x(3)+abs(cran_x(3)-cran_x1(3)),p1,st)
    if(st/=0)then
      status=EQ_SEP_NOROOT;return
    endif
    r=cran_r(1,p1);w_p1=p1
    ! (2) S104 liquid: f increasing in Ml (level -> valve opening and head up)
    call cran_root(2,cran_x(2),0.0_wp,w_rl*eq_Vs*(1.0_wp-1.0e-12_wp),cran_x(2)+abs(eq_dt*w_mlin),ml,st)
    if(st/=0)then
      status=EQ_SEP_FLOODED;return
    endif
    r=cran_r(2,ml)
    vg=eq_Vs-ml/w_rl
    if(.not.(vg>0.0_wp))then
      status=EQ_SEP_FLOODED;return
    endif
    mg4=p4*vg/(eq_R*eq_Ts);m1=p1*c_V1/(eq_R*eq_Ts)
    g=mg4-cran_x(1)-w_h(1)-eq_dt*(f(2)*sc_m-w_s1(2))
    gscale=max(mg4,cran_x(1))
    cran_sol=[p4,p1,w_s2(1),w_s2(2),ml,mg4,m1,vg,f(2)*sc_m,w_mlin,w_s2(3),w_s1(2),w_s1(3),w_s2(4),w_s2(5),w_s2(6), &
      w_s2(7),w_s2(8),w_s1(4),w_s1(5),w_s1(6),w_s1(7),w_s2(9),real(w_it,wp)]
    sol_sep=[p4,mg4+m1,ml,vg,f(2)*sc_m,w_mlin,w_s1(3),w_s2(3)]
    status=0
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
