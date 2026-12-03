module module_closure_law
  !! Verified closure contracts. Input rho/u are nondimensional; geometry,
  !! viscosity, gravity and surface tension are SI. Operators are evaluated in SI.
  !! STRATIFIED: Burr, Sistema Oleoduto-Riser, eqs. 8--13; Fanning friction.
  !! BENDIKSEN: Balino, Burr & Nemoto (2010), IJMF, DOI 10.1016/j.ijmultiphaseflow.2010.04.003,
  !! equations 32--36. This is not the different Montgomery (2002), p.151 form.
  !! BHAGWAT: the explicit transcription in Azevedo, Balino & Burr (IMAACA 2015),
  !! printed p.121, eqs.116--128. The 2014 original was not available in full.
  !! Legacy names containing 'swananda' select this identified transcription.
  use module_chexal_1992, only: chexal_coefficients_si, chexal_residual_si
  use mod_kinds, only: wp
  use mod_void_helpers, only: ffan, Dffan, alpha2gamma, ffan_piece_force
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite, ieee_value, ieee_quiet_nan
  implicit none
  private
  integer,parameter,public :: STRATIFIED=1, BENDIKSEN=2, BHAGWAT=3, MONTGOMERY=4
  ! IDs 6/7 select the independently specified high/low void branch of 1992.
  ! ID5 never silently chooses between countercurrent branches.
  integer,parameter,public :: CHEXAL_1992=5, CHEXAL_1992_HIGH=6, CHEXAL_1992_LOW=7
  ! Round 27.3: the riser drift relation (closure 2 with a gas limit, factored form) evaluated in the MIRRORED
  ! coordinate s' = -s of a down-sloping pipe: u_g = -g(-j; |theta|), Q = -Q(-j, e; |theta|). Bendiksen (1984) measured
  ! long bubbles for -30 deg < theta < 90 deg in both flow directions; in the liquid-filled part of the pipe (2 deg)
  ! a bubble drifts up-slope, i.e. against the pipe coordinate. Used only by the junction gas-reversal option.
  integer,parameter,public :: BENDIKSEN_MIRROR=9
  public :: is_chexal, chexal_branch_id, ui_re_upper
  integer,parameter,public :: CLOSURE_OK=0, CLOSURE_INVALID=10, CLOSURE_UNSUPPORTED=11
  integer,parameter,public :: CLOSURE_DOMAIN=12, CLOSURE_DERIVATIVE=13
  real(wp),parameter :: PI=acos(-1.0_wp), FI_FANNING=0.0142_wp
  public :: CdUd_bendiksen, CdUd_bhagwat, CdUd_drift, drift_flux_ndim, fanning_wall_shear
  public :: CdUd_swananda, DCdUd_swananda, drift_flux_swananda_ndim, Ddrift_flux_swananda_ndim
  public :: RelEquilLocalPipe_comp, DRelEquiLocal_pipe_comp
  public :: lei_fechamento_or_ndim_simp, Dlei_fechamento_or_ndim_simp
  ! Round 20261124 (opt-in, set from the namelist key chexal_derivative='COMPLEX_STEP'):
  ! derivatives of the Chexal residual by complex step on the cocurrent branch with
  ! non-negative fluxes (exact derivative of the same function; no step-size consistency
  ! test, which fails intermittently as alpha -> 0). Exact kinks are still refused; other
  ! branches keep the finite-difference method. Default .false.: unchanged behaviour.
  logical, public :: chexal_derivative_complex_step = .false.
  ! Round 26 (opt-in, namelist key bendiksen_transition='LINEAR'): Bendiksen C0 and Vgj interpolated linearly in
  ! Fr_j between 3.495 and 3.505, as routine CDUD_DRIFT of the original code of the published model (listing of
  ! Nemoto 2008, App. B). The printed Balino, Burr & Nemoto (2010) eqs. 32-36 switch abruptly at Fr_j = 3.5 (default
  ! 'STEP', unchanged); with the abrupt switch the recovery H(j) jumps up by alpha (rho_l - rho_g) sqrt(gD)
  ! [0.54 cos(th) - 0.525 (1 - sin(th))] >= 0, a band of mixture momentum with NO conservative recovery.
  logical, public :: bendiksen_linear_transition = .false.
  ! Round 27.6 (opt-in, EXPERIMENTAL; namelist key interfacial_velocity_transition): transition of the interfacial
  ! velocity u_i = f(Re_l) u_l of the stratified closure between the laminar-film value f = 1.8 (Re_l <= 2000) and the
  ! turbulent value f = 1 (default 'LINEAR': f linear in Re_l on 2000 < Re_l < 2200, bit for bit the previous code).
  ! The linear band gives d u_i/d u_l = f + Re_l f' = f - 0.004 Re_l ~ -6.2...-7 < 0: the interface slows down when the
  ! liquid accelerates, and the R27.6 audit proves that this band is exactly where the 3x3 system loses
  ! hyperbolicity. 'MONOTONE' (ui_transition_id = 1): u_i is held at its laminar-limit value 1.8 u_2000 (u_2000 = the
  ! liquid velocity of Re_l = 2000 at the same alpha and rho_l) until the turbulent law reaches it, i.e. f = 3600/Re_l
  ! on 2000 < Re_l < 3600: continuous at both ends, d u_i/d u_l = 0 inside the band (u_i non-decreasing in u_l), no
  ! free parameter (the band end 3600 = 1.8 x 2000 follows from the two published end values).
  integer, public :: ui_transition_id = 0
  ! R27.8 (junction_t1_curve_events='FROZEN' only, set and reset by t1s_curve_int around one RK4 sub-step): pieces of
  ! the stratified closure imposed for the smooth extension of one branch. strat_piece_freeze = [liquid wall shear,
  ! gas wall shear, interfacial velocity factor]; for the shears 0 laminar (Re < 2000), 1 interpolation (2000-2300),
  ! 2 turbulent; for u_i 0 laminar factor 1.8, 1 transition band, 2 turbulent factor 1. -1 (default): every piece
  ! follows its own Reynolds number (legacy, bitwise unchanged). shear_piece_force is the per-call copy used by the
  ! wall-shear routines.
  integer, save, public :: strat_piece_freeze(3) = -1
  integer, save :: shear_piece_force = -1
  real(wp), parameter, public :: BEND_FR_LO = 3.495_wp, BEND_FR_HI = 3.505_wp
  ! Round 27.1 (opt-in, EXPERIMENTAL; defaults = printed BBN 2010, bit for bit): Bendiksen-family variants of the
  ! long-bubble relation u_g = g(j) = C0 j + Ud, low branch (C0L, UdL), high branch (C0H, UdH), Fr = |j|/sqrt(gD).
  !   bendiksen_form_id   0 'BBN'      C0L = 1.05 + 0.15 sin(t), UdL = sqrt(gD)(0.35 sin t + 0.54 cos t), C0H = 1.2,
  !                                    UdH = 0.35 sqrt(gD) sin t (Balino, Burr & Nemoto 2010, eqs. 32-36)
  !                       1 'BBN_SIN2' same numbers with sin^2(t) in C0L only (angular form of Bendiksen 1984, Fig. 11;
  !                                    NOT a reproduction of Bendiksen: the coefficients stay those of BBN)
  !                       2 'B1984'    C0L = c0h + (c0v - c0h) sin^2 t (Fig. 11), UdL = sqrt(gD)(v0v sin t + v0h cos t)
  !                                    (eq. 10), C0H = c0v, UdH = sqrt(gD) v0v sin t (eq. 5). c0h, v0h depend on the
  !                                    tube (Table 1: D = 5.00 cm -> C0 = 1.00, v0 = 0.33 m/s = 0.471 sqrt(gD)); c0v =
  !                                    1.20 (1.19-1.20), v0v = 0.35 (eq. 11; eq. 12 lowers it < 1 % at Sigma ~ 0.01)
  !   bendiksen_blend_id  0 legacy     abrupt switch (or the 3.495-3.505 band when bendiksen_linear_transition); the
  !                                    switch is at Fr = 3.5, except form B1984: 2.3 for t <= 30 deg, 3.5 above (the
  !                                    literal recommendation of Bendiksen 1984, p. 476)
  !                       1 'WLINEAR'  C0 and Ud linear in Fr over the interval [Fa, Fb]  (C0, kinks at Fa and Fb)
  !                       2 'SMOOTH'   weight w = 3 x^2 - 2 x^3, x = (Fr - Fa)/(Fb - Fa)        (g is C1)
  !                       3 'VBHERM'   cubic Hermite of the bubble velocity v_B(Fr) between (Fa, v_B,L) and (Fb, v_B,H)
  !                                    with the end slopes C0L and C0H                             (g is C1)
  !   bendiksen_interval_id 0 'B1984'  Fa = 2.3 for t <= 30 deg, linear in t up to 3.3 at 45 deg, 3.3 above; Fb = 3.5
  !                                    (Table 1 velocity intervals and p. 476 of Bendiksen 1984, D = 1.92/2.42 cm)
  !                         1 'FIXED'  [bendiksen_fr_a, bendiksen_fr_b] given in the namelist (sensitivity studies)
  !   bendiksen_downflow_id 0 'ABS'    j < 0 uses Fr = |j| and the same coefficients (extension of round 26)
  !                         1 'B1984'  j < 0 (liquid down-flow below the bubble turning velocity): C0 = c0_down = 0.98,
  !                                    Ud = UdL, no transition (Table 1 and p. 476; measured for -30 deg < t < 0 only)
  integer, public :: bendiksen_form_id = 0, bendiksen_blend_id = 0, bendiksen_interval_id = 0, bendiksen_downflow_id = 0
  real(wp), public :: bendiksen_c0h = 1.00_wp, bendiksen_c0v = 1.20_wp, bendiksen_v0h = 0.471_wp, bendiksen_v0v = 0.35_wp
  real(wp), public :: bendiksen_c0_down = 0.98_wp, bendiksen_fr_a = -1.0_wp, bendiksen_fr_b = -1.0_wp
  public :: bendiksen_variant_active, bendiksen_family_si, bendiksen_interval
  ! Round 27.2 (opt-in, EXPERIMENTAL; defaults = R27.1 code path bit for bit): single-phase GAS limit of the riser
  ! drift relation u_g = g(j, alpha, rho_l, rho_g) (closure_riser = 2 code path; the conservation laws are unchanged).
  !   drift_relation_id   0 'BENDIKSEN'  the Bendiksen family above
  !                       1 'SHI2005'    Shi et al. (2005), SPE J. 10(1) 24-33, eqs. (1), (4)-(6), (9)-(11), (15), (23):
  !                                      C0 = A/(1 + (A-1) gm^2), gm = clip((beta - B)/(1 - B), 0, 1),
  !                                      beta = max(alpha, Fv alpha |j|/Vsgf), Vsgf = Ku sqrt(rho_l/rho_g) Vc (eq. 10),
  !                                      Vc = (sigma g (rho_l - rho_g)/rho_l^2)^(1/4) (eq. 9), Ku = Ku(Dhat) (Fig. 3),
  !                                      Vd = (1 - alpha C0) C0 K Vc m / (alpha C0 sqrt(rho_g/rho_l) + 1 - alpha C0),
  !                                      C0 K = 1.53 (alpha <= a1) .. C0 Ku (alpha >= a2), linear in alpha (C0 K is the
  !                                      interpolated product: K = 1.53/C0 at a1 is read at the current C0 - the text
  !                                      does not say at which C0), m = m0 cos(tv)^n1 (1 + sin tv)^n2, tv = deviation from
  !                                      vertical. Defaults = the ORIGINAL ECLIPSE parameters quoted by Shi (A 1.2, B 0.3,
  !                                      Fv 1, a1 0.2, a2 0.4, eq. 22: m0 1, n1 0.5, n2 2), estimated on ~2-in pipes
  !                                      (p. 30); the optimized 15.2-cm sets (eqs. 27-28) are namelist inputs.
  !   drift_gas_limit_id  0 'NONE'
  !                       1 'SHI_PROFILE' ADAPTATION (not Shi 2005): the coefficients (Cd, Ud) of the active Bendiksen
  !                                      variant become C0s = Cd/(1 + (Cd-1) gm^2), gm = clip((alpha - B)/(1 - B), 0, 1)
  !                                      (Shi eqs. 4-5 with beta = alpha) and Uds = Ud F, F = (1 - alpha Ct)/(alpha Ct
  !                                      sqrt(rho_g/rho_l) + 1 - alpha Ct) (reduction factor of Shi eq. 15 at ALL alpha),
  !                                      Ct = the same profile of the low-branch C0L(t): independent of the sign of j, so
  !                                      g stays continuous at j = 0 with the B1984 down-flow rule. alpha -> 1: C0s -> 1,
  !                                      Uds -> 0, u_g -> j, (1 - alpha) u_l -> 0, u_l bounded if B < (2 - A)/A (eq. 7).
  integer, public :: drift_relation_id = 0, drift_gas_limit_id = 0
  real(wp), public :: gas_limit_b = 0.3_wp
  real(wp), public :: shi_a = 1.2_wp, shi_b = 0.3_wp, shi_fv = 1.0_wp, shi_a1 = 0.2_wp, shi_a2 = 0.4_wp
  real(wp), public :: shi_m0 = 1.0_wp, shi_n1 = 0.5_wp, shi_n2 = 2.0_wp, shi_ku = -1.0_wp
  public :: drift_g_si, drift_extension_active, shi_kutateladze, closure_record
  ! Round 27.3 (opt-in gas_limit_recovery='FACTORED'; default 'DIRECT' = R27.2 code path bit for bit). The SAME drift
  ! relation written with the relative velocity q = u_g - u_l and the liquid holdup e = 1 - alpha as argument:
  !   u_g = j + e q,   u_l = j - alpha q,   q = Q(j, e, rho_l, rho_g) = [(C0 - 1) j + Ud]/e
  ! With a gas limit both (C0 - 1) and Ud carry the factor e, which is divided out ANALYTICALLY (drift_q_si): Q and its
  ! partial derivatives are regular on 0 <= e <= 1, the single-phase gas state e = 0 included. No velocity is obtained
  ! from a quotient of vanishing quantities and no state is modified. evanescent_liquid_ablation (diagnostic bit mask,
  ! DIRECT path only): 1 = without the one-sided boundary derivative, 2 = without the pure-gas recovery of round 27.2.
  integer, public :: drift_factored_id = 0, evanescent_liquid_ablation = 0
  public :: drift_q_si, drift_factored_active
  public :: stratified_kh_margins   ! round 27.6 (diagnostic criterion)
  public :: chexal_derivatives_si   ! round 11: exposed for the branch qualification driver
contains
  pure logical function is_chexal(model)
    integer,intent(in)::model
    is_chexal=model>=CHEXAL_1992.and.model<=CHEXAL_1992_LOW
  end function
  pure integer function chexal_branch_id(model) result(branch)
    integer,intent(in)::model
    branch=0
    if(model==CHEXAL_1992_HIGH)branch=1
    if(model==CHEXAL_1992_LOW)branch=-1
  end function
  pure real(wp) function invalid_real() result(x)
    x=ieee_value(0.0_wp,ieee_quiet_nan)
  end function
  pure real(wp) function ui_re_upper()
    !! Round 27.6: upper end in Re_l of the interfacial-velocity transition (2200 'LINEAR', 3600 'MONOTONE').
    ui_re_upper=merge(3600.0_wp,2200.0_wp,ui_transition_id==1)
  end function
  pure logical function bendiksen_variant_active()
    !! .false. = printed BBN 2010 form with the legacy transition: the pre-round-27.1 code path, bit for bit.
    bendiksen_variant_active=bendiksen_form_id/=0.or.bendiksen_blend_id/=0.or.bendiksen_downflow_id/=0.or. &
      drift_relation_id/=0.or.drift_gas_limit_id/=0
  end function
  function closure_record() result(s)
    !! Round 27.2: every key of the riser drift relation (R27.1 variants and R27.2 extensions), written in the restart
    !! file of a run with an active variant (format 4) and compared at a restart.
    character(len=512)::s
    write(s,'(a,7(1x,i0),17(1x,es23.16))')'R272',bendiksen_form_id,bendiksen_blend_id,bendiksen_interval_id, &
      bendiksen_downflow_id,merge(1,0,bendiksen_linear_transition),drift_relation_id,drift_gas_limit_id, &
      bendiksen_c0h,bendiksen_c0v,bendiksen_v0h,bendiksen_v0v,bendiksen_c0_down,bendiksen_fr_a,bendiksen_fr_b, &
      gas_limit_b,shi_a,shi_b,shi_fv,shi_a1,shi_a2,shi_m0,shi_n1,shi_n2,shi_ku
  end function
  pure logical function drift_extension_active()
    !! Round 27.2: .true. when u_g depends on alpha and the densities (gas limit or Shi 2005).
    drift_extension_active=drift_relation_id/=0.or.drift_gas_limit_id/=0
  end function
  pure subroutine bendiksen_interval(theta,fa,fb)
    !! Transition interval [Fa, Fb] in Fr = |j|/sqrt(gD) of the continuous variants (round 27.1).
    real(wp),intent(in)::theta
    real(wp),intent(out)::fa,fb
    real(wp),parameter::T30=PI/6.0_wp,T45=PI/4.0_wp
    if(bendiksen_interval_id==1)then
      fa=bendiksen_fr_a;fb=bendiksen_fr_b;return
    endif
    fb=3.5_wp
    if(theta<=T30)then
      fa=2.3_wp
    else if(theta>=T45)then
      fa=3.3_wp
    else
      fa=2.3_wp+(theta-T30)/(T45-T30)
    endif
  end subroutine
  pure subroutine bendiksen_family_si(j,theta,D,G,Cd,Ud,dgdj,kink,dcdj,dudj,c0low)
    !! Round 27.1: coefficients of u_g = g(j) = Cd j + Ud (SI, j signed), the derivative dg/dj of the SAME function
    !! and kink = .true. where that derivative does not exist (abrupt switch, corners of a piecewise-linear weight).
    !! At j = 0 with the B1984 down-flow branch the slope of the j >= 0 piece is returned (active piece of a
    !! piecewise-C1 function, an element of its generalized Jacobian); g itself is continuous there.
    !! Round 27.2 (optional): dCd/dj, dUd/dj separately and the low-branch C0L(t) of the active form.
    real(wp),intent(in)::j,theta,D,G
    real(wp),intent(out)::Cd,Ud,dgdj
    logical,intent(out)::kink
    real(wp),intent(out),optional::dcdj,dudj,c0low
    real(wp)::vref,s,c,cl,ul,ch,uh,fr,fa,fb,x,w,dw,sg,dcd,dud,fs,vl,vh,sl,sh,h,t,v,dv,h00,h10,h01,h11,d00,d10,d01,d11
    real(wp),parameter::KT=1e-10_wp
    kink=.false.
    vref=sqrt(G*D);s=sin(theta);c=cos(theta)
    select case(bendiksen_form_id)
    case(1)
      cl=1.05_wp+0.15_wp*s*s;ul=vref*(0.35_wp*s+0.54_wp*c);ch=1.2_wp;uh=0.35_wp*vref*s
    case(2)
      cl=bendiksen_c0h+(bendiksen_c0v-bendiksen_c0h)*s*s;ul=vref*(bendiksen_v0v*s+bendiksen_v0h*c)
      ch=bendiksen_c0v;uh=vref*bendiksen_v0v*s
    case default
      cl=1.05_wp+0.15_wp*s;ul=vref*(0.35_wp*s+0.54_wp*c);ch=1.2_wp;uh=0.35_wp*vref*s
    end select
    if(present(c0low))c0low=cl
    if(present(dcdj))dcdj=0.0_wp
    if(present(dudj))dudj=0.0_wp
    if(bendiksen_downflow_id==1.and.j<0.0_wp)then
      Cd=bendiksen_c0_down;Ud=ul;dgdj=Cd;return
    endif
    fr=abs(j)/vref;sg=sign(1.0_wp,j)
    dcd=0.0_wp;dud=0.0_wp
    if(bendiksen_blend_id==0)then
      if(bendiksen_linear_transition)then
        fa=BEND_FR_LO;fb=BEND_FR_HI
      else
        fs=3.5_wp
        if(bendiksen_form_id==2.and.theta<=PI/6.0_wp)fs=2.3_wp
        if(abs(fr-fs)<KT)kink=.true.
        if(fr<fs)then
          Cd=cl;Ud=ul
        else
          Cd=ch;Ud=uh
        endif
        dgdj=Cd;return
      endif
    else
      call bendiksen_interval(theta,fa,fb)
    endif
    if(fr<=fa)then
      Cd=cl;Ud=ul
    else if(fr>=fb)then
      Cd=ch;Ud=uh
    else
      x=(fr-fa)/(fb-fa)
      if(bendiksen_blend_id<=1)then
        w=x;dw=1.0_wp
      else
        w=x*x*(3.0_wp-2.0_wp*x);dw=6.0_wp*x*(1.0_wp-x)
      endif
      dw=dw/(fb-fa)
      Cd=cl+w*(ch-cl);dcd=dw*(ch-cl)
      if(bendiksen_blend_id==3)then
        ! cubic Hermite of v_B(Fr) on [Fa, Fb]; Ud := v_B - Cd Fr vref keeps u_g = Cd j + Ud for j > 0
        h=fb-fa;t=x
        vl=cl*fa*vref+ul;vh=ch*fb*vref+uh;sl=cl*vref;sh=ch*vref
        h00=(1.0_wp+2.0_wp*t)*(1.0_wp-t)**2;h10=t*(1.0_wp-t)**2;h01=t*t*(3.0_wp-2.0_wp*t);h11=t*t*(t-1.0_wp)
        d00=6.0_wp*t*(t-1.0_wp);d10=(1.0_wp-t)*(1.0_wp-3.0_wp*t);d01=6.0_wp*t*(1.0_wp-t);d11=t*(3.0_wp*t-2.0_wp)
        v=h00*vl+h10*h*sl+h01*vh+h11*h*sh
        dv=(d00*vl+d01*vh)/h+d10*sl+d11*sh
        Ud=v-Cd*fr*vref;dud=dv-dcd*fr*vref-Cd*vref
      else
        Ud=ul+w*(uh-ul);dud=dw*(uh-ul)
      endif
    endif
    if(bendiksen_blend_id<=1.and.(abs(fr-fa)<KT.or.abs(fr-fb)<KT))kink=.true.
    ! g = sg Cd(Fr) Fr vref + Ud(Fr), dFr/dj = sg/vref
    dgdj=Cd+fr*dcd+sg*dud/vref
    if(present(dcdj))dcdj=sg*dcd/vref
    if(present(dudj))dudj=sg*dud/vref
  end subroutine
  subroutine drift_g_si(j,alpha,rhol,rhog,theta,D,G,sigma,gout,gj,ga,grl,grg,kink,status,cdo,udo)
    !! Round 27.2: u_g = g(j, alpha, rho_l, rho_g) of the active riser drift relation (SI, j signed) with its exact
    !! partial derivatives (of the same function) and the split g = cdo j + udo. kink = .true. where a derivative does
    !! not exist. Without an extension (drift_extension_active() = .false.) it returns the Bendiksen family unchanged.
    real(wp),intent(in)::j,alpha,rhol,rhog,theta,D,G,sigma
    real(wp),intent(out)::gout,gj,ga,grl,grg
    logical,intent(out)::kink
    integer,intent(out)::status
    real(wp),intent(out),optional::cdo,udo
    real(wp)::cd,ud,dgdj,dcdj,dudj,cl,gm,dgm,s,q,den,c0s,ct,pa,pgm,pgt,f,dfq,dfs,dq
    gout=invalid_real();gj=gout;ga=gout;grl=gout;grg=gout;kink=.false.;status=CLOSURE_INVALID
    if(present(cdo))cdo=gout
    if(present(udo))udo=gout
    if(.not.all(ieee_is_finite([j,alpha,rhol,rhog,theta,D,G])))return
    if(alpha<=0.0_wp.or.alpha>=1.0_wp.or.rhol<=0.0_wp.or.rhog<=0.0_wp.or.D<=0.0_wp.or.G<=0.0_wp)return
    if(drift_relation_id==1)then
      call shi2005_g(j,alpha,rhol,rhog,theta,D,G,sigma,gout,gj,ga,grl,grg,kink,status,cdo,udo)
      return
    endif
    call bendiksen_family_si(j,theta,D,G,cd,ud,dgdj,kink,dcdj,dudj,cl)
    if(drift_gas_limit_id==0)then
      gout=cd*j+ud;gj=dgdj;ga=0.0_wp;grl=0.0_wp;grg=0.0_wp
      if(present(cdo))cdo=cd
      if(present(udo))udo=ud
      status=CLOSURE_OK;return
    endif
    ! SHI_PROFILE: gm = clip((alpha - B)/(1 - B), 0, 1); the profile P(A, gm) = A/(1 + (A-1) gm^2) is C1 at gm = 0
    gm=0.0_wp;dgm=0.0_wp
    if(alpha>gas_limit_b)then
      gm=(alpha-gas_limit_b)/(1.0_wp-gas_limit_b);dgm=1.0_wp/(1.0_wp-gas_limit_b)
      if(gm>=1.0_wp)then
        gm=1.0_wp;dgm=0.0_wp
      endif
    endif
    den=1.0_wp+(cd-1.0_wp)*gm*gm
    c0s=cd/den;pa=(1.0_wp-gm*gm)/den**2;pgm=-2.0_wp*cd*(cd-1.0_wp)*gm/den**2
    den=1.0_wp+(cl-1.0_wp)*gm*gm
    ct=cl/den;pgt=-2.0_wp*cl*(cl-1.0_wp)*gm/den**2
    s=sqrt(rhog/rhol);q=alpha*ct;den=q*s+1.0_wp-q
    f=(1.0_wp-q)/den;dfq=-s/den**2;dfs=-(1.0_wp-q)*q/den**2
    dq=ct+alpha*pgt*dgm
    gout=c0s*j+ud*f
    gj=c0s+j*pa*dcdj+f*dudj
    ga=j*pgm*dgm+ud*dfq*dq
    grl=ud*dfs*(-0.5_wp*s/rhol);grg=ud*dfs*(0.5_wp*s/rhog)
    if(present(cdo))cdo=c0s
    if(present(udo))udo=ud*f
    if(.not.all(ieee_is_finite([gout,gj,ga,grl,grg])))return
    status=CLOSURE_OK
  end subroutine
  real(wp) function shi_kutateladze(dhat,slope,kink) result(ku)
    !! Critical Kutateladze number Ku(Dhat) of Shi et al. (2005), Fig. 3 (Wallis & Makkenchery): piecewise-linear
    !! interpolation of the tabulated curve 0 (Dhat <= 2), 1.0 (4), 2.1 (10), 2.5 (14), 2.8 (20), 3.0 (28), 3.2 (>= 50).
    !! The nodes are those of the ECLIPSE description of the same curve; checked against Fig. 3 by eye only.
    real(wp),intent(in)::dhat
    real(wp),intent(out)::slope
    logical,intent(out)::kink
    real(wp),parameter::xd(7)=[2.0_wp,4.0_wp,10.0_wp,14.0_wp,20.0_wp,28.0_wp,50.0_wp]
    real(wp),parameter::yk(7)=[0.0_wp,1.0_wp,2.1_wp,2.5_wp,2.8_wp,3.0_wp,3.2_wp]
    integer::k
    kink=any(abs(dhat-xd)<=1e-10_wp*xd);slope=0.0_wp
    if(dhat<=xd(1))then
      ku=yk(1);return
    else if(dhat>=xd(7))then
      ku=yk(7);return
    endif
    do k=1,6
      if(dhat<=xd(k+1))exit
    enddo
    slope=(yk(k+1)-yk(k))/(xd(k+1)-xd(k));ku=yk(k)+slope*(dhat-xd(k))
  end function
  subroutine shi_eval(jc,ac,rlc,rgc,theta,D,G,sigma,gc,c0c,kink,code)
    !! Shi et al. (2005) drift relation in complex arithmetic (complex-step derivatives): every branch decision uses the
    !! real part, so the imaginary part carries the exact derivative of the active analytic piece.
    complex(wp),intent(in)::jc,ac,rlc,rgc
    real(wp),intent(in)::theta,D,G,sigma
    complex(wp),intent(out)::gc,c0c
    logical,intent(out)::kink
    integer,intent(out)::code
    complex(wp)::vc,dhat,ku,vsgf,ja,bf,beta,gm,w,c0k,s,q
    real(wp)::tv,m,slope
    logical::kk
    real(wp),parameter::KT=1e-10_wp
    kink=.false.;code=CLOSURE_OK;gc=cmplx(invalid_real(),0.0_wp,wp);c0c=gc
    tv=PI/2.0_wp-theta
    if(theta<0.0_wp.or.tv<0.0_wp.or.sigma<=0.0_wp)then
      code=CLOSURE_DOMAIN;return
    endif
    m=shi_m0*cos(tv)**shi_n1*(1.0_wp+sin(tv))**shi_n2
    vc=(sigma*G*(rlc-rgc)/rlc**2)**0.25_wp
    if(shi_ku>0.0_wp)then
      ku=cmplx(shi_ku,0.0_wp,wp)
    else
      dhat=sqrt(G*(rlc-rgc)/sigma)*D
      ku=shi_kutateladze(real(dhat,wp),slope,kk)
      ku=ku+slope*cmplx(0.0_wp,aimag(dhat),wp)
      kink=kink.or.kk
    endif
    if(real(ku,wp)<=0.0_wp)then
      code=CLOSURE_DOMAIN;return
    endif
    vsgf=ku*sqrt(rlc/rgc)*vc
    ja=jc
    if(real(jc,wp)<0.0_wp)ja=-jc
    bf=shi_fv*ac*ja/vsgf
    if(abs(real(bf,wp)-real(ac,wp))<=KT*real(ac,wp))kink=.true.
    beta=ac
    if(real(bf,wp)>real(ac,wp))beta=bf
    gm=(beta-shi_b)/(1.0_wp-shi_b)
    if(abs(real(gm,wp)-1.0_wp)<=KT)kink=.true.
    if(real(gm,wp)<=0.0_wp)gm=(0.0_wp,0.0_wp)
    if(real(gm,wp)>=1.0_wp)gm=(1.0_wp,0.0_wp)
    c0c=shi_a/(1.0_wp+(shi_a-1.0_wp)*gm**2)
    w=(ac-shi_a1)/(shi_a2-shi_a1)
    if(abs(real(w,wp))<=KT.or.abs(real(w,wp)-1.0_wp)<=KT)kink=.true.
    if(real(w,wp)<=0.0_wp)w=(0.0_wp,0.0_wp)
    if(real(w,wp)>=1.0_wp)w=(1.0_wp,0.0_wp)
    c0k=(1.0_wp-w)*1.53_wp+w*c0c*ku
    s=sqrt(rgc/rlc);q=ac*c0c
    gc=c0c*jc+(1.0_wp-q)*c0k*vc*m/(q*s+1.0_wp-q)
  end subroutine
  subroutine shi2005_g(j,alpha,rhol,rhog,theta,D,G,sigma,gout,gj,ga,grl,grg,kink,status,cdo,udo)
    real(wp),intent(in)::j,alpha,rhol,rhog,theta,D,G,sigma
    real(wp),intent(out)::gout,gj,ga,grl,grg
    logical,intent(out)::kink
    integer,intent(out)::status
    real(wp),intent(out),optional::cdo,udo
    complex(wp)::x(4),gc,c0c
    real(wp)::dv(4),h
    integer::k,code
    logical::kk
    x=[cmplx(j,0.0_wp,wp),cmplx(alpha,0.0_wp,wp),cmplx(rhol,0.0_wp,wp),cmplx(rhog,0.0_wp,wp)]
    call shi_eval(x(1),x(2),x(3),x(4),theta,D,G,sigma,gc,c0c,kink,code)
    status=code
    if(code/=0)return
    gout=real(gc,wp)
    do k=1,4
      h=1e-100_wp*max(1.0_wp,abs(real(x(k),wp)))
      x(k)=x(k)+cmplx(0.0_wp,h,wp)
      call shi_eval(x(1),x(2),x(3),x(4),theta,D,G,sigma,gc,c0c,kk,code)
      dv(k)=aimag(gc)/h
      x(k)=cmplx(real(x(k),wp),0.0_wp,wp)
    enddo
    call shi_eval(x(1),x(2),x(3),x(4),theta,D,G,sigma,gc,c0c,kk,code)
    gj=dv(1);ga=dv(2);grl=dv(3);grg=dv(4)
    if(present(cdo))cdo=real(c0c,wp)
    if(present(udo))udo=gout-real(c0c,wp)*j
    status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([gout,gj,ga,grl,grg])))return
    status=CLOSURE_OK
  end subroutine
  pure logical function drift_factored_active()
    !! Round 27.3: .true. when the factored (relative-velocity) form of the gas-limit drift relation is in use.
    drift_factored_active=drift_factored_id/=0.and.(drift_relation_id/=0.or.drift_gas_limit_id/=0)
  end function
  subroutine drift_q_si(j,eps,rhol,rhog,theta,D,G,sigma,q,qj,qe,qrl,qrg,kink,status)
    !! Round 27.3: relative velocity q = u_g - u_l = Q(j, e, rho_l, rho_g) of the active riser drift relation WITH a gas
    !! limit (SI, j signed, e = 1 - alpha the liquid holdup) and its exact partial derivatives. Algebraically
    !! Q = (g - j)/e with g of drift_g_si; the factor e of (C0 - 1) and of Ud is divided out analytically:
    !!   SHI_PROFILE, e < 1 - B (gm = 1 - e/(1 - B)):
    !!     (C0s - 1)/e = Kc = (Cd - 1)(1 + gm)/[(1 - B)(1 + (Cd - 1) gm^2)]        (same form Kt with the low-branch C0L)
    !!     1 - alpha Ct = e N,  N = 1 - alpha Kt,   Uds/e = Ud N/(alpha Ct s + e N),  s = sqrt(rho_g/rho_l)
    !!   e >= 1 - B (gm = 0): Kc = (Cd - 1)/e, Kt = (C0L - 1)/e (no small divisor); both forms and their first
    !!   derivatives agree at e = 1 - B.
    !! Q is finite on 0 <= e <= 1: e = 0 gives the single-phase gas limit u_g = j, u_l = j - Q(j, 0) (velocity of an
    !! evanescent liquid trace = lambda_2 of the gas limit); e = 1 gives u_l = j, u_g = Cd j + Ud.
    real(wp),intent(in)::j,eps,rhol,rhog,theta,D,G,sigma
    real(wp),intent(out)::q,qj,qe,qrl,qrg
    logical,intent(out)::kink
    integer,intent(out)::status
    real(wp)::cd,ud,dgdj,dcdj,dudj,cl,al,ob,gm,x,y,den,dent,kc,kc_x,kc_e,kt,kt_e,n,n_e,qt,qt_e,dn,dn_e,phi,phi_e,phi_s,s
    q=invalid_real();qj=q;qe=q;qrl=q;qrg=q;kink=.false.;status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([j,eps,rhol,rhog,theta,D,G])))return
    if(eps<0.0_wp.or.eps>1.0_wp.or.rhol<=0.0_wp.or.rhog<=0.0_wp.or.D<=0.0_wp.or.G<=0.0_wp)return
    if(drift_relation_id==1)then
      call shi2005_q(j,eps,rhol,rhog,theta,D,G,sigma,q,qj,qe,qrl,qrg,kink,status)
      return
    endif
    if(drift_gas_limit_id==0)return
    call bendiksen_family_si(j,theta,D,G,cd,ud,dgdj,kink,dcdj,dudj,cl)
    al=1.0_wp-eps;ob=1.0_wp-gas_limit_b
    x=cd-1.0_wp;y=cl-1.0_wp
    if(eps<ob)then
      gm=1.0_wp-eps/ob
      den=1.0_wp+x*gm*gm;dent=1.0_wp+y*gm*gm
      kc=x*(1.0_wp+gm)/(ob*den);kc_x=(1.0_wp+gm)/(ob*den*den)
      kc_e=-x*(1.0_wp-2.0_wp*x*gm-x*gm*gm)/(ob*ob*den*den)
      kt=y*(1.0_wp+gm)/(ob*dent)
      kt_e=-y*(1.0_wp-2.0_wp*y*gm-y*gm*gm)/(ob*ob*dent*dent)
    else
      kc=x/eps;kc_x=1.0_wp/eps;kc_e=-x/(eps*eps)
      kt=y/eps;kt_e=-y/(eps*eps)
    endif
    s=sqrt(rhog/rhol)
    n=1.0_wp-al*kt;n_e=kt-al*kt_e
    qt=al*(1.0_wp+eps*kt);qt_e=-(1.0_wp+eps*kt)+al*(kt+eps*kt_e)
    dn=qt*s+eps*n;dn_e=s*qt_e+n+eps*n_e
    if(.not.(dn>0.0_wp))return
    phi=n/dn;phi_e=(n_e*dn-n*dn_e)/dn**2;phi_s=-n*qt/dn**2
    q=kc*j+ud*phi
    qj=kc+j*kc_x*dcdj+phi*dudj
    qe=j*kc_e+ud*phi_e
    qrl=ud*phi_s*(-0.5_wp*s/rhol);qrg=ud*phi_s*(0.5_wp*s/rhog)
    if(.not.all(ieee_is_finite([q,qj,qe,qrl,qrg])))return
    status=CLOSURE_OK
  end subroutine
  subroutine shi_q_eval(jc,ec,rlc,rgc,theta,D,G,sigma,qc,kink,code)
    !! Round 27.3: Q = (g - j)/e of Shi et al. (2005) in complex arithmetic (complex-step derivatives), with the factor
    !! e divided out where it is analytic. beta = max(alpha, Fv alpha |j|/Vsgf):
    !!   beta = alpha:  gm = 1 - e/(1 - B)  ->  (C0 - 1)/e = (A - 1)(1 + gm)/[(1 - B)(1 + (A - 1) gm^2)]
    !!   beta = bf > alpha:  1 - beta = 1 - bf < e, (C0 - 1)/e = (A - 1)(1 - bf)(1 + gm)/[(1 - B)(1 + (A - 1) gm^2) e]
    !!                       (the quotient (1 - bf)/e lies in (0, 1): a property of the relation, whose C0 drops from the
    !!                       profile value to 1 across the window alpha < bf < 1 of width e in bf)
    !!   1 - alpha C0 = e N, N = 1 - alpha (C0 - 1)/e;  Vd/e = N C0K Vc m/(alpha C0 s + e N)
    complex(wp),intent(in)::jc,ec,rlc,rgc
    real(wp),intent(in)::theta,D,G,sigma
    complex(wp),intent(out)::qc
    logical,intent(out)::kink
    integer,intent(out)::code
    complex(wp)::ac,vc,dhat,ku,vsgf,ja,bf,gm,w,c0k,s,qq,kc,c0c,nn
    real(wp)::tv,m,slope,ob
    logical::kk
    real(wp),parameter::KT=1e-10_wp
    kink=.false.;code=CLOSURE_OK;qc=cmplx(invalid_real(),0.0_wp,wp)
    tv=PI/2.0_wp-theta
    if(theta<0.0_wp.or.tv<0.0_wp.or.sigma<=0.0_wp)then
      code=CLOSURE_DOMAIN;return
    endif
    ac=1.0_wp-ec;ob=1.0_wp-shi_b
    m=shi_m0*cos(tv)**shi_n1*(1.0_wp+sin(tv))**shi_n2
    vc=(sigma*G*(rlc-rgc)/rlc**2)**0.25_wp
    if(shi_ku>0.0_wp)then
      ku=cmplx(shi_ku,0.0_wp,wp)
    else
      dhat=sqrt(G*(rlc-rgc)/sigma)*D
      ku=shi_kutateladze(real(dhat,wp),slope,kk)
      ku=ku+slope*cmplx(0.0_wp,aimag(dhat),wp)
      kink=kink.or.kk
    endif
    if(real(ku,wp)<=0.0_wp)then
      code=CLOSURE_DOMAIN;return
    endif
    vsgf=ku*sqrt(rlc/rgc)*vc
    ja=jc
    if(real(jc,wp)<0.0_wp)ja=-jc
    bf=shi_fv*ac*ja/vsgf
    if(abs(real(bf,wp)-real(ac,wp))<=KT*real(ac,wp))kink=.true.
    if(real(bf,wp)>real(ac,wp))then
      gm=(bf-shi_b)/ob
      if(abs(real(gm,wp)-1.0_wp)<=KT)kink=.true.
      if(real(gm,wp)>=1.0_wp)then
        kc=(0.0_wp,0.0_wp)
      else if(real(gm,wp)<=0.0_wp)then
        kc=(shi_a-1.0_wp)/ec
      else
        kc=(shi_a-1.0_wp)*((1.0_wp-bf)/ob)*(1.0_wp+gm)/(1.0_wp+(shi_a-1.0_wp)*gm**2)/ec
      endif
    else
      if(real(ec,wp)>=ob)then
        kc=(shi_a-1.0_wp)/ec
      else
        gm=1.0_wp-ec/ob
        kc=(shi_a-1.0_wp)*(1.0_wp+gm)/(ob*(1.0_wp+(shi_a-1.0_wp)*gm**2))
      endif
    endif
    c0c=1.0_wp+ec*kc
    w=(ac-shi_a1)/(shi_a2-shi_a1)
    if(abs(real(w,wp))<=KT.or.abs(real(w,wp)-1.0_wp)<=KT)kink=.true.
    if(real(w,wp)<=0.0_wp)w=(0.0_wp,0.0_wp)
    if(real(w,wp)>=1.0_wp)w=(1.0_wp,0.0_wp)
    c0k=(1.0_wp-w)*1.53_wp+w*c0c*ku
    s=sqrt(rgc/rlc);qq=ac*c0c;nn=1.0_wp-ac*kc
    qc=kc*jc+nn*c0k*vc*m/(qq*s+ec*nn)
  end subroutine
  subroutine shi2005_q(j,eps,rhol,rhog,theta,D,G,sigma,q,qj,qe,qrl,qrg,kink,status)
    real(wp),intent(in)::j,eps,rhol,rhog,theta,D,G,sigma
    real(wp),intent(out)::q,qj,qe,qrl,qrg
    logical,intent(out)::kink
    integer,intent(out)::status
    complex(wp)::x(4),qc
    real(wp)::dv(4),h
    integer::k,code
    logical::kk
    x=[cmplx(j,0.0_wp,wp),cmplx(eps,0.0_wp,wp),cmplx(rhol,0.0_wp,wp),cmplx(rhog,0.0_wp,wp)]
    call shi_q_eval(x(1),x(2),x(3),x(4),theta,D,G,sigma,qc,kink,code)
    status=code
    if(code/=0)return
    q=real(qc,wp)
    do k=1,4
      h=1e-100_wp*max(1.0_wp,abs(real(x(k),wp)))
      x(k)=x(k)+cmplx(0.0_wp,h,wp)
      call shi_q_eval(x(1),x(2),x(3),x(4),theta,D,G,sigma,qc,kk,code)
      dv(k)=aimag(qc)/h
      x(k)=cmplx(real(x(k),wp),0.0_wp,wp)
    enddo
    qj=dv(1);qe=dv(2);qrl=dv(3);qrg=dv(4)
    status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([q,qj,qe,qrl,qrg])))return
    status=CLOSURE_OK
  end subroutine
  real(wp) function fanning_wall_shear(rho,vel,diam,mu,rough,status) result(tau)
    real(wp),intent(in)::rho,vel,diam,mu,rough
    integer,intent(out)::status
    real(wp)::re,f
    status=CLOSURE_INVALID;tau=invalid_real()
    if(.not.all(ieee_is_finite([rho,vel,diam,mu,rough])))return
    if(rho<=0.0_wp.or.diam<=0.0_wp.or.mu<=0.0_wp.or.rough<0.0_wp)return
    re=rho*abs(vel)*diam/mu
    if(merge(shear_piece_force==0,re<2000.0_wp,shear_piece_force>=0))then
      ! Exact signed laminar limit, including zero speed; no 0*infinity.
      tau=8.0_wp*mu*vel/diam
    else
      ffan_piece_force=shear_piece_force
      f=ffan(rough/diam,re,status)
      ffan_piece_force=-1
      if(status/=0)return
      tau=0.5_wp*f*rho*vel*abs(vel)
    endif
    status=CLOSURE_OK
  end function
  subroutine shear_derivatives_si(rho,vel,diam,mu,rough,tau,drho,dvel,ddiam,status)
    !! Exact derivatives within the branch selected by fanning_wall_shear.
    !! The interpolation at Re=2000..2300 remains unchanged and is only C0.
    real(wp),intent(in)::rho,vel,diam,mu,rough
    real(wp),intent(out)::tau,drho,dvel,ddiam
    integer,intent(out)::status
    real(wp)::re,f,fre,fe
    tau=invalid_real();drho=tau;dvel=tau;ddiam=tau
    status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([rho,vel,diam,mu,rough])))return
    if(rho<=0.0_wp.or.diam<=0.0_wp.or.mu<=0.0_wp.or.rough<0.0_wp)return
    re=rho*abs(vel)*diam/mu
    if(merge(shear_piece_force==0,re<2000.0_wp,shear_piece_force>=0))then
      tau=8.0_wp*mu*vel/diam
      drho=0.0_wp;dvel=8.0_wp*mu/diam;ddiam=-tau/diam
    else
      ffan_piece_force=shear_piece_force
      f=ffan(rough/diam,re,status)
      if(status/=0)then
        ffan_piece_force=-1;return
      endif
      call Dffan(re,rough/diam,fre,fe,status)
      ffan_piece_force=-1
      if(status/=0)return
      tau=0.5_wp*f*rho*vel*abs(vel)
      drho=0.5_wp*vel*abs(vel)*(f+fre*re)
      dvel=rho*abs(vel)*(f+0.5_wp*fre*re)
      ddiam=0.5_wp*rho*vel*abs(vel)*(fre*re/diam-fe*rough/diam**2)
    endif
    if(.not.all(ieee_is_finite([tau,drho,dvel,ddiam])))then
      status=CLOSURE_DERIVATIVE;return
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine stratified_derivatives_si(alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug,der,status)
    !! d(Phi_SI)/d[alpha,rhol,rhog,ul,ug], with Phi divided by pi*D.
    !! No finite-difference perturbation may cross a Reynolds branch here.
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug
    real(wp),intent(out)::der(5)
    integer,intent(out)::status
    real(wp)::gamma,gammai,gamma_a,gammai_a,sg,den,dl,dg,dl_a,dg_a
    real(wp)::tl,tg,ti,tr,tu,td,re,fac,fac_re,ui,rel
    real(wp)::dtl(5),dtg(5),dti(5),drel(5),dui(5)
    real(wp)::wl,wg,wi,wl_a,wg_a,wi_a,grav
    der=invalid_real();status=CLOSURE_DERIVATIVE
    gamma=alpha2gamma(alpha,1e-13_wp,status)
    if(status/=0)return
    sg=sin(PI*gamma)
    if(sg==0.0_wp)then
      status=CLOSURE_DERIVATIVE;return
    endif
    gammai=sg/PI
    gamma_a=-0.5_wp/(sg*sg)
    gammai_a=cos(PI*gamma)*gamma_a
    den=1.0_wp-gamma+gammai
    dl=(1.0_wp-alpha)*D/gamma
    dg=alpha*D/den
    dl_a=-D/gamma-(1.0_wp-alpha)*D*gamma_a/gamma**2
    dg_a=D/den-alpha*D*(-gamma_a+gammai_a)/den**2
    shear_piece_force=strat_piece_freeze(1)
    call shear_derivatives_si(rhol,ul,dl,mul,rough,tl,tr,tu,td,status)
    shear_piece_force=-1
    if(status/=0)return
    dtl=[td*dl_a,tr,0.0_wp,tu,0.0_wp]
    shear_piece_force=strat_piece_freeze(2)
    call shear_derivatives_si(rhog,ug,dg,mug,rough,tg,tr,tu,td,status)
    shear_piece_force=-1
    if(status/=0)return
    dtg=[td*dg_a,0.0_wp,tr,0.0_wp,tu]
    re=rhol*abs(ul)*dl/mul
    if(merge(strat_piece_freeze(3)==0,re<=2000.0_wp,strat_piece_freeze(3)>=0))then
      fac=1.8_wp;fac_re=0.0_wp
    else if(ui_transition_id==1)then
      if(merge(strat_piece_freeze(3)==2,re>=3600.0_wp,strat_piece_freeze(3)>=0))then
        fac=1.0_wp;fac_re=0.0_wp
      else
        fac=3600.0_wp/re;fac_re=-3600.0_wp/re**2
      endif
    else if(merge(strat_piece_freeze(3)==2,re>=2200.0_wp,strat_piece_freeze(3)>=0))then
      fac=1.0_wp;fac_re=0.0_wp
    else
      fac=(1.8_wp*(2200.0_wp-re)+(re-2000.0_wp))/200.0_wp
      fac_re=-0.004_wp
    endif
    drel=[rhol*abs(ul)*dl_a/mul,abs(ul)*dl/mul,0.0_wp,0.0_wp,0.0_wp]
    if(ul/=0.0_wp)drel(4)=rhol*sign(1.0_wp,ul)*dl/mul
    ui=fac*ul
    dui=ul*fac_re*drel
    dui(4)=dui(4)+fac
    rel=ug-ui
    ti=0.5_wp*FI_FANNING*rhog*rel*abs(rel)
    dti=-FI_FANNING*rhog*abs(rel)*dui
    dti(3)=dti(3)+0.5_wp*FI_FANNING*rel*abs(rel)
    dti(5)=dti(5)+FI_FANNING*rhog*abs(rel)
    wg=(1.0_wp-gamma)/alpha
    wl=gamma/(1.0_wp-alpha)
    wi=gammai*(1.0_wp/alpha+1.0_wp/(1.0_wp-alpha))
    wg_a=-gamma_a/alpha-(1.0_wp-gamma)/alpha**2
    wl_a=gamma_a/(1.0_wp-alpha)+gamma/(1.0_wp-alpha)**2
    wi_a=gammai_a*(1.0_wp/alpha+1.0_wp/(1.0_wp-alpha))+ &
      gammai*(-1.0_wp/alpha**2+1.0_wp/(1.0_wp-alpha)**2)
    der=wg*dtg-wl*dtl+wi*dti
    der(1)=der(1)+wg_a*tg-wl_a*tl+wi_a*ti
    grav=G*area*sin(theta)/(PI*D)
    der(2)=der(2)-grav
    der(3)=der(3)+grav
    if(.not.all(ieee_is_finite(der)))then
      der=invalid_real();status=CLOSURE_DERIVATIVE;return
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine stratified_kh_margins(alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug,res,status)
    !! Round 27.6 (diagnostic criterion, SI). Interfacial stability of a stratified state of THIS closure (Burr eq. 8,
    !! which is Barnea & Taitel 1992 eq. [4] multiplied by A/(pi D): same sign, same zero set).
    !!  res(1) IKH  = (rhol-rhog) g cos(theta) A/(rho A'_L) - rhol rhog (ug-ul)^2/(rho^2 RL RG), rho = rhol/RL + rhog/RG,
    !!              A'_L = dA_L/dh_L = S_i (> 0: inviscid KH stable; B&T 1992 eq. [12] without the viscous term)
    !!  res(2) VKH  = IKH - (C_V - C_IV)^2 (> 0: viscous KH stable; B&T 1992 eqs. [12]-[14])
    !!  res(3) X_TD = Taitel & Dukler (1976) eq. [25] with the superficial gas speed |U_GS| (>= 1: stratified unstable)
    !!  res(4) hL/D;  res(5) C_V = (dF/dRL)/(dF/dUGS - dF/dULS) at constant superficial velocities;  res(6) C_IV
    !!  res(7) F_RL = dF/dRL (B&T 1992 eq. [17]: > 0 structurally stable);  res(8) liquid Reynolds number
    !! The derivatives are those of stratified_derivatives_si (within the Reynolds branches of the state).
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug
    real(wp),intent(out)::res(8)
    integer,intent(out)::status
    real(wp)::der(5),gamma,hd,ai,rl_,rg_,rho,civ,dinv,frl,fuls,fugs,cv,ag,fr2
    res=invalid_real();status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug])))return
    if(alpha<=0.0_wp.or.alpha>=1.0_wp.or.rhog<=0.0_wp.or.rhol<=rhog.or.G<=0.0_wp.or.D<=0.0_wp)return
    call stratified_derivatives_si(alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug,der,status)
    if(status/=0)return
    gamma=alpha2gamma(alpha,1e-13_wp,status)
    if(status/=0)return
    status=CLOSURE_DERIVATIVE
    hd=(1.0_wp-cos(PI*gamma))/2.0_wp
    ai=D*sin(PI*gamma)
    if(.not.(ai>0.0_wp))return
    rl_=1.0_wp-alpha;rg_=alpha
    rho=rhol/rl_+rhog/rg_
    civ=(rhol*ul*rg_+rhog*ug*rl_)/(rhol*rg_+rhog*rl_)
    dinv=(rhol-rhog)*G*cos(theta)*area/(rho*ai)-rhol*rhog*(ug-ul)**2/(rho**2*rl_*rg_)
    ! alpha = 1 - RL, ul = ULS/RL, ug = UGS/(1 - RL)
    frl=-der(1)-der(4)*ul/rl_+der(5)*ug/rg_
    fuls=der(4)/rl_;fugs=der(5)/rg_
    if(fugs-fuls==0.0_wp)return
    cv=frl/(fugs-fuls)
    ag=rg_*area
    fr2=rhog/(rhol-rhog)*(rg_*ug)**2/(D*G*cos(theta))
    res=[dinv,dinv-(cv-civ)**2,fr2/(1.0_wp-hd)**2*(area/ag)*(ai/D)/(ag/D**2),hd,cv,civ,frl, &
         rhol*abs(ul)*(rl_*D/gamma)/mul]
    if(.not.all(ieee_is_finite(res)))then
      res=invalid_real();return
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine colebrook_bhagwat(re,relative_rough,y,dy_dre,status)
    !! Eq.118: y=1/sqrt(f_tp), H=y+4*log10(eps/(3.7D)+1.256*y/Re)=0.
    !! H is strictly increasing; safeguarded Newton has one positive root.
    !! This coefficient is the literal correlation input, not the wall-friction
    !! routine with its separate laminar/transition model.
    real(wp),intent(in)::re,relative_rough
    real(wp),intent(out)::y,dy_dre
    integer,intent(out)::status
    real(wp)::lo,hi,q,h,hy,trial,t,k
    integer::i
    y=invalid_real();dy_dre=y;status=CLOSURE_DOMAIN
    if(re<=0.0_wp.or.relative_rough<0.0_wp.or.relative_rough>=3.7_wp)return
    k=4.0_wp/log(10.0_wp);t=1.256_wp/re
    lo=0.0_wp;hi=1.0_wp
    do i=1,64
      q=relative_rough/3.7_wp+t*hi
      h=hi+4.0_wp*log10(q)
      if(h>=0.0_wp)exit
      hi=2.0_wp*hi
    enddo
    if(i>64)return
    y=0.5_wp*hi
    do i=1,100
      q=relative_rough/3.7_wp+t*y
      h=y+4.0_wp*log10(q)
      hy=1.0_wp+k*t/q
      if(abs(h)<=64.0_wp*epsilon(y)*max(1.0_wp,y))exit
      if(h>0.0_wp)then
        hi=y
      else
        lo=y
      endif
      trial=y-h/hy
      if(trial<=lo.or.trial>=hi)trial=0.5_wp*(lo+hi)
      y=trial
    enddo
    if(i>100.or.y<=0.0_wp)then
      y=invalid_real();status=CLOSURE_DERIVATIVE;return
    endif
    dy_dre=(k*t*y/(re*q))/hy
    if(.not.all(ieee_is_finite([y,dy_dre])))then
      y=invalid_real();dy_dre=y;return
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine bhagwat_coefficients_si(alpha,rhol,rhog,ul,ug,theta,D,rough,G,mul,sigma,Cd,Ud,status,dCd,dUd)
    !! Azevedo, Balino & Burr (2015), p.121, eqs.116--128, circular duct.
    !! dCd/dUd, when requested, are with respect to [alpha,rhol,rhog,ul,ug] SI.
    !! Signed velocities are checked, never replaced by absolute values. This
    !! implementation accepts co-current nonnegative phase fluxes only; the
    !! transcription does not establish a countercurrent-film extension.
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,D,rough,G,mul,sigma
    real(wp),intent(out)::Cd,Ud
    integer,intent(out)::status
    real(wp),intent(out),optional::dCd(5),dUd(5)
    real(wp)::jl,jg,j,r,delta,mass,x,beta,re,y,yre,weight,la,c2,c3,c4,frsg,mu_star
    real(wp)::aa,bb,cc,base,logbase,power,qq,tt,vref,co,cd_der(5),ud_der(5)
    real(wp)::djl(5),djg(5),dj(5),dr(5),ddelta(5),dmass(5),dx(5),dbeta(5),dre(5)
    real(wp)::dweight(5),daa(5),dbb(5),dcc(5),dqq(5),dtt(5),dy(5)
    logical::want_derivatives
    Cd=invalid_real();Ud=Cd;status=CLOSURE_INVALID
    if(present(dCd))dCd=Cd
    if(present(dUd))dUd=Cd
    if(.not.all(ieee_is_finite([alpha,rhol,rhog,ul,ug,theta,D,rough,G,mul,sigma])))return
    if(alpha<=0.0_wp.or.alpha>=1.0_wp.or.rhog<=0.0_wp.or.rhol<=rhog)return
    if(D<=0.0_wp.or.G<=0.0_wp.or.mul<=0.0_wp.or.sigma<=0.0_wp.or.rough<0.0_wp)return
    status=CLOSURE_DOMAIN
    if(theta< -50.0_wp*PI/180.0_wp.or.theta>PI/2.0_wp)return
    if(ul<0.0_wp.or.ug<0.0_wp)return
    jl=(1.0_wp-alpha)*ul;jg=alpha*ug;j=jl+jg
    if(j<=0.0_wp)return
    r=rhog/rhol;delta=rhol-rhog
    mass=rhol*jl+rhog*jg
    x=rhog*jg/mass;beta=jg/j
    re=rhol*j*D/mul
    call colebrook_bhagwat(re,rough/D,y,yre,status)
    if(status/=0)return
    ! Eq.116 written with a bounded weight to avoid squaring large Re.
    if(re<1000.0_wp)then
      weight=(re/1000.0_wp)**2/(1.0_wp+(re/1000.0_wp)**2)
    else
      weight=1.0_wp/(1.0_wp+(1000.0_wp/re)**2)
    endif
    co=cos(theta)
    base=(1.0_wp+r*r*co)/(1.0_wp+co)
    logbase=log(base);power=0.2_wp*(1.0_wp-alpha)
    aa=2.0_wp-r*r;bb=exp(power*logbase)
    qq=(2.6_wp-beta)**0.15_wp-1.0_wp/y
    tt=(1.0_wp-x)**1.5_wp
    cc=0.2_wp*(1.0_wp-sqrt(r))*qq*tt
    Cd=aa*(1.0_wp-weight)+(bb+cc)*weight
    mu_star=mul/0.001_wp;c2=1.0_wp
    if(mu_star>10.0_wp)c2=(0.434_wp/log10(mu_star))**0.15_wp
    la=sqrt(sigma/(G*delta))/D;c3=1.0_wp
    if(la<0.025_wp)c3=(la/0.025_wp)**0.9_wp
    c4=1.0_wp;frsg=0.0_wp
    if(theta<0.0_wp)then
      frsg=sqrt(rhog/delta)*jg/sqrt(G*D*co)
      if(frsg<=0.1_wp)c4=-1.0_wp
    endif
    vref=sqrt(G*D*(1.0_wp-r))
    Ud=(0.35_wp*sin(theta)+0.45_wp*co)*vref*sqrt(1.0_wp-alpha)*c2*c3*c4
    if(.not.all(ieee_is_finite([Cd,Ud])))then
      Cd=invalid_real();Ud=Cd;status=CLOSURE_DOMAIN;return
    endif
    want_derivatives=present(dCd).or.present(dUd)
    if(.not.want_derivatives)then
      status=CLOSURE_OK;return
    endif
    ! C4 jumps at Fr_sg=.1 for downhill angles; no derivative is invented.
    if(theta<0.0_wp.and.abs(frsg-0.1_wp)<=64.0_wp*epsilon(frsg))then
      status=CLOSURE_DERIVATIVE;return
    endif
    djl=[-ul,0.0_wp,0.0_wp,1.0_wp-alpha,0.0_wp]
    djg=[ug,0.0_wp,0.0_wp,0.0_wp,alpha];dj=djl+djg
    dr=[0.0_wp,-r/rhol,1.0_wp/rhol,0.0_wp,0.0_wp]
    ddelta=[0.0_wp,1.0_wp,-1.0_wp,0.0_wp,0.0_wp]
    dmass=rhol*djl+rhog*djg;dmass(2)=dmass(2)+jl;dmass(3)=dmass(3)+jg
    dx=rhog*djg;dx(3)=dx(3)+jg;dx=(dx-x*dmass)/mass
    dbeta=(djg-beta*dj)/j
    dre=rhol*D/mul*dj;dre(2)=dre(2)+j*D/mul
    dy=yre*dre;dweight=2.0_wp*weight*(1.0_wp-weight)/re*dre
    daa=-2.0_wp*r*dr
    dbb=bb*power*(2.0_wp*r*co/(1.0_wp+r*r*co))*dr
    dbb(1)=dbb(1)-0.2_wp*bb*logbase
    dqq=-0.15_wp*(2.6_wp-beta)**(-0.85_wp)*dbeta+dy/y**2
    dtt=-1.5_wp*sqrt(1.0_wp-x)*dx
    dcc=0.2_wp*(-0.5_wp*dr/sqrt(r)*qq*tt+(1.0_wp-sqrt(r))*(dqq*tt+qq*dtt))
    cd_der=(1.0_wp-weight)*daa+weight*(dbb+dcc)+(bb+cc-aa)*dweight
    ud_der=-0.5_wp*Ud*dr/(1.0_wp-r)
    ud_der(1)=ud_der(1)-0.5_wp*Ud/(1.0_wp-alpha)
    if(la<0.025_wp)ud_der=ud_der-0.45_wp*Ud*ddelta/delta
    if(.not.all(ieee_is_finite(cd_der)).or..not.all(ieee_is_finite(ud_der)))then
      status=CLOSURE_DERIVATIVE;return
    endif
    if(present(dCd))dCd=cd_der
    if(present(dUd))dUd=ud_der
    status=CLOSURE_OK
  end subroutine
  subroutine drift_coefficients_si(alpha,rhol,rhog,ul,ug,theta,D,G,model,Cd,Ud,status,sigma)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,D,G
    integer,intent(in)::model
    real(wp),intent(out)::Cd,Ud
    integer,intent(out)::status
    real(wp),intent(in),optional::sigma
    real(wp)::vref,fr,j,wfr,gv,gjv,gav,grlv,grgv,sg_
    logical::vkink
    Cd=invalid_real();Ud=Cd;status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([alpha,rhol,rhog,ul,ug,theta,D,G])))return
    if(alpha<=0.0_wp.or.alpha>=1.0_wp.or.rhol<=0.0_wp.or.rhog<=0.0_wp.or.D<=0.0_wp.or.G<0.0_wp)return
    if(model/=BENDIKSEN.and.model/=MONTGOMERY)then
      status=CLOSURE_UNSUPPORTED;return
    endif
    ! Reported inclination coverage of the long-bubble formulation. Signed phase
    ! speeds are retained: opposite phase directions are not clipped to co-current.
    ! Countercurrent-film validation is a separate physical qualification.
    if(theta < -PI/6.0_wp-1e-12_wp.or.theta > PI/2.0_wp+1e-12_wp)then
      status=CLOSURE_DOMAIN;return
    endif
    if(G==0.0_wp)then
      Cd=1.2_wp;Ud=0.0_wp;status=0;return
    endif
    vref=sqrt(G*D)
    if(model==BENDIKSEN.and.drift_extension_active())then
      ! round 27.2: u_g = g(j, alpha, rho) = Cd j + Ud with Cd, Ud functions of (j, alpha, rho_l, rho_g)
      j=(1.0_wp-alpha)*ul+alpha*ug
      sg_=-1.0_wp
      if(present(sigma))sg_=sigma
      call drift_g_si(j,alpha,rhol,rhog,theta,D,G,sg_,gv,gjv,gav,grlv,grgv,vkink,status,Cd,Ud)
      return
    else if(model==BENDIKSEN.and.bendiksen_variant_active())then
      j=(1.0_wp-alpha)*ul+alpha*ug
      call bendiksen_family_si(j,theta,D,G,Cd,Ud,wfr,vkink)
    else if(model==BENDIKSEN)then
      j=(1.0_wp-alpha)*ul+alpha*ug
      fr=abs(j)/vref
      if(bendiksen_linear_transition.and.fr>BEND_FR_LO.and.fr<BEND_FR_HI)then
        wfr=(fr-BEND_FR_LO)/(BEND_FR_HI-BEND_FR_LO)
        Cd=(1.0_wp-wfr)*(1.05_wp+0.15_wp*sin(theta))+wfr*1.2_wp
        Ud=(1.0_wp-wfr)*vref*(0.35_wp*sin(theta)+0.54_wp*cos(theta))+wfr*0.35_wp*vref*sin(theta)
      else if(fr<3.5_wp)then
        Cd=1.05_wp+0.15_wp*sin(theta)
        Ud=vref*(0.35_wp*sin(theta)+0.54_wp*cos(theta))
      else
        Cd=1.2_wp
        Ud=0.35_wp*vref*sin(theta)
      endif
    else
      ! Montgomery (2002), printed p.151, equations 5.43--5.48.
      fr=abs((1.0_wp-alpha)*ul)/vref
      if(fr<3.5_wp)then
        Cd=1.05_wp+0.15_wp*sin(theta)**2
      else
        Cd=1.2_wp
      endif
      Ud=vref*(0.35_wp*sin(theta)+0.54_wp*cos(theta))
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine residual_si(alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug,sigma,model,value,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug,sigma
    integer,intent(in)::model
    real(wp),intent(out)::value
    integer,intent(out)::status
    real(wp)::gamma,gammai,dl,dg,rel,ui,tl,tg,ti,Cd,Ud
    value=invalid_real();status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([alpha,rhol,rhog,ul,ug,theta,D,area,rough,G,mul,mug])))return
    if(alpha<=0.0_wp.or.alpha>=1.0_wp.or.rhol<=0.0_wp.or.rhog<=0.0_wp)return
    if(D<=0.0_wp.or.area<=0.0_wp.or.rough<0.0_wp.or.G<0.0_wp.or.mul<=0.0_wp.or.mug<=0.0_wp)return
    if(abs(area-PI*D**2/4.0_wp)>1e-6_wp*area)return
    if(model==STRATIFIED)then
      if(abs(theta)>=PI/2.0_wp)then
        status=CLOSURE_DOMAIN;return
      endif
      gamma=alpha2gamma(alpha,1e-13_wp,status)
      if(status/=0)return
      gammai=sin(PI*gamma)/PI
      dl=(1.0_wp-alpha)*D/gamma
      dg=alpha*D/(1.0_wp-gamma+gammai)
      rel=rhol*abs(ul)*dl/mul
      if(merge(strat_piece_freeze(3)==0,rel<=2000.0_wp,strat_piece_freeze(3)>=0))then
        ui=1.8_wp*ul
      else if(ui_transition_id==1)then
        ui=ul*merge(1.0_wp,3600.0_wp/rel,merge(strat_piece_freeze(3)==2,rel>=3600.0_wp,strat_piece_freeze(3)>=0))
      else if(merge(strat_piece_freeze(3)==2,rel>=2200.0_wp,strat_piece_freeze(3)>=0))then
        ui=ul
      else
        ui=ul*(1.8_wp*(2200.0_wp-rel)+(rel-2000.0_wp))/200.0_wp
      endif
      shear_piece_force=strat_piece_freeze(1)
      tl=fanning_wall_shear(rhol,ul,dl,mul,rough,status)
      shear_piece_force=-1
      if(status/=0)return
      shear_piece_force=strat_piece_freeze(2)
      tg=fanning_wall_shear(rhog,ug,dg,mug,rough,status)
      shear_piece_force=-1
      if(status/=0)return
      ti=0.5_wp*FI_FANNING*rhog*(ug-ui)*abs(ug-ui)
      ! Burr eq.8 divided by pi*D; beta=-theta (downhill beta positive).
      value=tg*(1.0_wp-gamma)/alpha-tl*gamma/(1.0_wp-alpha)+ &
        ti*gammai*(1.0_wp/(1.0_wp-alpha)+1.0_wp/alpha)- &
        (rhol-rhog)*G*area*sin(theta)/(PI*D)
    else
      if(is_chexal(model))then
        call chexal_residual_si(alpha,rhol,rhog,(1.0_wp-alpha)*ul,alpha*ug,theta,D,G,mul,mug,sigma, &
          value,status,branch=chexal_branch_id(model))
        return
      else if(model==BHAGWAT)then
        call bhagwat_coefficients_si(alpha,rhol,rhog,ul,ug,theta,D,rough,G,mul,sigma,Cd,Ud,status)
      else
        call drift_coefficients_si(alpha,rhol,rhog,ul,ug,theta,D,G,model,Cd,Ud,status,sigma)
      endif
      if(status/=0)return
      value=-alpha*ug+alpha*(Cd*((1.0_wp-alpha)*ul+alpha*ug)+Ud)
    endif
    if(.not.ieee_is_finite(value))then
      value=invalid_real();status=CLOSURE_DOMAIN;return
    endif
    status=CLOSURE_OK
  end subroutine
  subroutine lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol, &
      value,closure_id,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::value
    integer,intent(in),optional::closure_id
    integer,intent(out),optional::status
    integer::model,ierr
    value=invalid_real();ierr=CLOSURE_INVALID
    if(present(status))status=ierr
    if(.not.all(ieee_is_finite([w_u,w_rho,tol,sigma])))return
    if(w_u<=0.0_wp.or.w_rho<=0.0_wp.or.tol<=0.0_wp.or.sigma<0.0_wp)return
    model=BENDIKSEN
    if(theta<0.0_wp)model=STRATIFIED
    if(present(closure_id))model=closure_id
    call residual_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,AREA,EPS,G,MUL,MUG,sigma,model,value,ierr)
    if(ierr==0)then
      if(model==STRATIFIED)then
        value=value/(w_rho*w_u*w_u)
      else
        value=value/w_u
      endif
    endif
    if(present(status))status=ierr
  end subroutine
  subroutine Dlei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol, &
      dfda,dfdrhog,dfdrhol,dfdug,dfdul,closure_id,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::dfda,dfdrhog,dfdrhol,dfdug,dfdul
    integer,intent(in),optional::closure_id
    integer,intent(out),optional::status
    real(wp)::der(5),f0,cd,ud,fr,den,j,dcd(5),dud(5),dj(5),rsi(5),kbl,cl_,ul_
    integer::model,ierr
    logical::blend,vkink
    dfda=invalid_real();dfdrhog=dfda;dfdrhol=dfda;dfdug=dfda;dfdul=dfda
    if(present(status))status=CLOSURE_INVALID
    model=BENDIKSEN
    if(theta<0.0_wp)model=STRATIFIED
    if(present(closure_id))model=closure_id
    call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,f0,model,ierr)
    if(ierr/=0)then
      if(present(status))status=ierr
      return
    endif
    if(is_chexal(model))then
      rsi=[alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u]
      call chexal_derivatives_si(rsi,theta,DH,G,MUL,MUG,sigma,chexal_branch_id(model),der,ierr)
      if(present(status))status=ierr
      if(ierr/=0)return
      dfda=der(1)/w_u;dfdrhol=der(2)*w_rho/w_u;dfdrhog=der(3)*w_rho/w_u
      dfdul=der(4);dfdug=der(5)
      return
    endif
    if(model==BHAGWAT)then
      rsi=[alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u]
      call bhagwat_coefficients_si(rsi(1),rsi(2),rsi(3),rsi(4),rsi(5),theta,DH,EPS,G,MUL,sigma, &
        cd,ud,ierr,dcd,dud)
      if(ierr/=0)then
        if(present(status))status=ierr
        return
      endif
      j=(1.0_wp-alpha)*rsi(4)+alpha*rsi(5)
      dj=[rsi(5)-rsi(4),0.0_wp,0.0_wp,1.0_wp-alpha,alpha]
      der=alpha*(j*dcd+cd*dj+dud)
      der(1)=der(1)-rsi(5)+cd*j+ud
      der(5)=der(5)-alpha
      dfda=der(1)/w_u;dfdrhol=der(2)*w_rho/w_u;dfdrhog=der(3)*w_rho/w_u
      dfdul=der(4);dfdug=der(5)
      if(present(status))status=CLOSURE_OK
      return
    endif
    if(model==BENDIKSEN.or.model==MONTGOMERY)then
      if(model==BENDIKSEN.and.drift_extension_active().and.G>0.0_wp)then
        ! round 27.2: f = -alpha ug + alpha g(j, alpha, rho_l, rho_g)/w_u; exact partials of the same g
        j=(1.0_wp-alpha)*ul+alpha*ug
        call drift_g_si(j*w_u,alpha,rhol*w_rho,rhog*w_rho,theta,DH,G,sigma,f0,kbl,dcd(1),dcd(2),dcd(3),vkink,ierr)
        if(ierr/=0)then
          if(present(status))status=ierr
          return
        endif
        if(vkink)then
          if(present(status))status=CLOSURE_DERIVATIVE
          return
        endif
        dfda=-ug+f0/w_u+alpha*kbl*(ug-ul)+alpha*dcd(1)/w_u
        dfdrhol=alpha*dcd(2)*w_rho/w_u;dfdrhog=alpha*dcd(3)*w_rho/w_u
        dfdug=-alpha+alpha*alpha*kbl
        dfdul=alpha*kbl*(1.0_wp-alpha)
        if(present(status))status=CLOSURE_OK
        return
      endif
      call drift_coefficients_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,G,model,cd,ud,ierr)
      blend=.false.
      if(model==BENDIKSEN.and.bendiksen_variant_active().and.G>0.0_wp)then
        ! round 27.1: f = -alpha ug + alpha g(j)/w_u with g of bendiksen_family_si; dg/dj is the exact derivative of
        ! the same function (it replaces the constant Cd of the legacy branches); kinks are refused as before
        j=(1.0_wp-alpha)*ul+alpha*ug
        call bendiksen_family_si(j*w_u,theta,DH,G,cd,ud,kbl,vkink)
        if(vkink)then
          if(present(status))status=CLOSURE_DERIVATIVE
          return
        endif
        dfda=-ug+cd*j+ud/w_u+alpha*kbl*(ug-ul)
        dfdrhog=0.0_wp;dfdrhol=0.0_wp
        dfdug=-alpha+alpha*alpha*kbl
        dfdul=alpha*kbl*(1.0_wp-alpha)
        if(present(status))status=CLOSURE_OK
        return
      endif
      if(G>0.0_wp)then
        den=sqrt(G*DH)
        j=(1.0_wp-alpha)*ul+alpha*ug
        if(model==BENDIKSEN)then
          fr=abs(j*w_u)/den
        else
          fr=abs((1.0_wp-alpha)*ul*w_u)/den
        endif
        if(model==BENDIKSEN.and.bendiksen_linear_transition)then
          ! kinks of the interpolated coefficients: one-sided derivatives only
          if(abs(fr-BEND_FR_LO)<1e-10_wp.or.abs(fr-BEND_FR_HI)<1e-10_wp)then
            if(present(status))status=CLOSURE_DERIVATIVE
            return
          endif
          blend=fr>BEND_FR_LO.and.fr<BEND_FR_HI
        else if(abs(fr-3.5_wp)<1e-10_wp)then
          if(present(status))status=CLOSURE_DERIVATIVE
          return
        endif
      endif
      ! Coefficients are constant with respect to the five state variables
      ! within each Froude branch. Derivative at the branch jump is undefined.
      j=(1.0_wp-alpha)*ul+alpha*ug
      dfda=-ug+cd*j+ud/w_u+alpha*cd*(ug-ul)
      dfdrhog=0.0_wp;dfdrhol=0.0_wp
      dfdug=-alpha+alpha*alpha*cd
      dfdul=alpha*cd*(1.0_wp-alpha)
      if(blend)then
        ! d/dq of alpha (Cd(j) j + Ud(j)/w_u), Cd and Ud linear in Fr = |j w_u|/sqrt(gD) inside the band
        cl_=1.05_wp+0.15_wp*sin(theta)
        ul_=den*(0.35_wp*sin(theta)+0.54_wp*cos(theta))
        kbl=alpha*sign(1.0_wp,j)*w_u/(den*(BEND_FR_HI-BEND_FR_LO))* &
          ((1.2_wp-cl_)*j+(0.35_wp*den*sin(theta)-ul_)/w_u)
        dfda=dfda+kbl*(ug-ul)
        dfdul=dfdul+kbl*(1.0_wp-alpha)
        dfdug=dfdug+kbl*alpha
      endif
      if(present(status))status=CLOSURE_OK
      return
    endif
    ! Analytic derivatives of the same SI operator, in its selected Reynolds
    ! branches. Central differences near Re=2000 mixed incompatible slopes.
    call stratified_derivatives_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,AREA,EPS,G,MUL,MUG,der,ierr)
    if(ierr/=0)then
      if(present(status))status=ierr
      return
    endif
    den=w_rho*w_u*w_u
    dfda=der(1)/den;dfdrhol=der(2)*w_rho/den;dfdrhog=der(3)*w_rho/den
    dfdul=der(4)*w_u/den;dfdug=der(5)*w_u/den
    if(present(status))status=CLOSURE_OK
  end subroutine
  subroutine CdUd_drift(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,closure_id,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::Cd,Ud
    integer,intent(in),optional::closure_id
    integer,intent(out),optional::status
    integer::model,ierr
    Cd=invalid_real();Ud=Cd
    if(present(status))status=CLOSURE_INVALID
    if(.not.all(ieee_is_finite([w_u,w_rho])).or.w_u<=0.0_wp.or.w_rho<=0.0_wp)return
    model=BENDIKSEN
    if(present(closure_id))model=closure_id
    if(is_chexal(model))then
      if(.not.all(ieee_is_finite([AREA,MUG,tol])).or.AREA<=0.0_wp.or.MUG<=0.0_wp.or.tol<=0.0_wp)return
      if(DH<=0.0_wp)return
      if(abs(AREA-PI*DH**2/4.0_wp)>1e-6_wp*AREA)return
      call chexal_coefficients_si(alpha,rhol*w_rho,rhog*w_rho,(1.0_wp-alpha)*ul*w_u,alpha*ug*w_u, &
        theta,DH,G,MUL,MUG,sigma,Cd,Ud,ierr,branch=chexal_branch_id(model))
    else if(model==BHAGWAT)then
      if(.not.all(ieee_is_finite([AREA,MUG,tol])).or.AREA<=0.0_wp.or.MUG<=0.0_wp.or.tol<=0.0_wp)return
      if(DH<=0.0_wp)return
      if(abs(AREA-PI*DH**2/4.0_wp)>1e-6_wp*AREA)return
      call bhagwat_coefficients_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,EPS,G,MUL,sigma,Cd,Ud,ierr)
    else
      call drift_coefficients_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,G,model,Cd,Ud,ierr,sigma)
    endif
    if(present(status))status=ierr
  end subroutine
  subroutine CdUd_bhagwat(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::Cd,Ud
    integer,intent(out),optional::status
    call CdUd_drift(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,BHAGWAT,status)
  end subroutine
  subroutine CdUd_bendiksen(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::Cd,Ud
    integer,intent(out),optional::status
    call CdUd_drift(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,BENDIKSEN,status)
  end subroutine
  subroutine drift_flux_ndim(ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,value,closure_id,status)
    real(wp),intent(in)::ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::value
    integer,intent(in),optional::closure_id
    integer,intent(out),optional::status
    integer::model
    model=BENDIKSEN
    if(present(closure_id))model=closure_id
    call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,value,model,status)
  end subroutine
  subroutine RelEquilLocalPipe_comp(ul,ug,rhol,rhog,alpha,BETA,DH,AREA,EPS,G,MUL,MUG,w_u,w_rho,tol,value,status)
    real(wp),intent(in)::ul,ug,rhol,rhog,alpha,BETA,DH,AREA,EPS,G,MUL,MUG,w_u,w_rho,tol
    real(wp),intent(out)::value
    integer,intent(out),optional::status
    call lei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,-BETA,DH,AREA,EPS,G,MUL,MUG,0.0_wp,w_u,w_rho,tol,value,STRATIFIED,status)
  end subroutine
  subroutine DRelEquiLocal_pipe_comp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,w_u,w_rho,tol, &
      dfda,dfdrhog,dfdrhol,dfdug,dfdul,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,w_u,w_rho,tol
    real(wp),intent(out)::dfda,dfdrhog,dfdrhol,dfdug,dfdul
    integer,intent(out),optional::status
    call Dlei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,-theta,DH,AREA,EPS,G,MUL,MUG,0.0_wp,w_u,w_rho,tol, &
      dfda,dfdrhog,dfdrhol,dfdug,dfdul,STRATIFIED,status)
  end subroutine
  subroutine CdUd_swananda(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::Cd,Ud
    integer,intent(out),optional::status
    call CdUd_drift(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,Cd,Ud,BHAGWAT,status)
  end subroutine
  subroutine DCdUd_swananda(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol, &
      dC0da,dC0drhol,dC0drhog,dC0dul,dC0dug,dUdda,dUddrhol,dUddrhog,dUddul,dUddug,status)
    real(wp),intent(in)::alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::dC0da,dC0drhol,dC0drhog,dC0dul,dC0dug,dUdda,dUddrhol,dUddrhog,dUddul,dUddug
    integer,intent(out),optional::status
    real(wp)::cd,ud,dc(5),du(5)
    integer::ierr
    dC0da=invalid_real();dC0drhol=dC0da;dC0drhog=dC0da;dC0dul=dC0da;dC0dug=dC0da
    dUdda=dC0da;dUddrhol=dC0da;dUddrhog=dC0da;dUddul=dC0da;dUddug=dC0da
    call CdUd_drift(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,cd,ud,BHAGWAT,ierr)
    if(ierr==0)call bhagwat_coefficients_si(alpha,rhol*w_rho,rhog*w_rho,ul*w_u,ug*w_u,theta,DH,EPS,G,MUL,sigma, &
      cd,ud,ierr,dc,du)
    if(ierr==0)then
      dC0da=dc(1);dC0drhol=dc(2)*w_rho;dC0drhog=dc(3)*w_rho;dC0dul=dc(4)*w_u;dC0dug=dc(5)*w_u
      ! Ud is dimensional in this public API; derivatives are with respect to
      ! the nondimensional arguments, so the chain factors are retained.
      dUdda=du(1);dUddrhol=du(2)*w_rho;dUddrhog=du(3)*w_rho;dUddul=du(4)*w_u;dUddug=du(5)*w_u
    endif
    if(present(status))status=ierr
  end subroutine
  subroutine drift_flux_swananda_ndim(ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,value,status)
    real(wp),intent(in)::ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::value
    integer,intent(out),optional::status
    call drift_flux_ndim(ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol,value,BHAGWAT,status)
  end subroutine
  subroutine Ddrift_flux_swananda_ndim(ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol, &
      dfda,dfdrhog,dfdrhol,dfdug,dfdul,status)
    real(wp),intent(in)::ul,ug,rhol,rhog,alpha,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol
    real(wp),intent(out)::dfda,dfdrhog,dfdrhol,dfdug,dfdul
    integer,intent(out),optional::status
    call Dlei_fechamento_or_ndim_simp(alpha,rhol,rhog,ul,ug,theta,DH,AREA,EPS,G,MUL,MUG,sigma,w_u,w_rho,tol, &
      dfda,dfdrhog,dfdrhol,dfdug,dfdul,BHAGWAT,status)
  end subroutine
  subroutine chexal_derivatives_si(x,theta,D,G,mul,mug,sigma,branch,der,status)
    !! Fourth-order differences of ONE selected residual. A velocity very
    !! close to zero uses a one-sided stencil directed away from the sign
    !! boundary. A local two-sided signature probe first excludes real kinks.
    !! Exact zero is not assigned an invented bilateral derivative.
    real(wp),intent(in)::x(5),theta,D,G,mul,mug,sigma
    integer,intent(in)::branch
    real(wp),intent(out)::der(5)
    integer,intent(out)::status
    real(wp)::xp(5),h,scale,values(6),f0,dc,df,offsets(6),probe,sgn
    integer::sig0,sig,code,k,n,attempt,np,guard_attempt
    logical::valid,one_sided
    der=invalid_real();status=CLOSURE_DERIVATIVE
    call eval(x,f0,code,sig0)
    if(code/=0)then
      status=code;return
    endif
    if(chexal_derivative_complex_step)then
      block
        use module_chexal_1992, only: chexal_residual_cocurrent_cs
        complex(wp)::xc(5),fc
        real(wp)::hc,xg(5),fg_
        integer::cs,csig,gk,gn,gcode,gsig
        logical::kink
        xc=cmplx(x,0.0_wp,wp)
        call chexal_residual_cocurrent_cs(xc,theta,D,G,mul,mug,sigma,fc,cs,csig)
        if(cs==0.and.abs(real(fc)-f0)<=1e-12_wp*max(abs(f0),abs(x(1)*x(5)),tiny(1.0_wp)))then
          ! exact-kink guard: the branch signature must be the same just around x
          kink=.false.
          do gk=1,5
            do gn=-1,1,2
              xg=x;xg(gk)=x(gk)*(1.0_wp+gn*1e-10_wp)
              if(xg(gk)==x(gk))cycle
              call eval(xg,fg_,gcode,gsig)
              if(gcode/=0.or.gsig/=sig0)kink=.true.
            enddo
          enddo
          if(kink)return            ! CLOSURE_DERIVATIVE, as the finite-difference path
          do gk=1,5
            hc=1e-30_wp*max(abs(x(gk)),1e-300_wp)
            xc=cmplx(x,0.0_wp,wp);xc(gk)=cmplx(x(gk),hc,wp)
            call chexal_residual_cocurrent_cs(xc,theta,D,G,mul,mug,sigma,fc,cs,csig)
            if(cs/=0)return
            der(gk)=aimag(fc)/hc
          enddo
          if(.not.all(ieee_is_finite(der)))then
            der=invalid_real();return
          endif
          status=CLOSURE_OK;return
        endif
        ! outside the supported branch: the finite-difference method below is used
      end block
    endif
    do k=1,5
      scale=max(abs(x(k)),1.0_wp)
      if(k==1)scale=min(x(1),1.0_wp-x(1))
      h=epsilon(1.0_wp)**0.2_wp*scale
      one_sided=k>=4.and.x(k)/=0.0_wp.and.abs(x(k))<4*h
      sgn=1.0_wp;np=4
      offsets(:4)=[1.0_wp,-1.0_wp,0.5_wp,-0.5_wp]
      if(one_sided)then
        ! A nearby switch need not be a kink AT the state. Reduce the
        ! bilateral probe until both samples use its piece; never accept
        ! an unresolved switch or an unrepresentable probe. The finite
        ! limit keeps exact switches well above rounding-width plateaus.
        probe=0.125_wp*abs(x(k))
        do guard_attempt=1,16
          valid=.true.
          do n=-1,1,2
            xp=x;xp(k)=x(k)+n*probe
            if(xp(k)==x(k))return
            call eval(xp,values(1),code,sig)
            if(code/=0.or.sig/=sig0)valid=.false.
          enddo
          if(valid)exit
          probe=0.5_wp*probe
        enddo
        if(guard_attempt>16)return
        sgn=sign(1.0_wp,x(k));np=6
        offsets=sgn*[0.5_wp,1.0_wp,1.5_wp,2.0_wp,3.0_wp,4.0_wp]
      endif
      do attempt=1,16
        valid=.true.
        do n=1,np
          xp=x;xp(k)=x(k)+offsets(n)*h
          if(xp(k)==x(k))then
            valid=.false.;exit
          endif
          call eval(xp,values(n),code,sig)
          if(code/=0.or.sig/=sig0)then
            valid=.false.;exit
          endif
        enddo
        if(valid)then
          if(one_sided)then
            dc=(-25*f0+48*values(2)-36*values(4)+16*values(5)-3*values(6))/(12*h*sgn)
            df=(-25*f0+48*values(1)-36*values(2)+16*values(3)-3*values(4))/(6*h*sgn)
          else
            dc=(values(1)-values(2))/(2.0_wp*h)
            df=(values(3)-values(4))/h
          endif
          if(abs(dc-df)<=2e-6_wp*max(abs(df),abs(f0)/scale,1e-9_wp))exit
        endif
        h=0.5_wp*h
      enddo
      if(attempt>16)return
      if(one_sided)then
        der(k)=(16.0_wp*df-dc)/15.0_wp
      else
        der(k)=(4.0_wp*df-dc)/3.0_wp
      endif
    enddo
    if(.not.all(ieee_is_finite(der)))return
    status=CLOSURE_OK
  contains
    subroutine eval(q,f,code,sig)
      real(wp),intent(in)::q(5)
      real(wp),intent(out)::f
      integer,intent(out)::code,sig
      call chexal_residual_si(q(1),q(2),q(3),(1.0_wp-q(1))*q(4),q(1)*q(5), &
        theta,D,G,mul,mug,sigma,f,code,branch=branch,signature=sig)
    end subroutine
  end subroutine
end module module_closure_law
