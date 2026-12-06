program main
  !! Driver similar to Python main.py, using module_steady_state for U0.

  use mod_kinds,               only: wp, i4
  use module_lapack_small,only:structured_gas_row
  use module_feed_contracts,only:feed_contract_t,FLOW_UNSET,gas_eos_coefficient,resolve_feed,equipment_init,eq_Cs,eq_Cf, &
    eq_Ts,eq_Tf,cran_coef
  use module_config,           only: sim_config_t
  use module_solver_utils,     only: fluid_dynamics_t
  use module_single_phase,only:configure_pipe_riser_elevation,global_single_phase,initialize_single_phase_hydrostatic
  use module_catenary,         only: solve_A
  use module_steady_state,     only: EstadoEstacionario_ndim_simp,PHASE_AUTO,PHASE_LIQUID_ONLY,PHASE_GAS_ONLY
  use module_boundary_conditions, only: apply_ghost_cells
  use module_find,             only: compute_primitive_variables, set_stability_params, recovery_bracket_refine
  use module_simulate_pipe_riser, only: pipeline_riser_simulator_t, piecewise_log_unit, piecewise_log_all, &
    piecewise_log_on, full_residual_log_on, full_residual_log_unit, picard_trace_on, picard_trace_unit, &
    seal_lax_log_on, seal_lax_log_unit
  use module_closure_law, only: chexal_derivative_complex_step, bendiksen_linear_transition, ui_transition_id, &
    bendiksen_form_id, bendiksen_blend_id, bendiksen_interval_id, bendiksen_downflow_id, bendiksen_c0h, &
    bendiksen_c0v, bendiksen_v0h, bendiksen_v0v, bendiksen_c0_down, bendiksen_fr_a, bendiksen_fr_b, &
    drift_relation_id, drift_gas_limit_id, gas_limit_b, shi_a, shi_b, shi_fv, shi_a1, shi_a2, shi_m0, shi_n1, &
    shi_n2, shi_ku, drift_factored_id, ablation_mask => evanescent_liquid_ablation
  use mod_void_helpers, only: alpha2gamma_mode
  use, intrinsic :: iso_fortran_env, only: output_unit, error_unit
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite

  implicit none

  ! ------------------------- Namelist parameters -------------------------
  integer(i4)        :: nodes, num_dummy_cells
  real(wp)           :: X, Z, Lp
  real(wp)           :: beta_deg
  real(wp)           :: rho_l0, P_l0
  real(wp)           :: Cl, Rg
  real(wp)           :: mu_l, mu_g
  ! Inlet mass fluxes (per area) [kg/(m^2.s)]
  ! NOTE: In the original Python code:
  !   - mul, mug  = inlet *mass fluxes* (rho*j)
  !   - MUL, MUG  = viscosities
  ! Fortran is case-insensitive, so viscosities are named mu_l/mu_g here.
  ! If mul/mug are negative, liquid mass flux uses rho_l0*jl and gas mass
  ! flux uses the explicitly selected STANDARD or SEPARATOR reference.
  real(wp)           :: mul, mug
  real(wp)           :: eps, D, sigma
  real(wp)           :: CFL, tol, tola, tol_res, tol_inc, G
  ! --- implicit time-step controls (non-dimensional) ---
  real(wp)           :: dt_min, dt_max, dt_start, cfl_target
  ! --- adaptive dt control based on Newton iterations ---
  integer(i4)        :: it_target, newton_fast, newton_slow
  logical            :: use_it_target
  real(wp)           :: it_p, dt_fac_min, dt_fac_max, dt_growth, dt_shrink
  ! --- Jacobian quality / debug ---
  logical            :: jac_dissipation_fd, debug_dfduj_check
  real(wp)           :: jac_dissipation_fd_eps, debug_dfduj_eps
  integer(i4)        :: debug_dfduj_cell

  real(wp)           :: Ps, jl, jg, Tgas, time_dim
  ! Backward-compatible aliases (some inputs use different names)
  real(wp)           :: mesh_ratio
  real(wp)           :: T_scenario, time_phys
  real(wp)           :: gamma_g
  character(len=16) :: gas_eos, gas_flow_basis, flux_scheme, junction_model, junction_trace, junction_flux, junction_riser_limit
  character(len=16) :: junction_transmission, junction_seal
  real(wp) :: junction_seal_face_tol
  integer :: junction_seal_curve_steps, junction_t1_curve_steps
  character(len=16) :: junction_seal_jacobian, junction_seal_alpha0, chexal_derivative, junction_t1_acoustic_curve
  character(len=8) :: junction_t1_curve_events
  character(len=8) :: junction_t1_curve_step, junction_t1_frozen_recovery, junction_t1_event_locate
  real(wp) :: junction_t1_curve_rtol
  character(len=16) :: newton_jacobian
  character(len=16) :: bendiksen_transition   ! round 26: 'STEP' (printed BBN 2010) | 'LINEAR' (original code, opt-in)
  ! round 27.1 (opt-in, EXPERIMENTAL; see module_closure_law): Bendiksen-family variants
  character(len=16) :: bendiksen_form        ! 'BBN' (default) | 'BBN_SIN2' | 'B1984'
  character(len=16) :: bendiksen_blend       ! 'LEGACY' (default: bendiksen_transition) | 'WLINEAR' | 'SMOOTH' | 'VBHERM'
  character(len=16) :: bendiksen_interval    ! 'B1984' (default) | 'FIXED' (bendiksen_fr_lo, bendiksen_fr_hi)
  character(len=16) :: bendiksen_downflow    ! 'ABS' (default) | 'B1984'
  real(wp) :: bendiksen_fr_lo, bendiksen_fr_hi, bendiksen_b1984_c0h, bendiksen_b1984_c0v, bendiksen_b1984_v0h, &
    bendiksen_b1984_v0v, bendiksen_b1984_c0_down
  ! round 27.2 (opt-in, experimental): single-phase gas limit of the riser drift relation (see module_closure_law)
  character(len=16) :: drift_relation         ! 'BENDIKSEN' (default) | 'SHI2005'
  character(len=16) :: drift_gas_limit        ! 'NONE' (default) | 'SHI_PROFILE'
  character(len=12) :: gas_limit_recovery     ! round 27.3: 'DIRECT' (default) | 'FACTORED'
  character(len=12) :: junction_gas_reversal  ! round 27.3: 'OFF' (default) | 'MIRROR_SLUG'; r27.4: 'MIRROR_H7R'
  character(len=8) :: junction_h7r_scale     ! round 27.5: 'GAS' (default, R27.4) | 'MIXTURE'
  character(len=16) :: stratified_stability  ! round 27.6: 'OFF' (default) | 'BARNEA1991' (diagnostic)
  character(len=16) :: interfacial_velocity_transition  ! round 27.6: 'LINEAR' (default) | 'MONOTONE' (experimental)
  integer :: evanescent_liquid_ablation       ! round 27.3 diagnostic bit mask (0 default)
  real(wp) :: drift_gas_limit_b, shi2005_a, shi2005_b, shi2005_fv, shi2005_a1, shi2005_a2, shi2005_m0, shi2005_n1, &
    shi2005_n2, shi2005_ku
  character(len=16) :: junction_seal_flux_scale   ! round 27: 'FLUX' (default) | 'ACOUSTIC' (opt-in, liquid-left seal)
  character(len=8) :: domain_monitor              ! round 27: 'OFF' (default) | 'WARN' | 'STOP' (run-time domain monitor)
  character(len=16) :: recovery_root_test         ! round 27: 'RESIDUAL' (default) | 'BRACKET' (recovery search termination)
  integer :: junction_t1_acoustic_substeps
  character(len=16) :: u1_storage, junction_seal_ijac_u2, roe_path_quadrature, bdf2_dissipation, bdf2_admissibility
  character(len=8) :: time_scheme, closure_geometry_cache
  character(len=16) :: closure_selection, burr_criterion, junction_front
  character(len=14) :: junction_trace_regime
  character(len=12) :: burr_probe_basis
  logical :: burr_probe_diagnostics
  integer :: front_init_cell
  real(wp) :: front_init_offset
  character(len=20) :: front_momentum_jump
  character(len=12) :: gas_flux_positivity, newton_gas_update, boundary_jacobian_u2, riser_front, junction_h4_start
  character(len=8) :: restart_write, riser_head_outlet
  character(len=12) :: riser_head_dissolve, riser_head_start
  character(len=8) :: riser_head_exit
  character(len=12) :: eigen_gas_row
  character(len=16) :: outlet_backflow
  character(len=8) :: restart_closure_change
  character(len=12) :: newton_liquid_update
  character(len=8) :: liquid_flux_positivity
  real(wp) :: outlet_liquid_head_m
  character(len=8) :: front_split_start, bdf2_remap_history, gas_flux_jacobian
  character(len=512) :: inlet_gas_table, separator_pressure_table
  character(len=12) :: newton_linear_scaling
  ! round 24: lumped equipment
  character(len=12) :: separator_model, gas_feed_model
  character(len=8) :: gas_flux_bound_speed
  real(wp) :: separator_volume_m3, separator_liquid_m3, separator_level_tau_s, separator_downstream_Pa, separator_temperature_K
  real(wp) :: feed_pressure_Pa, feed_volume_m3, feed_temperature_K, feed_ref_inlet_Pa, valve_gamma
  real(wp) :: cran_s104_diameter_m, cran_s104_height_m, cran_s104_head_m, cran_level_zero_m, cran_level_span_m
  real(wp) :: cran_level_sp, cran_lc_kp, cran_lc_ti_s, cran_lc_td_s, cran_lc_tf_s, cran_lc_tt_s, cran_lv_tau_s
  real(wp) :: cran_lv_open_eq, cran_ret_dz_m, cran_gasline_dp_Pa, cran_s101_gas_m3, cran_pc_kc_perbar, cran_pc_ti_s
  real(wp) :: cran_pc_tt_s, cran_pc_tau_s, cran_pc_open_eq
  integer :: equip_status
  real(wp) :: outlet_reservoir_alpha
  character(len=12) :: gas_residual_scale
  character(len=8) :: spatial_reconstruction, muscl_limiter
  logical :: global_balance
  character(len=512) :: restart_file
  integer :: closure_pipe_drift, regime_max_updates
  logical :: junction_seal_unqualified_riser
  real(wp), allocatable :: u1_lo_file(:)
  real(wp) :: lo_vals(4)
  character(len=512) :: lo_line
  character(len=1024) :: parse_only_out
  integer :: parse_only_status
  logical :: out_dir_holds_run
  real(wp) :: junction_seal_alpha0_threshold
  logical :: momentum_ledger
  character(len=16)::boundary_method
  integer::outlet_reservoir_phase,initial_phase_hint
  character(len=16)::single_phase_mode,source_scheme,initial_phase
  character(len=16)::liquid_flow_basis
  type(feed_contract_t)::feed
  integer::feed_status,initialization_iteration
  real(wp)::target_gl,target_gg,inlet_contract_error,initial_pin
  real(wp),allocatable::initial_face_pressures(:)
  character(len=20) :: dissipation_mode
  character(len=16) :: newton_globalization
  character(len=32) :: pipe_regime_mode
  real(wp)::checkpoint_interval_s
  real(wp) :: Cg_fixed, P_standard, T_standard, dt_min_s, dt_max_s, dt_start_s
  real(wp) :: perturbation_amplitude, output_interval_s, field_interval_s
  integer(i4) :: n_riser, closure_riser, closure_pipe, sim_status, steady_status, output_closure, output_status
  integer(i4) :: closure_riser_requested, closure_pipe_requested, contract_unit
  integer, allocatable :: effective_ids(:)
  integer(i4)        :: quad_points, max_iter, max_workers, save_every, newton_max
  character(len=32)  :: regime

  ! (Optional) SS1 control parameters used in some Python decks.
  ! Parsed for input compatibility (may be unused depending on your build).
  real(wp)           :: pb_dp_on, pb_dp_off

  ! --- Pipeline stability switch hysteresis (CriteriaStabFlow) ---
  real(wp)           :: stab_si_on, stab_si_off
  logical            :: stab_use_hysteresis


  character(len=256) :: out_dir
  character(len=512) :: initial_u_file
  logical           :: use_muscl
  namelist /PARAMS/ nodes, num_dummy_cells, X, Z, Lp, beta_deg, D, eps, mesh_ratio, &
                    rho_l0, P_l0, Cl, Rg, mu_l, mu_g, mul, mug, sigma, G, &
                    CFL, tol, tola, tol_res, tol_inc, dt_min, dt_max, dt_start, cfl_target, &
                    it_target, use_it_target, it_p, dt_fac_min, dt_fac_max, dt_growth, dt_shrink, newton_fast, newton_slow, quad_points, Ps, jl, jg, Tgas, time_dim, T_scenario, time_phys, &
                    gamma_g, max_iter, max_workers, save_every, newton_max, regime, use_muscl, out_dir, initial_u_file, jac_dissipation_fd, jac_dissipation_fd_eps, debug_dfduj_check, debug_dfduj_cell, debug_dfduj_eps, &
                    pb_dp_on, pb_dp_off, &
                    stab_si_on, stab_si_off, stab_use_hysteresis, &
                    gas_eos, gas_flow_basis, liquid_flow_basis, single_phase_mode, source_scheme, initial_phase, outlet_reservoir_phase, boundary_method, Cg_fixed, P_standard, T_standard, n_riser, closure_riser, closure_pipe, pipe_regime_mode, &
                    checkpoint_interval_s, dt_min_s, dt_max_s, dt_start_s, perturbation_amplitude, output_interval_s, field_interval_s, flux_scheme, junction_model, junction_trace, junction_flux, junction_riser_limit, dissipation_mode, newton_globalization, junction_transmission, &
                    junction_seal, junction_seal_face_tol, junction_seal_curve_steps, junction_seal_jacobian, junction_t1_curve_steps, momentum_ledger, &
                    junction_seal_alpha0, junction_seal_alpha0_threshold, chexal_derivative, junction_t1_acoustic_curve, junction_t1_curve_events, junction_t1_curve_step, junction_t1_curve_rtol, junction_t1_frozen_recovery, &
                    junction_t1_event_locate, newton_jacobian, junction_t1_acoustic_substeps, u1_storage, junction_seal_ijac_u2, &
                    roe_path_quadrature, time_scheme, bdf2_dissipation, bdf2_admissibility, closure_geometry_cache, junction_seal_unqualified_riser, &
                    closure_selection, burr_criterion, closure_pipe_drift, regime_max_updates, junction_front, junction_trace_regime, &
                    burr_probe_basis, burr_probe_diagnostics, &
                    front_init_cell, front_init_offset, front_momentum_jump, gas_flux_positivity, &
                    newton_gas_update, boundary_jacobian_u2, riser_front, junction_h4_start, restart_write, restart_file, riser_head_outlet, global_balance, riser_head_dissolve, riser_head_start, gas_residual_scale, spatial_reconstruction, muscl_limiter, &
                    riser_head_exit, eigen_gas_row, outlet_backflow, outlet_reservoir_alpha, outlet_liquid_head_m, restart_closure_change, newton_liquid_update, liquid_flux_positivity, front_split_start, bdf2_remap_history, gas_flux_jacobian, &
                    inlet_gas_table, separator_pressure_table, newton_linear_scaling, &
                    separator_model, separator_volume_m3, separator_liquid_m3, separator_level_tau_s, separator_downstream_Pa, &
                    separator_temperature_K, gas_feed_model, feed_pressure_Pa, feed_volume_m3, feed_temperature_K, &
                    feed_ref_inlet_Pa, valve_gamma, gas_flux_bound_speed, &
                    cran_s104_diameter_m, cran_s104_height_m, cran_s104_head_m, cran_level_zero_m, cran_level_span_m, &
                    cran_level_sp, cran_lc_kp, cran_lc_ti_s, cran_lc_td_s, cran_lc_tf_s, cran_lc_tt_s, cran_lv_tau_s, &
                    cran_lv_open_eq, cran_ret_dz_m, cran_gasline_dp_Pa, cran_s101_gas_m3, cran_pc_kc_perbar, cran_pc_ti_s, &
                    cran_pc_tt_s, cran_pc_tau_s, cran_pc_open_eq, bendiksen_transition, junction_seal_flux_scale, &
                    domain_monitor, recovery_root_test, bendiksen_form, bendiksen_blend, bendiksen_interval, &
                    bendiksen_downflow, bendiksen_fr_lo, bendiksen_fr_hi, bendiksen_b1984_c0h, bendiksen_b1984_c0v, &
                    bendiksen_b1984_v0h, bendiksen_b1984_v0v, bendiksen_b1984_c0_down, drift_relation, &
                    drift_gas_limit, drift_gas_limit_b, shi2005_a, shi2005_b, shi2005_fv, shi2005_a1, shi2005_a2, &
                    shi2005_m0, shi2005_n1, shi2005_n2, shi2005_ku, gas_limit_recovery, evanescent_liquid_ablation, junction_h7r_scale, junction_gas_reversal, &
                    stratified_stability, interfacial_velocity_transition
  ! ------------------------------ Locals ---------------------------------
  type(sim_config_t)            :: cfg
  type(pipeline_riser_simulator_t) :: sim
  type(fluid_dynamics_t)        :: fd

  integer(i4) :: i, nd, Nss, N, ios, ios_open
  real(wp)    :: CA, Lr, AREA
  real(wp)    :: Cg
  real(wp)    :: Pb, rhog, rhol
  real(wp)    :: ml_flux, mg_flux
  real(wp)           :: ntime, omega_t
  real(wp)    :: beta_rad

  ! Adimensionalization outputs (match Python solver_utils.adimensionalizar)
  real(wp) :: nCg, nCl, nP_l0, nrho_l0
  real(wp) :: nPs, nPb, njl, njg
  real(wp) :: nmul, nmug
  real(wp) :: omega_c, omega_P, omega_rho, omega_u

  ! Steady-state vectors (dimensionless)
  real(wp), allocatable :: vns(:), vnp(:)
  real(wp), allocatable :: physical_faces(:)
  real(wp), allocatable :: nrhogv(:), nrholv(:)
  real(wp), allocatable :: alphav(:), nugv(:), nulv(:)
  real(wp), allocatable :: thetav(:), njlv(:), njgv(:)

  ! Extended arrays (with ghost cells)
  real(wp), allocatable :: U(:,:), vns_ext(:), thetav_ext(:)

  ! Output primitives
  real(wp) :: alpha_i, nrhol_i, nrhog_i, P_nd, ul_nd, ug_nd
  integer(i4) :: phase
  real(wp) :: rho_l_dim, rho_g_dim, ul_dim, ug_dim, P_dim, s_dim
  character(len=128) :: outname
  character(len=256) :: infile
  character(len=256) :: iomsg

  ! -------------------------- Defaults (safe) ----------------------------
  nodes           = 41
  num_dummy_cells = 2
  X = 6.435_wp
  Z = 9.886_wp
  Lp = 57.4_wp
  beta_deg = 2.0_wp
  rho_l0 = 997.05_wp
  P_l0   = 101325.0_wp
  Cl = 1498.0_wp
  Rg = 287.053_wp
  mu_l = 0.89e-3_wp
  mu_g = 1.85e-5_wp
  ! Optional inlet mass fluxes (kg/m^2/s). If <=0, they will be computed from jl/jg.
  mul  = FLOW_UNSET
  mug  = FLOW_UNSET
  eps  = 4.6e-5_wp
  D    = (2.54e-2_wp)*2.0_wp
  sigma = 7.28e-2_wp
  ! For implicit BE/Newton, we can use a much larger "effective CFL".
  CFL = 50.0_wp
  tol  = 1.0e-10_wp
  tola = 1.0e-8_wp
  ! If tol_res / tol_inc are not provided in the namelist, they will be set = tol after reading.
  tol_res = -1.0_wp
  tol_inc = -1.0_wp
  ! --- dt bounds (non-dimensional). If <=0 in input, defaults are used later.
  dt_min = -1.0_wp
  dt_max = -1.0_wp
  dt_start = -1.0_wp
  cfl_target = -1.0_wp

  ! --- adaptive dt control defaults ---
  use_it_target = .true.
  it_target     = 7
  it_p          = 0.7_wp
  dt_fac_min    = 0.5_wp
  dt_fac_max    = 2.0_wp
  dt_growth     = 1.2_wp
  dt_shrink     = 0.5_wp
  newton_fast   = 5
  newton_slow   = 10

  ! --- Jacobian quality / debug defaults ---
  jac_dissipation_fd      = .false.
  jac_dissipation_fd_eps  = 1.0e-6_wp
  debug_dfduj_check       = .false.
  debug_dfduj_cell        = 0
  debug_dfduj_eps         = 1.0e-6_wp

  G    = 9.81_wp
  Ps   = 2.06e5_wp
  jl   = 0.84_wp
  jg   = 0.46_wp
  Tgas = 311.95_wp
  time_dim = 20.0_wp
  mesh_ratio = 1.0_wp
  T_scenario = -1.0_wp
  time_phys  = -1.0_wp
  gamma_g = 1.4_wp

  ! Optional SS1 thresholds (parsed for compatibility; may be unused)
  pb_dp_on  = 1.05_wp
  pb_dp_off = 0.98_wp

  ! Pipeline stability (hysteresis)
  stab_si_on  = 1.0_wp
  stab_si_off = 0.9_wp
  stab_use_hysteresis = .true.
  quad_points = 3
  max_iter = 10000000
  newton_max = 18
  max_workers = 1
    save_every = 10
  regime = 'OSC'
  out_dir = 'output'
  initial_u_file = ''

  use_muscl = .false.
  n_riser = 0
  ! Development default (21/11/2026): CHEXAL_1992 air-water, AUTO branch, in
  ! every riser cell, face, junction trace, steady profile and boundary.
  ! Bhagwat (3) and Bendiksen (2) remain explicit legacy/comparison choices.
  ! The sentinel -1 records whether the deck REQUESTED a closure (contract).
  closure_riser = -1
  ! Sentinel distinguishes an explicitly supplied drift closure from a default.
  closure_pipe = -1
  pipe_regime_mode = 'FIXED_STRATIFIED'
  gas_eos = 'ISOTHERMAL'
  gas_flow_basis = 'STANDARD'
  liquid_flow_basis = 'LEGACY'
  single_phase_mode='STRICT';source_scheme='POINT';boundary_method='LEGACY'
  outlet_reservoir_phase=0;initial_phase='AUTO';initial_phase_hint=PHASE_AUTO
  checkpoint_interval_s=60
  Cg_fixed = 343.0_wp
  P_standard = 101300.0_wp
  T_standard = 293.15_wp
  dt_min_s = -1.0_wp
  dt_max_s = 0.20_wp
  dt_start_s = 0.01_wp
  perturbation_amplitude = 0.01_wp
  output_interval_s = 1.0_wp
  field_interval_s = 30.0_wp
  flux_scheme = 'ROE'
  junction_model = 'MATCHED'
  junction_trace = 'CENTER'
  junction_flux = 'ROE'
  junction_riser_limit = 'NONE'
  junction_transmission = 'T2'
  junction_seal = 'OFF'
  junction_seal_face_tol = 1e-11_wp
  junction_seal_curve_steps = 0
  junction_seal_jacobian = 'FD'
  junction_t1_curve_steps = 8
  junction_seal_alpha0 = 'DIRECT'
  junction_seal_alpha0_threshold = 1e-10_wp
  chexal_derivative = 'FD'
  bendiksen_transition = 'STEP'
  bendiksen_form = 'BBN'; bendiksen_blend = 'LEGACY'; bendiksen_interval = 'B1984'; bendiksen_downflow = 'ABS'
  bendiksen_fr_lo = -1.0_wp; bendiksen_fr_hi = -1.0_wp
  bendiksen_b1984_c0h = 1.00_wp; bendiksen_b1984_c0v = 1.20_wp; bendiksen_b1984_v0h = 0.471_wp
  bendiksen_b1984_v0v = 0.35_wp; bendiksen_b1984_c0_down = 0.98_wp
  drift_relation = 'BENDIKSEN'; drift_gas_limit = 'NONE'; drift_gas_limit_b = 0.3_wp
  gas_limit_recovery = 'DIRECT'; evanescent_liquid_ablation = 0; junction_gas_reversal = 'OFF'; junction_h7r_scale = 'GAS'
  stratified_stability = 'OFF'
  interfacial_velocity_transition = 'LINEAR'
  shi2005_a = 1.2_wp; shi2005_b = 0.3_wp; shi2005_fv = 1.0_wp; shi2005_a1 = 0.2_wp; shi2005_a2 = 0.4_wp
  shi2005_m0 = 1.0_wp; shi2005_n1 = 0.5_wp; shi2005_n2 = 2.0_wp; shi2005_ku = -1.0_wp
  newton_jacobian = 'UPGRADE_FD'
  junction_t1_acoustic_substeps = 1
  u1_storage = 'DOUBLE'
  junction_seal_ijac_u2 = 'RELATIVE'
  junction_seal_flux_scale = 'FLUX'
  domain_monitor = 'OFF'
  recovery_root_test = 'RESIDUAL'
  roe_path_quadrature = 'GAUSS'
  time_scheme = 'BE'
  bdf2_dissipation = 'EXTRAPOLATED'
  bdf2_admissibility = 'EXTRAPOLATION'
  closure_geometry_cache = 'OFF'
  closure_selection = 'FIXED'
  junction_front = 'AT_FACE'
  junction_trace_regime = 'OFF'
  burr_probe_basis = 'STATE'
  burr_probe_diagnostics = .false.
  front_init_cell = 0
  front_init_offset = 0.0_wp
  front_momentum_jump = 'NONE'
  gas_flux_positivity = 'OFF'
  newton_gas_update = 'LINEAR'
  boundary_jacobian_u2 = 'CENTERED'
  restart_write = 'OFF'
  riser_head_outlet = 'CELL'
  riser_head_dissolve = 'OFF'
  riser_head_start = 'LIST'
  riser_head_exit = 'NONE'
  eigen_gas_row = 'LAPACK'
  outlet_backflow = 'REFUSE'
  front_split_start = 'CELL'
  bdf2_remap_history = 'NONE'
  gas_flux_jacobian = 'PSI'
  inlet_gas_table = ''
  separator_pressure_table = ''
  newton_linear_scaling = 'NONE'
  separator_model = 'CONSTANT'; gas_feed_model = 'CONSTANT'
  separator_volume_m3 = 0.0_wp; separator_liquid_m3 = 0.0_wp; separator_level_tau_s = 0.0_wp
  separator_downstream_Pa = 101325.0_wp; separator_temperature_K = -1.0_wp
  feed_pressure_Pa = 0.0_wp; feed_volume_m3 = 0.0_wp; feed_temperature_K = -1.0_wp; feed_ref_inlet_Pa = -1.0_wp
  valve_gamma = 1.4_wp
  gas_flux_bound_speed = 'WAVE'
  cran_s104_diameter_m = 0.5_wp; cran_s104_height_m = 0.5_wp; cran_s104_head_m = 0.0762_wp
  cran_level_zero_m = -1.0_wp; cran_level_span_m = 0.5_wp; cran_level_sp = -1.0_wp
  cran_lc_kp = -1.0_wp; cran_lc_ti_s = 0.0_wp; cran_lc_td_s = 0.0_wp; cran_lc_tf_s = 0.0_wp; cran_lc_tt_s = 0.0_wp
  cran_lv_tau_s = 0.0_wp; cran_lv_open_eq = -1.0_wp; cran_ret_dz_m = -huge(1.0_wp); cran_gasline_dp_Pa = -1.0_wp
  cran_s101_gas_m3 = -1.0_wp; cran_pc_kc_perbar = -1.0_wp; cran_pc_ti_s = 0.0_wp; cran_pc_tt_s = 0.0_wp
  cran_pc_tau_s = 0.0_wp; cran_pc_open_eq = -1.0_wp
  outlet_reservoir_alpha = -1.0_wp
  outlet_liquid_head_m = 0.0_wp
  restart_closure_change = 'REFUSE'
  newton_liquid_update = 'LINEAR'
  liquid_flux_positivity = 'OFF'
  gas_residual_scale = 'FLOOR'
  spatial_reconstruction = 'NONE'
  muscl_limiter = 'MINMOD'
  global_balance = .false.
  restart_file = ''
  riser_front = 'OFF'
  junction_h4_start = 'CELL'
  burr_criterion = 'TAITEL_DUKLER'
  closure_pipe_drift = 3
  regime_max_updates = 4
  ! Round 13 (P1.3, exploratory only): lets the seal junction run with a riser closure it was
  ! NOT qualified for (anything but CHEXAL_1992). Every result of such a run is NOT_VERIFIED.
  junction_seal_unqualified_riser = .false.
  junction_t1_acoustic_curve = 'LINEAR'
  junction_t1_curve_events = 'LEGACY'
  junction_t1_curve_step = 'FIXED'
  junction_t1_frozen_recovery = 'OFF'
  junction_t1_event_locate = 'PLAIN'
  junction_t1_curve_rtol = 1.0e-10_wp
  momentum_ledger = .false.
  dissipation_mode = 'LAGGED'
  newton_globalization = 'LINE_SEARCH'
  ! ------------------------------ Read -----------------------------------
  infile = 'input_params.nml'
  if (command_argument_count() >= 1) then
    call get_command_argument(1, infile)
  end if

  write(output_unit,'(a,1x,a)') '[INFO] Reading input file:', trim(infile)
  flush(output_unit)

  open(unit=10, file=trim(infile), status='old', action='read', iostat=ios, iomsg=iomsg)
  if (ios /= 0) then
    write(error_unit,'(a,1x,a)') '[ERROR] Could not open input file. file=', trim(infile)
    write(error_unit,'(a,1x,a)') '  iomsg:', trim(iomsg)
    flush(error_unit)
    error stop 1
  else
    read(10, nml=PARAMS, iostat=ios, iomsg=iomsg)
    if (ios /= 0) then
      write(error_unit,'(a,i0)') '[ERROR] Failed reading namelist PARAMS. iostat=', ios
      write(error_unit,'(a,1x,a)') '  file=', trim(infile)
      write(error_unit,'(a,1x,a)') '  iomsg:', trim(iomsg)
      stop 1
    end if
    ! Round 11 (P0.1) provenance: PRIMS_PARSE_ONLY_OUT=<file> writes the namelist exactly as
    ! read (every key, defaults included) and stops before any directory or output is created.
    call get_environment_variable('PRIMS_PARSE_ONLY_OUT',parse_only_out,status=parse_only_status)
    if(parse_only_status==0.and.len_trim(parse_only_out)>0)then
      open(newunit=ios,file=trim(parse_only_out),status='replace',action='write')
      write(ios,nml=PARAMS)
      close(ios)
      stop 'parse-only: effective namelist written; nothing else done'
    endif

    ! mul/mug are inlet mass fluxes (rho*j). If provided (>0), they will override
    ! the internally computed fluxes from jl/jg (see below).

    ! Accept alternative names used by some input decks
    if (T_scenario > 0.0_wp) Tgas = T_scenario
    if (time_phys  > 0.0_wp) time_dim = time_phys
    close(10)

    write(output_unit,'(a,i0,2a)') '[INFO] Input parsed: nodes=', nodes, '  regime=', trim(regime)
    flush(output_unit)

    ! --- If tol_res/tol_inc were not explicitly provided, follow tol ---
    if (tol_res <= 0.0_wp) tol_res = tol
    if (tol_inc <= 0.0_wp) tol_inc = tol

    ! Configure pipeline stability hysteresis thresholds (CriteriaStabFlow)
    call set_stability_params(si_on_in=stab_si_on, si_off_in=stab_si_off, enable_hysteresis=stab_use_hysteresis)

  end if

  closure_riser_requested=closure_riser;closure_pipe_requested=closure_pipe
  if(closure_riser==-1)closure_riser=5
  select case(trim(pipe_regime_mode))
  case('FIXED_STRATIFIED','AUTO_BURR15')
    if(closure_pipe/=-1.and.closure_pipe/=1) &
      error stop 'FIXED_STRATIFIED and diagnostic AUTO_BURR15 require closure_pipe=1 or omission'
    closure_pipe=1
  case('FIXED_DRIFT')
    if(closure_pipe<2.or.closure_pipe>7) &
      error stop 'FIXED_DRIFT requires explicit closure_pipe in 2..7'
  case default
    error stop 'Unknown pipe_regime_mode: use FIXED_STRATIFIED, FIXED_DRIFT or AUTO_BURR15'
  end select
  if(trim(pipe_regime_mode)=='AUTO_BURR15') &
    write(output_unit,'(a)') '[MODEL] AUTO_BURR15 is diagnostic only; pipe operator remains stratified'
  if(closure_riser<1.or.closure_riser>7)error stop 'Unsupported riser closure ID: use 1..7'
  select case(closure_riser)
  case(5)
    write(output_unit,'(a)') '[MODEL] CHEXAL_1992 air-water; branch selection required for countercurrent ambiguity'
  case(6)
    write(output_unit,'(a)') '[MODEL] CHEXAL_1992 air-water; explicitly selected high-alpha branch'
  case(7)
    write(output_unit,'(a)') '[MODEL] CHEXAL_1992 air-water; explicitly selected low-alpha branch'
  end select
  nd = num_dummy_cells
  if (n_riser <= 0) n_riser = max(2, nodes/2)
  if (nodes<2 .or. nd<1 .or. min(X,Z,Lp,D,Cl,Rg,Tgas,P_standard,T_standard,Ps,rho_l0,P_l0)<=0.0_wp) &
    error stop 'Invalid geometry, mesh or material domain'
  if (beta_deg<0.0_wp .or. beta_deg>=90.0_wp) error stop 'beta_deg is a positive downhill angle'
  if (trim(flux_scheme)/='ROE'.and.trim(flux_scheme)/='RUSANOV') error stop 'Unknown flux_scheme'
  if (trim(junction_model)/='MATCHED'.and.trim(junction_model)/='BLOCKING'.and. &
      trim(junction_model)/='CONSERVATIVE') error stop 'Unknown junction_model'
  if (trim(junction_trace)/='CENTER'.and.trim(junction_trace)/='STEADY') error stop 'Unknown junction_trace'
  if (trim(junction_flux)/='ROE'.and.trim(junction_flux)/='PHASE_UPWIND') error stop 'Unknown junction_flux'
  if (trim(junction_riser_limit)/='NONE'.and.trim(junction_riser_limit)/='ALPHA0') error stop 'Unknown junction_riser_limit'
  if (trim(dissipation_mode)/='LAGGED'.and.trim(dissipation_mode)/='FULLY_IMPLICIT'.and.trim(dissipation_mode)/='PICARD') &
    error stop 'Unknown dissipation_mode: LAGGED (default), FULLY_IMPLICIT or PICARD (experimental)'
  if (mu_l<=0.0_wp .or. mu_g<=0.0_wp .or. eps<0.0_wp .or. eps/D>=1.0_wp) error stop 'Invalid viscosities/roughness'
  if(trim(newton_globalization)/='LINE_SEARCH'.and.trim(newton_globalization)/='ACTIVE_SET') &
    error stop 'Unknown newton_globalization'
  ! Options whose physics/numerics were derived or qualified ONLY with the
  ! Bhagwat riser closure are refused with any other riser closure, instead
  ! of running silently inactive or unqualified (no automatic fallback).
  if(trim(newton_globalization)=='ACTIVE_SET'.and.closure_riser/=3) &
    error stop 'ACTIVE_SET admissibility margin is qualified only for closure_riser=3 (Bhagwat)'
  if(closure_riser>=5.and.trim(junction_flux)/='ROE') &
    error stop 'Experimental junction_flux (E1) is not qualified with CHEXAL_1992; use ROE'
  if(closure_riser>=5.and.trim(junction_riser_limit)/='NONE') &
    error stop 'Experimental junction_riser_limit (E2) is not qualified with CHEXAL_1992; use NONE'
  if(trim(junction_transmission)/='T2'.and.trim(junction_transmission)/='T1') &
    error stop 'Unknown junction_transmission: use T2 (default) or T1 (experimental)'
  if(trim(junction_transmission)=='T1'.and.(trim(junction_model)/='MATCHED'.or.trim(junction_flux)/='ROE'.or. &
     trim(junction_riser_limit)/='NONE'.or.trim(junction_trace)/='CENTER')) &
    error stop 'junction_transmission=T1 is qualified only with MATCHED, ROE, CENTER traces and no riser limit'
  if(trim(junction_seal)/='OFF'.and.trim(junction_seal)/='LIQUID_BRIDGE'.and.trim(junction_seal)/='H4_ONLY') &
    error stop 'Unknown junction_seal: use OFF (default), LIQUID_BRIDGE or H4_ONLY (experimental)'
  if(trim(junction_seal)/='OFF'.and.trim(junction_transmission)/='T1') &
    error stop 'junction_seal=LIQUID_BRIDGE|H4_ONLY requires junction_transmission=T1'
  if(.not.junction_seal_unqualified_riser.and.(trim(junction_seal)/='OFF'.and.(closure_pipe/=1.or.closure_riser/=5))) &
    error stop 'junction_seal=LIQUID_BRIDGE|H4_ONLY is qualified only with the stratified pipe (1) and CHEXAL_1992 riser (5)'
  if(.not.(junction_seal_curve_steps==0.or.(junction_seal_curve_steps>=8.and.junction_seal_curve_steps<=256))) &
    error stop 'junction_seal_curve_steps must be 0 (legacy adaptive rule) or lie in [8, 256]'
  if(trim(junction_seal_jacobian)/='FD'.and.trim(junction_seal_jacobian)/='IMPLICIT') &
    error stop 'Unknown junction_seal_jacobian: use FD (default) or IMPLICIT (experimental)'
  if(trim(junction_seal_jacobian)=='IMPLICIT'.and.trim(junction_seal)=='OFF') &
    error stop 'junction_seal_jacobian=IMPLICIT requires junction_seal=LIQUID_BRIDGE or H4_ONLY'
  if(.not.(junction_t1_curve_steps>=4.and.junction_t1_curve_steps<=256)) &
    error stop 'junction_t1_curve_steps must lie in [4, 256]'
  if(.not.(junction_seal_face_tol>=1e-14_wp.and.junction_seal_face_tol<=1e-9_wp)) &
    error stop 'junction_seal_face_tol must lie in [1e-14, 1e-9]'
  if(trim(junction_seal_alpha0)/='DIRECT'.and.trim(junction_seal_alpha0)/='ASYMPTOTIC') &
    error stop 'Unknown junction_seal_alpha0: use DIRECT (default) or ASYMPTOTIC (experimental)'
  if(trim(junction_seal_alpha0)=='ASYMPTOTIC'.and.(trim(junction_seal)=='OFF'.or.junction_seal_curve_steps==0)) &
    error stop 'junction_seal_alpha0=ASYMPTOTIC requires junction_seal and junction_seal_curve_steps>0'
  if(.not.(junction_seal_alpha0_threshold>=1e-14_wp.and.junction_seal_alpha0_threshold<=1e-8_wp)) &
    error stop 'junction_seal_alpha0_threshold must lie in [1e-14, 1e-8]'
  if(trim(chexal_derivative)/='FD'.and.trim(chexal_derivative)/='COMPLEX_STEP') &
    error stop 'Unknown chexal_derivative: use FD (default) or COMPLEX_STEP (experimental)'
  chexal_derivative_complex_step = trim(chexal_derivative)=='COMPLEX_STEP'
  if(trim(bendiksen_transition)/='STEP'.and.trim(bendiksen_transition)/='LINEAR') &
    error stop 'Unknown bendiksen_transition: use STEP (default, printed BBN 2010) or LINEAR (original code, Fr 3.495-3.505)'
  bendiksen_linear_transition = trim(bendiksen_transition)=='LINEAR'
  select case(trim(bendiksen_form))
  case('BBN'); bendiksen_form_id = 0
  case('BBN_SIN2'); bendiksen_form_id = 1
  case('B1984'); bendiksen_form_id = 2
  case default; error stop 'Unknown bendiksen_form: use BBN (default), BBN_SIN2 or B1984 (experimental, round 27.1)'
  end select
  select case(trim(bendiksen_blend))
  case('LEGACY'); bendiksen_blend_id = 0
  case('WLINEAR'); bendiksen_blend_id = 1
  case('SMOOTH'); bendiksen_blend_id = 2
  case('VBHERM'); bendiksen_blend_id = 3
  case default; error stop 'Unknown bendiksen_blend: use LEGACY (default), WLINEAR, SMOOTH or VBHERM (experimental)'
  end select
  if(bendiksen_blend_id/=0.and.bendiksen_linear_transition) &
    error stop 'bendiksen_blend other than LEGACY requires bendiksen_transition=STEP (the blend replaces the transition)'
  select case(trim(bendiksen_interval))
  case('B1984'); bendiksen_interval_id = 0
  case('FIXED'); bendiksen_interval_id = 1
    if(.not.(bendiksen_fr_lo>0.0_wp.and.bendiksen_fr_hi>bendiksen_fr_lo)) &
      error stop 'bendiksen_interval=FIXED requires 0 < bendiksen_fr_lo < bendiksen_fr_hi'
  case default; error stop 'Unknown bendiksen_interval: use B1984 (default) or FIXED'
  end select
  bendiksen_fr_a = bendiksen_fr_lo; bendiksen_fr_b = bendiksen_fr_hi
  select case(trim(bendiksen_downflow))
  case('ABS'); bendiksen_downflow_id = 0
  case('B1984'); bendiksen_downflow_id = 1
  case default; error stop 'Unknown bendiksen_downflow: use ABS (default) or B1984 (experimental)'
  end select
  if(.not.(bendiksen_b1984_c0h>0.0_wp.and.bendiksen_b1984_c0v>0.0_wp.and.bendiksen_b1984_v0h>=0.0_wp.and. &
      bendiksen_b1984_v0v>=0.0_wp.and.bendiksen_b1984_c0_down>0.0_wp)) &
    error stop 'bendiksen_b1984_* coefficients must be positive'
  bendiksen_c0h = bendiksen_b1984_c0h; bendiksen_c0v = bendiksen_b1984_c0v; bendiksen_v0h = bendiksen_b1984_v0h
  bendiksen_v0v = bendiksen_b1984_v0v; bendiksen_c0_down = bendiksen_b1984_c0_down
  ! round 27.2: gas limit of the riser drift relation (experimental; closure_riser = 2 code path only)
  select case(trim(drift_relation))
  case('BENDIKSEN'); drift_relation_id = 0
  case('SHI2005'); drift_relation_id = 1
  case default; error stop 'Unknown drift_relation: use BENDIKSEN (default) or SHI2005 (experimental, round 27.2)'
  end select
  select case(trim(drift_gas_limit))
  case('NONE'); drift_gas_limit_id = 0
  case('SHI_PROFILE'); drift_gas_limit_id = 1
  case default; error stop 'Unknown drift_gas_limit: use NONE (default) or SHI_PROFILE (experimental, round 27.2)'
  end select
  if((drift_relation_id/=0.or.drift_gas_limit_id/=0).and.closure_riser/=2) &
    error stop 'drift_relation/drift_gas_limit act on the drift relation of closure_riser=2 only'
  if(drift_relation_id==1.and.(drift_gas_limit_id/=0.or.bendiksen_form_id/=0.or.bendiksen_blend_id/=0.or. &
      bendiksen_downflow_id/=0.or.bendiksen_linear_transition)) &
    error stop 'drift_relation=SHI2005 replaces the Bendiksen family: leave bendiksen_* and drift_gas_limit at defaults'
  if(drift_gas_limit_id==1)then
    ! Shi eq. 7 (d(alpha C0)/d alpha > 0 and d(Vm C0)/dVm > 0) holds if B < (2 - A)/A for every branch value A
    if(.not.(drift_gas_limit_b>0.0_wp.and.drift_gas_limit_b<1.0_wp)) error stop 'drift_gas_limit_b must lie in (0,1)'
    if(drift_gas_limit_b>=(2.0_wp-max(1.2_wp,bendiksen_c0v,bendiksen_c0h,1.05_wp))/max(1.2_wp,bendiksen_c0v,bendiksen_c0h)) &
      error stop 'drift_gas_limit_b violates B < (2 - A)/A (Shi et al. 2005, eq. 7) for the branch C0 of the active form'
  endif
  if(drift_relation_id==1)then
    if(.not.(shi2005_a>=1.0_wp.and.shi2005_a<=1.5_wp.and.shi2005_b>=0.0_wp.and.shi2005_b<1.0_wp.and. &
        shi2005_b<(2.0_wp-shi2005_a)/shi2005_a.and.shi2005_fv>0.0_wp.and.shi2005_a1>0.0_wp.and. &
        shi2005_a2>shi2005_a1.and.shi2005_a2<1.0_wp.and.shi2005_m0>0.0_wp)) &
      error stop 'SHI2005 parameters: 1<=A<=1.5, 0<=B<(2-A)/A, Fv>0, 0<a1<a2<1, m0>0 (Shi et al. 2005)'
  endif
  ! Round 27.3 (opt-in): factored relative-velocity form of the gas-limit drift relation (module_closure_law)
  select case(trim(gas_limit_recovery))
  case('DIRECT'); drift_factored_id = 0
  case('FACTORED'); drift_factored_id = 1
  case default; error stop 'Unknown gas_limit_recovery: use DIRECT (default, round 27.2) or FACTORED (round 27.3)'
  end select
  if(drift_factored_id/=0.and.drift_relation_id==0.and.drift_gas_limit_id==0) &
    error stop 'gas_limit_recovery=FACTORED needs a gas limit of the drift relation (drift_gas_limit or drift_relation=SHI2005)'
  if(evanescent_liquid_ablation<0.or.evanescent_liquid_ablation>3) error stop 'evanescent_liquid_ablation: bit mask 0..3'
  if(evanescent_liquid_ablation/=0.and.drift_factored_id/=0) &
    error stop 'evanescent_liquid_ablation is a diagnostic of the DIRECT (round 27.2) path only'
  ablation_mask = evanescent_liquid_ablation
  gas_limit_b = drift_gas_limit_b
  shi_a = shi2005_a; shi_b = shi2005_b; shi_fv = shi2005_fv; shi_a1 = shi2005_a1; shi_a2 = shi2005_a2
  shi_m0 = shi2005_m0; shi_n1 = shi2005_n1; shi_n2 = shi2005_n2; shi_ku = shi2005_ku
  if(trim(recovery_root_test)/='RESIDUAL'.and.trim(recovery_root_test)/='BRACKET') &
    error stop 'Unknown recovery_root_test: use RESIDUAL (default) or BRACKET (round 27)'
  recovery_bracket_refine = trim(recovery_root_test)=='BRACKET'
  if(trim(junction_t1_acoustic_curve)/='LINEAR'.and.trim(junction_t1_acoustic_curve)/='PIECEWISE'.and. &
     trim(junction_t1_acoustic_curve)/='INTEGRAL') &
    error stop 'Unknown junction_t1_acoustic_curve: use LINEAR (default), PIECEWISE or INTEGRAL (round 27.5, experimental)'
  if(trim(junction_t1_acoustic_curve)=='PIECEWISE'.and.trim(junction_transmission)/='T1') &
    error stop 'junction_t1_acoustic_curve=PIECEWISE requires junction_transmission=T1'
  if(junction_t1_acoustic_substeps==0.or.abs(junction_t1_acoustic_substeps)>16384) &
    error stop 'junction_t1_acoustic_substeps must lie in [1, 16384] (negative: RK4 cross-check, diagnostic)'
  ! R27.8 (opt-in): with the INTEGRAL curve, substeps > 1 is the number M of RK4 pressure sub-steps (t1s_curve_int;
  ! 1 keeps M = 2, the R27.5 value). Negative values stay a PIECEWISE-only diagnostic.
  if(junction_t1_acoustic_substeps/=1.and.trim(junction_t1_acoustic_curve)/='PIECEWISE'.and. &
     .not.(trim(junction_t1_acoustic_curve)=='INTEGRAL'.and.junction_t1_acoustic_substeps>1)) &
    error stop 'junction_t1_acoustic_substeps/=1 requires junction_t1_acoustic_curve=PIECEWISE (or INTEGRAL with substeps > 1)'
  if(trim(junction_t1_curve_events)/='LEGACY'.and.trim(junction_t1_curve_events)/='FROZEN') &
    error stop 'Unknown junction_t1_curve_events: use LEGACY (default) or FROZEN (R27.8, experimental)'
  if(trim(junction_t1_curve_events)=='FROZEN'.and.trim(junction_t1_acoustic_curve)/='INTEGRAL') &
    error stop 'junction_t1_curve_events=FROZEN requires junction_t1_acoustic_curve=INTEGRAL'
  if(trim(junction_t1_curve_step)/='FIXED'.and.trim(junction_t1_curve_step)/='ADAPTIVE'.and. &
     trim(junction_t1_curve_step)/='REFINE') &
    error stop 'Unknown junction_t1_curve_step: use FIXED (default), ADAPTIVE or REFINE (R27.8, experimental)'
  if(trim(junction_t1_curve_step)/='FIXED'.and.trim(junction_t1_curve_events)/='FROZEN') &
    error stop 'junction_t1_curve_step=ADAPTIVE/REFINE requires junction_t1_curve_events=FROZEN'
  if(trim(junction_t1_frozen_recovery)/='OFF'.and.trim(junction_t1_frozen_recovery)/='NATURAL') &
    error stop 'Unknown junction_t1_frozen_recovery: use OFF (default) or NATURAL (R27.8, experimental)'
  if(trim(junction_t1_frozen_recovery)/='OFF'.and.trim(junction_t1_curve_events)/='FROZEN') &
    error stop 'junction_t1_frozen_recovery=NATURAL requires junction_t1_curve_events=FROZEN'
  if(trim(junction_t1_event_locate)/='PLAIN'.and.trim(junction_t1_event_locate)/='CONTRACT') &
    error stop 'Unknown junction_t1_event_locate: use PLAIN (default) or CONTRACT (R27.8, experimental)'
  if(trim(junction_t1_event_locate)/='PLAIN'.and.trim(junction_t1_curve_events)/='FROZEN') &
    error stop 'junction_t1_event_locate=CONTRACT requires junction_t1_curve_events=FROZEN'
  if(.not.(junction_t1_curve_rtol>=1.0e-14_wp.and.junction_t1_curve_rtol<=1.0e-4_wp)) &
    error stop 'junction_t1_curve_rtol must lie in [1e-14, 1e-4]'
  if(trim(junction_seal_ijac_u2)/='RELATIVE'.and.trim(junction_seal_ijac_u2)/='PRESSURE') &
    error stop 'Unknown junction_seal_ijac_u2: use RELATIVE (default) or PRESSURE (experimental)'
  if(trim(junction_seal_flux_scale)/='FLUX'.and.trim(junction_seal_flux_scale)/='ACOUSTIC') &
    error stop 'Unknown junction_seal_flux_scale: use FLUX (default) or ACOUSTIC (round 27, liquid-left seal)'
  if(trim(domain_monitor)/='OFF'.and.trim(domain_monitor)/='WARN'.and.trim(domain_monitor)/='STOP') &
    error stop 'Unknown domain_monitor: use OFF (default), WARN or STOP (round 27)'
  if(trim(u1_storage)/='DOUBLE'.and.trim(u1_storage)/='DELTA') &
    error stop 'Unknown u1_storage: use DOUBLE (default) or DELTA (experimental)'
  if(trim(u1_storage)=='DELTA'.and.trim(newton_globalization)/='LINE_SEARCH') &
    error stop 'u1_storage=DELTA requires newton_globalization=LINE_SEARCH'
  if(trim(newton_jacobian)/='UPGRADE_FD'.and.trim(newton_jacobian)/='ASSEMBLED'.and.trim(newton_jacobian)/='COUPLED') &
    error stop 'Unknown newton_jacobian: use UPGRADE_FD (default), ASSEMBLED or COUPLED (experimental)'
  if(trim(newton_jacobian)=='COUPLED'.and.(trim(dissipation_mode)/='FULLY_IMPLICIT'.or.jac_dissipation_fd)) &
    error stop 'newton_jacobian=COUPLED requires dissipation_mode=FULLY_IMPLICIT and jac_dissipation_fd=.false.'
  if(trim(roe_path_quadrature)/='GAUSS'.and.trim(roe_path_quadrature)/='SPLIT') &
    error stop 'Unknown roe_path_quadrature: use GAUSS (default) or SPLIT (experimental)'
  if(trim(time_scheme)/='BE'.and.trim(time_scheme)/='BDF2') &
    error stop 'Unknown time_scheme: use BE (default) or BDF2 (experimental)'
  if(trim(time_scheme)=='BDF2'.and.(trim(newton_globalization)/='LINE_SEARCH'.or.trim(single_phase_mode)=='REDUCED')) &
    error stop 'time_scheme=BDF2 requires newton_globalization=LINE_SEARCH and single_phase_mode/=REDUCED'
  if(trim(bdf2_dissipation)/='EXTRAPOLATED'.and.trim(bdf2_dissipation)/='OLD') &
    error stop 'Unknown bdf2_dissipation: use EXTRAPOLATED (default) or OLD'
  if(trim(bdf2_admissibility)/='EXTRAPOLATION'.and.trim(bdf2_admissibility)/='HISTORY') &
    error stop 'Unknown bdf2_admissibility: use EXTRAPOLATION (default) or HISTORY'
  select case(trim(closure_geometry_cache))
  case('OFF')
    alpha2gamma_mode=0
  case('MEMO')
    alpha2gamma_mode=1
  case('NEWTON')
    alpha2gamma_mode=2
  case default
    error stop 'Unknown closure_geometry_cache: use OFF (default), MEMO or NEWTON (experimental)'
  end select
  if(trim(closure_selection)/='FIXED'.and.trim(closure_selection)/='DYNAMIC_BURR') &
    error stop 'Unknown closure_selection: use FIXED (default) or DYNAMIC_BURR (experimental)'
  if(trim(burr_criterion)/='TAITEL_DUKLER'.and.trim(burr_criterion)/='BURR53'.and.trim(burr_criterion)/='PRINTED') &
    error stop 'Unknown burr_criterion: use TAITEL_DUKLER (default), BURR53 or PRINTED'
  if(trim(closure_selection)=='DYNAMIC_BURR'.and.(closure_pipe/=1.or.closure_pipe_drift<2.or.closure_pipe_drift>7)) &
    error stop 'closure_selection=DYNAMIC_BURR needs closure_pipe=1 and closure_pipe_drift in 2..7'
  if(regime_max_updates<0)error stop 'regime_max_updates must be >= 0'
  if(trim(junction_trace_regime)/='OFF'.and.trim(junction_trace_regime)/='BURR_TD'.and. &
     trim(junction_trace_regime)/='ADJACENT_CELL'.and.trim(junction_trace_regime)/='CHARACTERISTIC') &
    error stop 'Unknown junction_trace_regime: use OFF (default), ADJACENT_CELL, BURR_TD or CHARACTERISTIC (experimental)'
  if(trim(junction_trace_regime)/='OFF'.and.(trim(closure_selection)/='DYNAMIC_BURR'.or.trim(junction_transmission)/='T1')) &
    error stop 'junction_trace_regime other than OFF needs closure_selection=DYNAMIC_BURR and junction_transmission=T1'
  if(trim(burr_probe_basis)/='STATE'.and.trim(burr_probe_basis)/='FLOW_RATES') &
    error stop 'Unknown burr_probe_basis: use STATE (default) or FLOW_RATES (experimental)'
  if((trim(burr_probe_basis)/='STATE'.or.burr_probe_diagnostics).and.trim(closure_selection)/='DYNAMIC_BURR') &
    error stop 'burr_probe_basis=FLOW_RATES and burr_probe_diagnostics need closure_selection=DYNAMIC_BURR'
  if(trim(junction_front)/='AT_FACE'.and.trim(junction_front)/='SUBCELL') &
    error stop 'Unknown junction_front: use AT_FACE (default) or SUBCELL (experimental)'
  ! Round 27.7: SUBCELL also accepts closure_selection=DYNAMIC_BURR. The two-phase part of the front cell then
  ! uses the regime chosen from its own stratified candidate (front_two_phase_closure), with the complete
  ! Rankine-Hugoniot split for a drift-flux part; every other pipe cell keeps the round 16 state function.
  if(trim(junction_front)=='SUBCELL'.and.(trim(junction_seal)/='LIQUID_BRIDGE'.or.closure_pipe/=1.or. &
     trim(junction_seal_jacobian)/='IMPLICIT')) &
    error stop 'junction_front=SUBCELL needs junction_seal=LIQUID_BRIDGE, IMPLICIT seal Jacobian and closure_pipe=1'
  if(trim(junction_front)=='SUBCELL'.and.((trim(time_scheme)/='BE'.and. &
     .not.(trim(time_scheme)=='BDF2'.and.trim(bdf2_admissibility)=='HISTORY')).or.trim(newton_globalization)/='LINE_SEARCH'.or. &
     trim(newton_jacobian)=='COUPLED'.or.trim(flux_scheme)=='RUSANOV')) &
    error stop 'junction_front=SUBCELL needs time_scheme=BE (or BDF2 with bdf2_admissibility=HISTORY), LINE_SEARCH, no COUPLED/RUSANOV'
  if(front_init_cell<0.or.(front_init_cell/=0.and.trim(junction_front)/='SUBCELL')) &
    error stop 'front_init_cell needs junction_front=SUBCELL and must be >= 0'
  if(trim(front_momentum_jump)/='NONE'.and.trim(front_momentum_jump)/='RANKINE_HUGONIOT') &
    error stop 'Unknown front_momentum_jump: use NONE (default) or RANKINE_HUGONIOT'
  if(trim(front_momentum_jump)/='NONE'.and.trim(junction_front)/='SUBCELL') &
    error stop 'front_momentum_jump needs junction_front=SUBCELL'
  if(trim(gas_flux_positivity)/='OFF'.and.trim(gas_flux_positivity)/='PROBE'.and.trim(gas_flux_positivity)/='LIMITED' &
     .and.trim(gas_flux_positivity)/='LIMITED_UP') &
    error stop 'Unknown gas_flux_positivity: use OFF (default), PROBE, LIMITED or LIMITED_UP'
  if(trim(gas_residual_scale)/='FLOOR'.and.trim(gas_residual_scale)/='FLUX'.and.trim(gas_residual_scale)/='FLUX_FROZEN') &
    error stop 'Unknown gas_residual_scale: use FLOOR (default), FLUX or FLUX_FROZEN'
  if(trim(spatial_reconstruction)/='NONE'.and.trim(spatial_reconstruction)/='MUSCL') &
    error stop 'Unknown spatial_reconstruction: use NONE (default) or MUSCL'
  if(trim(muscl_limiter)/='MINMOD'.and.trim(muscl_limiter)/='VANLEER'.and.trim(muscl_limiter)/='MC') &
    error stop 'Unknown muscl_limiter: use MINMOD (default), VANLEER or MC'
  if(trim(spatial_reconstruction)=='MUSCL'.and.(trim(newton_globalization)/='LINE_SEARCH'.or. &
     trim(dissipation_mode)/='LAGGED'.or.trim(newton_jacobian)/='ASSEMBLED'.or.trim(flux_scheme)=='RUSANOV'.or. &
     trim(single_phase_mode)=='REDUCED'.or.use_muscl.or.jac_dissipation_fd)) &
    error stop 'spatial_reconstruction=MUSCL needs LINE_SEARCH, LAGGED dissipation, newton_jacobian=ASSEMBLED, Roe, no REDUCED single phase'
  if(trim(gas_flux_positivity(1:7))=='LIMITED'.and.(trim(flux_scheme)=='RUSANOV'.or.trim(newton_jacobian)=='COUPLED')) &
    error stop 'gas_flux_positivity=LIMITED is not available with RUSANOV or COUPLED'
  if(trim(newton_gas_update)/='LINEAR'.and.trim(newton_gas_update)/='EXPONENTIAL') &
    error stop 'Unknown newton_gas_update: use LINEAR (default) or EXPONENTIAL'
  if(trim(newton_gas_update)=='EXPONENTIAL'.and.trim(newton_globalization)/='LINE_SEARCH') &
    error stop 'newton_gas_update=EXPONENTIAL needs newton_globalization=LINE_SEARCH'
  if(trim(boundary_jacobian_u2)/='CENTERED'.and.trim(boundary_jacobian_u2)/='FORWARD') &
    error stop 'Unknown boundary_jacobian_u2: use CENTERED (default) or FORWARD'
  if(trim(restart_write)/='OFF'.and.trim(restart_write)/='LAST'.and.trim(restart_write)/='ALL') &
    error stop 'Unknown restart_write: use OFF (default), LAST or ALL'
  if(trim(riser_head_outlet)/='CELL'.and.trim(riser_head_outlet)/='TRACE') &
    error stop 'Unknown riser_head_outlet: use CELL (default) or TRACE'
  if(trim(riser_head_outlet)=='TRACE'.and.trim(riser_front)/='HEAD') &
    error stop 'riser_head_outlet=TRACE needs riser_front=HEAD'
  if(trim(riser_head_dissolve)/='OFF'.and.trim(riser_head_dissolve)/='NO_LIQUID'.and.trim(riser_head_dissolve)/='NO_JUMP') &
    error stop 'Unknown riser_head_dissolve: use OFF (default), NO_LIQUID or NO_JUMP'
  if(trim(riser_head_start)/='LIST'.and.trim(riser_head_start)/='FIXED_POINT') &
    error stop 'Unknown riser_head_start: use LIST (default) or FIXED_POINT'
  if((trim(riser_head_dissolve)/='OFF'.or.trim(riser_head_start)/='LIST').and.trim(riser_front)/='HEAD') &
    error stop 'riser_head_dissolve / riser_head_start need riser_front=HEAD'
  if(trim(newton_linear_scaling)/='NONE'.and.trim(newton_linear_scaling)/='EQUILIBRATED') &
    error stop 'Unknown newton_linear_scaling: use NONE (default) or EQUILIBRATED'
  if(trim(gas_flux_jacobian)/='PSI'.and.trim(gas_flux_jacobian)/='EXACT') &
    error stop 'Unknown gas_flux_jacobian: use PSI (default) or EXACT'
  if(trim(bdf2_remap_history)/='NONE'.and.trim(bdf2_remap_history)/='RESTART') &
    error stop 'Unknown bdf2_remap_history: use NONE (default) or RESTART'
  ! round 24: lumped equipment (opt-in)
  if(trim(separator_model)/='CONSTANT'.and.trim(separator_model)/='DYNAMIC'.and.trim(separator_model)/='CRANFIELD') &
    error stop 'Unknown separator_model: use CONSTANT (default), DYNAMIC or CRANFIELD'
  if(trim(separator_model)=='CRANFIELD')then
    ! round 25: S104 + S101 with level and pressure control. Every unknown parameter must be given explicitly.
    if(len_trim(separator_pressure_table)>0)error stop 'separator_model=CRANFIELD excludes separator_pressure_table'
    if(.not.(min(cran_s104_diameter_m,cran_s104_height_m,cran_s104_head_m,cran_level_span_m)>0.0_wp)) &
      error stop 'CRANFIELD: S104 diameter, height, head height and level span must be > 0'
    if(.not.(cran_level_sp>0.0_wp.and.cran_level_sp<1.0_wp))error stop 'CRANFIELD: cran_level_sp (fraction of span) in (0,1)'
    if(.not.(cran_lc_kp>0.0_wp))error stop 'CRANFIELD: cran_lc_kp > 0 required (valve fraction per span fraction)'
    if(.not.(min(cran_lc_ti_s,cran_lc_td_s,cran_lc_tf_s,cran_lc_tt_s,cran_lv_tau_s,cran_pc_ti_s,cran_pc_tt_s, &
      cran_pc_tau_s)>=0.0_wp))error stop 'CRANFIELD: controller and actuator times must be >= 0'
    if(cran_lc_td_s>0.0_wp.and..not.(cran_lc_tf_s>0.0_wp))error stop 'CRANFIELD: derivative action needs cran_lc_tf_s > 0'
    if(.not.(cran_lv_open_eq>0.0_wp.and.cran_lv_open_eq<1.0_wp))error stop 'CRANFIELD: cran_lv_open_eq in (0,1) required'
    if(.not.(cran_pc_open_eq>0.0_wp.and.cran_pc_open_eq<1.0_wp))error stop 'CRANFIELD: cran_pc_open_eq in (0,1) required'
    if(.not.(cran_ret_dz_m>-1.0e6_wp))error stop 'CRANFIELD: cran_ret_dz_m (S104 bottom above S101 inlet, m) required'
    if(.not.(cran_gasline_dp_Pa>0.0_wp))error stop 'CRANFIELD: cran_gasline_dp_Pa > 0 required'
    if(.not.(cran_s101_gas_m3>0.0_wp))error stop 'CRANFIELD: cran_s101_gas_m3 > 0 required'
    if(.not.(cran_pc_kc_perbar>0.0_wp))error stop 'CRANFIELD: cran_pc_kc_perbar > 0 required'
    if(.not.(separator_downstream_Pa>0.0_wp.and.separator_downstream_Pa<Ps-cran_gasline_dp_Pa)) &
      error stop 'CRANFIELD needs 0 < separator_downstream_Pa < Ps - cran_gasline_dp_Pa'
  endif
  if(trim(gas_feed_model)/='CONSTANT'.and.trim(gas_feed_model)/='VALVE'.and.trim(gas_feed_model)/='VOLUME_VALVE') &
    error stop 'Unknown gas_feed_model: use CONSTANT (default), VALVE or VOLUME_VALVE'
  if(trim(separator_model)=='DYNAMIC')then
    if(len_trim(separator_pressure_table)>0)error stop 'separator_model=DYNAMIC excludes separator_pressure_table'
    if(.not.(separator_volume_m3>0.0_wp.and.separator_liquid_m3>=0.0_wp.and.separator_liquid_m3<separator_volume_m3)) &
      error stop 'separator_model=DYNAMIC needs separator_volume_m3 > separator_liquid_m3 >= 0'
    if(.not.(separator_level_tau_s>=0.0_wp))error stop 'separator_level_tau_s must be >= 0 (0: ideal level control)'
    if(.not.(separator_downstream_Pa>0.0_wp.and.separator_downstream_Pa<Ps)) &
      error stop 'separator_model=DYNAMIC needs 0 < separator_downstream_Pa < Ps (gas leaves the separator)'
  endif
  if(trim(gas_feed_model)/='CONSTANT')then
    if(len_trim(inlet_gas_table)>0)error stop 'gas_feed_model excludes inlet_gas_table'
    if(.not.(feed_pressure_Pa>Ps))error stop 'gas_feed_model needs feed_pressure_Pa > Ps (upstream of the inlet)'
    if(trim(gas_feed_model)=='VOLUME_VALVE'.and..not.(feed_volume_m3>0.0_wp)) &
      error stop 'gas_feed_model=VOLUME_VALVE needs feed_volume_m3 > 0'
  endif
  if(.not.(valve_gamma>1.0_wp))error stop 'valve_gamma must be > 1'
  if(trim(gas_flux_bound_speed)/='WAVE'.and.trim(gas_flux_bound_speed)/='GAS') &
    error stop 'Unknown gas_flux_bound_speed: use WAVE (default) or GAS'
  if(trim(gas_flux_bound_speed)=='GAS'.and.gas_flux_positivity(1:7)/='LIMITED') &
    error stop 'gas_flux_bound_speed=GAS needs gas_flux_positivity=LIMITED or LIMITED_UP'
  if(trim(front_split_start)/='CELL'.and.trim(front_split_start)/='ROBUST') &
    error stop 'Unknown front_split_start: use CELL (default) or ROBUST'
  if(trim(outlet_backflow)/='REFUSE'.and.trim(outlet_backflow)/='RESERVOIR'.and.trim(outlet_backflow)/='GAS_RESERVOIR' &
      .and.trim(outlet_backflow)/='LIQUID_RESERVOIR') &
    error stop 'Unknown outlet_backflow: use REFUSE (default), RESERVOIR, GAS_RESERVOIR or LIQUID_RESERVOIR (round 27.2)'
  if((trim(outlet_backflow)=='GAS_RESERVOIR'.or.trim(outlet_backflow)=='LIQUID_RESERVOIR').and.closure_riser/=2) &
    error stop 'GAS_RESERVOIR / LIQUID_RESERVOIR need the drift relation of closure_riser=2'
  if(trim(outlet_backflow)=='GAS_RESERVOIR'.and.drift_relation_id==0.and.drift_gas_limit_id==0) &
    error stop 'GAS_RESERVOIR needs a gas limit of the drift relation (drift_gas_limit or drift_relation=SHI2005)'
  if(.not.(outlet_liquid_head_m>=0.0_wp).or.(outlet_liquid_head_m>0.0_wp.and.trim(outlet_backflow)/='LIQUID_RESERVOIR')) &
    error stop 'outlet_liquid_head_m >= 0 is used only with outlet_backflow=LIQUID_RESERVOIR'
  if(trim(outlet_backflow)=='RESERVOIR'.and..not.(outlet_reservoir_alpha>0.0_wp.and.outlet_reservoir_alpha<1.0_wp)) &
    error stop 'outlet_backflow=RESERVOIR needs the reservoir datum outlet_reservoir_alpha in (0,1)'
  if(trim(outlet_backflow)/='RESERVOIR'.and.outlet_reservoir_alpha>=0.0_wp) &
    error stop 'outlet_reservoir_alpha is only used with outlet_backflow=RESERVOIR'
  if(trim(eigen_gas_row)/='LAPACK'.and.trim(eigen_gas_row)/='STRUCTURED') &
    error stop 'Unknown eigen_gas_row: use LAPACK (default) or STRUCTURED'
  if(trim(riser_head_exit)/='NONE'.and.trim(riser_head_exit)/='REMAP') &
    error stop 'Unknown riser_head_exit: use NONE (default) or REMAP'
  if(trim(riser_head_exit)=='REMAP'.and.trim(riser_head_outlet)/='TRACE') &
    error stop 'riser_head_exit=REMAP needs riser_head_outlet=TRACE'
  if(len_trim(restart_file)>0.and.len_trim(initial_u_file)>0) &
    error stop 'restart_file and initial_u_file are mutually exclusive'
  if(trim(riser_front)/='OFF'.and.trim(riser_front)/='HEAD') &
    error stop 'Unknown riser_front: use OFF (default) or HEAD'
  if(trim(junction_h4_start)/='CELL'.and.trim(junction_h4_start)/='EXPAND') &
    error stop 'Unknown junction_h4_start: use CELL (default) or EXPAND'
  if(trim(riser_front)=='HEAD'.and.(trim(junction_front)/='SUBCELL'.or.closure_riser/=2.or.gas_flux_positivity(1:7)/='LIMITED')) &
    error stop 'riser_front=HEAD needs junction_front=SUBCELL, gas_flux_positivity=LIMITED and closure_riser=2'
  if(trim(newton_jacobian)=='ASSEMBLED'.and.(trim(dissipation_mode)=='FULLY_IMPLICIT'.or.jac_dissipation_fd)) &
    error stop 'newton_jacobian=ASSEMBLED requires dissipation_mode=LAGGED or PICARD and jac_dissipation_fd=.false.'
  if(trim(dissipation_mode)=='PICARD'.and.trim(newton_jacobian)/='ASSEMBLED') &
    error stop 'dissipation_mode=PICARD requires newton_jacobian=ASSEMBLED'
  beta_rad = beta_deg * (acos(-1.0_wp)/180.0_wp)

  ! ---------------------- Geometry & properties --------------------------
  AREA = acos(-1.0_wp) * (D*D) / 4.0_wp

  CA = solve_A(Z, X)
  Lr = CA * sinh(X / CA)

  ! The derivative of an ISOTHERMAL ideal-gas EOS is R*T, not gamma*R*T.
  call gas_eos_coefficient(gas_eos,Rg,Tgas,Cg_fixed,Cg,feed_status)
  if(feed_status/=0)error stop 'Invalid gas EOS: ISOTHERMAL uses dp/drho=R*T; BAROTROPIC uses Cg_fixed^2'
  Pb=Ps+rho_l0*G*Z
  rhog=Pb/Cg**2;rhol=rho_l0+(Pb-P_l0)/Cl**2
  call resolve_feed(liquid_flow_basis,gas_flow_basis,jl,jg,mul,mug,rho_l0,Ps,Cg,Rg,T_standard,P_standard,feed,feed_status)
  if(feed_status/=0)then
    write(error_unit,'(a,i0)')'Invalid/missing/conflicting inlet contract, status=',feed_status
    error stop 3
  endif
  ml_flux=feed%liquid_mass;mg_flux=feed%gas_mass
  write(output_unit,'(4a)')'[INLET] resolved liquid=',trim(feed%liquid_mode),' gas=',trim(feed%gas_mode)
  ! ----------------------- Adimensionalization ---------------------------
  call fd%adimensionalizar(Cg, Cl, P_l0, rho_l0, Ps, Pb, jl, jg, ml_flux, mg_flux, &
                           nCg, nCl, nP_l0, nrho_l0, nPs, nPb, njl, njg, nmul, nmug, &
                           omega_c, omega_P, omega_rho, omega_u)

  ! target nondimensional final time
  omega_t = Lr / max(omega_u, 1.0e-16_wp)
  ntime   = time_dim / omega_t
  select case(trim(initial_phase))
  case('AUTO');initial_phase_hint=PHASE_AUTO
  case('LIQUID');initial_phase_hint=PHASE_LIQUID_ONLY
  case('GAS');initial_phase_hint=PHASE_GAS_ONLY
  case default;error stop 'Unknown initial_phase'
  end select
  if(initial_phase_hint/=PHASE_AUTO.and.single_phase_mode/='REDUCED') &
    error stop 'Explicit pure inventory evolution requires single_phase_mode=REDUCED'

  ! ------------------------ Steady-state (IC) ----------------------------
  ! For a local volumetric contract the steady mass flux is unknown until
  ! the inlet FACE pressure is known. Iterate the actual steady ODE, with
  ! fixed EOS/geometry; each iterate conserves one mass flux per phase.
  do initialization_iteration=1,50
  call EstadoEstacionario_ndim_simp(nodes, nmul, nmug, nPs, Lp, Lr, CA, beta_rad, D, AREA, eps, G, &
                                    nCl, nCg, nrho_l0, nP_l0, mu_l, mu_g, sigma, omega_P, omega_u, omega_rho, tol, &
                                    vns, vnp, nrhogv, nrholv, alphav, nugv, nulv, thetav, njlv, njgv, &
                                    mesh_ratio=mesh_ratio, n_riser=n_riser, face_positions=physical_faces, &
                                    closure_id_riser=closure_riser, status=steady_status, closure_id_pipe=closure_pipe, phase_hint=initial_phase_hint, &
                                    face_pressures=initial_face_pressures, &
                                    t1_junction=trim(junction_transmission)=='T1')
  if (steady_status/=0) then
    write(error_unit,'(a,i0)') 'Steady initialization failed, status=',steady_status
    error stop 2
  end if

    initial_pin=initial_face_pressures(1)
    target_gl=nmul;target_gg=nmug
    if(feed%liquid_mode=='LOCAL_VOLUME')target_gl=(nrho_l0+(initial_pin-nP_l0)/nCl**2)*njl
    if(feed%gas_mode=='LOCAL_VOLUME')target_gg=initial_pin/nCg**2*njg
    inlet_contract_error=0
    if(target_gl/=nmul)inlet_contract_error=abs(target_gl-nmul)/max(abs(target_gl),abs(nmul))
    if(target_gg/=nmug)inlet_contract_error=max(inlet_contract_error,abs(target_gg-nmug)/max(abs(target_gg),abs(nmug)))
    if(inlet_contract_error<=1e-11_wp)exit
    nmul=target_gl;nmug=target_gg
  enddo
  if(initialization_iteration>50)error stop 'Local-volume steady inlet fixed point did not converge; no global root exclusion claimed'
  ml_flux=nmul*omega_rho*omega_u;mg_flux=nmug*omega_rho*omega_u

  call print_steady_state_summary(nodes, vns, vnp, alphav, nrholv, nrhogv, njlv, njgv, omega_u, omega_rho, omega_P, Lr, Lp)

  Nss = size(vns)
  N   = Nss + 2*nd

  allocate(U(N,3), vns_ext(N), thetav_ext(N))
  U = 0.0_wp
  vns_ext = 0.0_wp
  thetav_ext = 0.0_wp

  do i = 1, Nss
    call fd%compute_conservative_variables(alphav(i), nrholv(i), nulv(i), nrhogv(i), nugv(i), U(nd+i,:))
    vns_ext(nd+i)   = vns(i)
    thetav_ext(nd+i)= thetav(i)
  end do

  ! Fill ghost geometry (coordinates and inclination)
  call fill_ghost_geometry(vns_ext, thetav_ext, nd)

  ! Fill ghost cells (simple linear extrapolation) before perturbation
  call apply_ghost_cells(U, nd)

  ! ------------------------- Initial perturbation -------------------------
  ! The SAME localized momentum perturbation is used for every regime label.
  ! It changes neither phase inventory; no time-periodic forcing is imposed.
  do i=nd+1,N-nd
    U(i,3)=U(i,3)*(1.0_wp+perturbation_amplitude*exp(-((vns_ext(i)-Lp/Lr)/0.15_wp)**2))
  end do
  call apply_ghost_cells(U,nd)
  ! Opt-in (diagnostic campaigns): replace the physical-cell initial state by
  ! an externally projected conservative state (one nondimensional U1 U2 U3
  ! line per physical cell). Geometry, EOS, feed and steady boundary data are
  ! still built above; the legacy perturbation is NOT added to this state.
  if(len_trim(initial_u_file)>0)then
    open(newunit=ios,file=trim(initial_u_file),status='old',action='read',iostat=ios_open)
    if(ios_open/=0)error stop 'initial_u_file cannot be opened'
    do i=nd+1,N-nd
      read(ios,*,iostat=ios_open)U(i,:)
      if(ios_open/=0)error stop 'initial_u_file has fewer valid lines than physical cells'
    end do
    close(ios)
    if(any(.not.ieee_is_finite(U(nd+1:N-nd,:))))error stop 'initial_u_file contains non-finite values'
    if(any(U(nd+1:N-nd,1:2)<=0.0_wp))error stop 'initial_u_file contains a non-positive phase mass'
    call apply_ghost_cells(U,nd)
    write(output_unit,'(2a)')'[INIT] conservative initial state read from ',trim(initial_u_file)
    if(trim(u1_storage)=='DELTA')then
      ! Round 13: optional 4th column = low-order word of U1 (written by ckpt_to_u.py from a
      ! DELTA checkpoint). All lines or none; absent -> zero, as before.
      open(newunit=ios,file=trim(initial_u_file),status='old',action='read')
      allocate(u1_lo_file(N));u1_lo_file=0.0_wp
      do i=nd+1,N-nd
        read(ios,'(a)',iostat=ios_open)lo_line
        if(ios_open/=0)exit
        read(lo_line,*,iostat=ios_open)lo_vals
        if(ios_open/=0)exit
        u1_lo_file(i)=lo_vals(4)
      end do
      close(ios)
      if(i<=N-nd)then
        if(i>nd+1)error stop 'initial_u_file: the 4th column (U1 low word) must be on every line or on none'
        deallocate(u1_lo_file)
      else
        if(any(abs(u1_lo_file(nd+1:N-nd))>spacing(U(nd+1:N-nd,1)))) &
          error stop 'initial_u_file: |U1 low word| exceeds ulp(U1)'
        write(output_unit,'(a)')'[INIT] U1 low-order words read (u1_storage=DELTA restart)'
      endif
    endif
  end if

  ! ---------------------------- Config -----------------------------------
  cfg%regime         = trim(adjustl(regime))
  cfg%num_dummy_cells= nd
  cfg%nCells         = N
  cfg%N_pipe         = nodes
  cfg%closure_riser  = closure_riser
  cfg%closure_pipe   = closure_pipe
  cfg%pipe_regime_mode = trim(pipe_regime_mode)
  cfg%flux_scheme    = flux_scheme
  cfg%junction_model = junction_model
  cfg%junction_trace = junction_trace
  cfg%junction_flux = junction_flux
  cfg%junction_riser_limit = junction_riser_limit
  cfg%junction_transmission = junction_transmission
  cfg%junction_seal = junction_seal
  cfg%junction_seal_face_tol = junction_seal_face_tol
  cfg%junction_seal_curve_steps = junction_seal_curve_steps
  cfg%junction_seal_jacobian = junction_seal_jacobian
  cfg%junction_t1_curve_steps = junction_t1_curve_steps
  cfg%junction_seal_alpha0 = junction_seal_alpha0
  cfg%junction_t1_acoustic_curve = junction_t1_acoustic_curve
  cfg%junction_t1_curve_events = junction_t1_curve_events
  cfg%junction_t1_curve_step = junction_t1_curve_step
  cfg%junction_t1_frozen_recovery = junction_t1_frozen_recovery
  cfg%junction_t1_event_locate = junction_t1_event_locate
  cfg%junction_t1_curve_rtol = junction_t1_curve_rtol
  cfg%newton_jacobian = newton_jacobian
  cfg%junction_t1_acoustic_substeps = junction_t1_acoustic_substeps
  cfg%u1_storage = u1_storage
  cfg%junction_seal_ijac_u2 = junction_seal_ijac_u2
  cfg%junction_seal_flux_scale = junction_seal_flux_scale
  cfg%domain_monitor = domain_monitor
  cfg%roe_path_quadrature = roe_path_quadrature
  cfg%bdf2_admissibility = bdf2_admissibility
  cfg%time_scheme = time_scheme
  cfg%bdf2_dissipation = bdf2_dissipation
  cfg%closure_geometry_cache = closure_geometry_cache
  cfg%closure_selection = closure_selection
  cfg%junction_front = junction_front
  cfg%junction_trace_regime = junction_trace_regime
  cfg%burr_probe_basis = burr_probe_basis
  cfg%burr_probe_diagnostics = burr_probe_diagnostics
  cfg%front_init_cell = front_init_cell
  cfg%front_init_offset = front_init_offset
  cfg%front_momentum_jump = front_momentum_jump
  cfg%gas_flux_positivity = gas_flux_positivity
  cfg%newton_gas_update = newton_gas_update
  cfg%boundary_jacobian_u2 = boundary_jacobian_u2
  cfg%restart_write = restart_write
  cfg%riser_head_outlet = riser_head_outlet
  cfg%riser_head_dissolve = riser_head_dissolve
  cfg%riser_head_start = riser_head_start
  cfg%riser_head_exit = riser_head_exit
  cfg%eigen_gas_row = eigen_gas_row
  cfg%outlet_backflow = outlet_backflow
  cfg%front_split_start = front_split_start
  cfg%bdf2_remap_history = bdf2_remap_history
  cfg%gas_flux_jacobian = gas_flux_jacobian
  cfg%inlet_gas_table = inlet_gas_table
  cfg%separator_pressure_table = separator_pressure_table
  cfg%newton_linear_scaling = newton_linear_scaling
  cfg%separator_model = separator_model; cfg%gas_feed_model = gas_feed_model
  cfg%separator_volume_m3 = separator_volume_m3; cfg%separator_liquid_m3 = separator_liquid_m3
  cfg%separator_level_tau_s = separator_level_tau_s; cfg%separator_downstream_Pa = separator_downstream_Pa
  cfg%separator_temperature_K = separator_temperature_K; cfg%feed_pressure_Pa = feed_pressure_Pa
  cfg%feed_volume_m3 = feed_volume_m3; cfg%feed_temperature_K = feed_temperature_K
  cfg%feed_ref_inlet_Pa = feed_ref_inlet_Pa; cfg%valve_gamma = valve_gamma
  cfg%cran_s104_diameter_m = cran_s104_diameter_m; cfg%cran_s104_height_m = cran_s104_height_m
  cfg%cran_s104_head_m = cran_s104_head_m; cfg%cran_level_zero_m = cran_level_zero_m
  cfg%cran_level_span_m = cran_level_span_m; cfg%cran_level_sp = cran_level_sp; cfg%cran_lc_kp = cran_lc_kp
  cfg%cran_lc_ti_s = cran_lc_ti_s; cfg%cran_lc_td_s = cran_lc_td_s; cfg%cran_lc_tf_s = cran_lc_tf_s
  cfg%cran_lc_tt_s = cran_lc_tt_s; cfg%cran_lv_tau_s = cran_lv_tau_s; cfg%cran_lv_open_eq = cran_lv_open_eq
  cfg%cran_ret_dz_m = cran_ret_dz_m; cfg%cran_gasline_dp_Pa = cran_gasline_dp_Pa; cfg%cran_s101_gas_m3 = cran_s101_gas_m3
  cfg%cran_pc_kc_perbar = cran_pc_kc_perbar; cfg%cran_pc_ti_s = cran_pc_ti_s; cfg%cran_pc_tt_s = cran_pc_tt_s
  cfg%cran_pc_tau_s = cran_pc_tau_s; cfg%cran_pc_open_eq = cran_pc_open_eq
  cfg%eq_Rg = Rg; cfg%eq_Tgas = Tgas
  cfg%gas_flux_bound_speed = gas_flux_bound_speed
  cfg%outlet_reservoir_alpha = outlet_reservoir_alpha
  cfg%outlet_liquid_head_m = outlet_liquid_head_m
  if(trim(restart_closure_change)/='REFUSE'.and.trim(restart_closure_change)/='REPLAY') &
    error stop 'Unknown restart_closure_change: use REFUSE (default) or REPLAY'
  if(trim(restart_closure_change)=='REPLAY'.and.len_trim(restart_file)==0) &
    error stop 'restart_closure_change=REPLAY needs restart_file'
  cfg%restart_closure_change = restart_closure_change
  if(trim(newton_liquid_update)/='LINEAR'.and.trim(newton_liquid_update)/='EXPONENTIAL'.and. &
     trim(newton_liquid_update)/='ACTIVE_SET') &
    error stop 'Unknown newton_liquid_update: use LINEAR (default), EXPONENTIAL (round 27.2) or ACTIVE_SET (round 27.3)'
  cfg%newton_liquid_update = newton_liquid_update
  if(trim(liquid_flux_positivity)/='OFF'.and.trim(liquid_flux_positivity)/='LIMITED'.and. &
     trim(liquid_flux_positivity)/='BOUND') &
    error stop 'Unknown liquid_flux_positivity: use OFF (default), LIMITED (round 27.2) or BOUND (round 27.3)'
  cfg%liquid_flux_positivity = liquid_flux_positivity
  if(trim(junction_gas_reversal)/='OFF'.and.trim(junction_gas_reversal)/='MIRROR_SLUG'.and. &
     trim(junction_gas_reversal)/='MIRROR_H7R') &
    error stop 'Unknown junction_gas_reversal: use OFF (default), MIRROR_SLUG (round 27.3) or MIRROR_H7R (round 27.4)'
  if(trim(junction_gas_reversal)/='OFF'.and.(drift_factored_id==0.or.trim(junction_transmission)/='T1'.or. &
     trim(junction_seal)=='OFF'.or.trim(junction_front)/='SUBCELL')) &
    error stop 'junction_gas_reversal needs gas_limit_recovery=FACTORED, junction_transmission=T1, a junction seal and junction_front=SUBCELL'
  cfg%junction_gas_reversal = junction_gas_reversal
  if(trim(junction_h7r_scale)/='GAS'.and.trim(junction_h7r_scale)/='MIXTURE') &
    error stop 'Unknown junction_h7r_scale: use GAS (default) or MIXTURE (round 27.5)'
  if(trim(junction_h7r_scale)/='GAS'.and.trim(junction_gas_reversal)/='MIRROR_H7R') &
    error stop 'junction_h7r_scale needs junction_gas_reversal=MIRROR_H7R'
  cfg%junction_h7r_scale = junction_h7r_scale
  if(trim(stratified_stability)/='OFF'.and.trim(stratified_stability)/='BARNEA1991') &
    error stop 'Unknown stratified_stability: use OFF (default) or BARNEA1991 (round 27.6, diagnostic)'
  cfg%stratified_stability = stratified_stability
  if(trim(interfacial_velocity_transition)/='LINEAR'.and.trim(interfacial_velocity_transition)/='MONOTONE') &
    error stop 'Unknown interfacial_velocity_transition: use LINEAR (default) or MONOTONE (round 27.6, experimental)'
  cfg%interfacial_velocity_transition = interfacial_velocity_transition
  ui_transition_id = merge(1,0,trim(interfacial_velocity_transition)=='MONOTONE')
  structured_gas_row = trim(eigen_gas_row)=='STRUCTURED'
  cfg%gas_residual_scale = gas_residual_scale
  cfg%spatial_reconstruction = spatial_reconstruction
  cfg%muscl_limiter = muscl_limiter
  cfg%global_balance = global_balance
  cfg%restart_file = restart_file
  cfg%riser_front = riser_front
  cfg%junction_h4_start = junction_h4_start
  cfg%burr_criterion = burr_criterion
  cfg%closure_pipe_drift = closure_pipe_drift
  cfg%regime_max_updates = regime_max_updates
  if(allocated(u1_lo_file))cfg%u1_lo_init = u1_lo_file
  cfg%junction_seal_alpha0_threshold = junction_seal_alpha0_threshold
  cfg%momentum_ledger = momentum_ledger
  cfg%dissipation_mode = dissipation_mode
  cfg%newton_globalization = newton_globalization
  cfg%gas_eos        = gas_eos
  cfg%liquid_inlet_basis=feed%liquid_mode;cfg%gas_inlet_basis=feed%gas_mode
  cfg%output_interval_s = output_interval_s
  cfg%field_interval_s = field_interval_s
  cfg%perturbation_amplitude = perturbation_amplitude

  cfg%checkpoint_interval_s=checkpoint_interval_s
  cfg%boundary_method=boundary_method
  cfg%single_phase_mode=single_phase_mode;cfg%source_scheme=source_scheme;cfg%CA=CA
  cfg%outlet_reservoir_phase=outlet_reservoir_phase
  if(outlet_reservoir_phase<0.or.outlet_reservoir_phase>2)error stop 'Unknown outlet_reservoir_phase'
  cfg%Lp   = Lp
  cfg%Lr   = Lr
  cfg%beta = beta_rad

  cfg%D_H  = D
  cfg%AREA = AREA
  cfg%eps  = eps
  cfg%G    = G
  cfg%mu_l = mu_l
  cfg%mu_g = mu_g
  cfg%sigma= sigma

  cfg%CFL  = CFL
  cfg%tol  = tol
  cfg%tola = tola
  cfg%tol_res = tol_res
  cfg%tol_inc = tol_inc
  cfg%newton_max = newton_max
  cfg%quad_points = quad_points
  cfg%use_muscl   = use_muscl
  cfg%max_workers = max_workers

  cfg%jac_dissipation_fd = jac_dissipation_fd
  cfg%jac_dissipation_fd_eps = jac_dissipation_fd_eps
  cfg%debug_dfduj_check = debug_dfduj_check
  cfg%debug_dfduj_cell  = debug_dfduj_cell
  cfg%debug_dfduj_eps   = debug_dfduj_eps

  cfg%save_every = save_every
  cfg%nCg      = nCg
  cfg%nCl      = nCl
  cfg%nP_l0    = nP_l0
  cfg%nrho_l0  = nrho_l0
  cfg%nPs      = nPs
  cfg%nPb      = nPb
  cfg%mul      = nmul
  cfg%mug      = nmug
  cfg%njl      = njl
  cfg%njg      = njg
  cfg%omega_P  = omega_P
  cfg%omega_rho= omega_rho
  cfg%omega_u  = omega_u
  cfg%omega_t = omega_t
  cfg%T       = ntime

  ! --- output directory ---
  cfg%out_dir = trim(out_dir)
  ! Round 11 (P0.1): PRIMS_REFUSE_EXISTING_OUT=1 refuses an out_dir that already holds a run
  ! (closure_contract.txt), so a derived probe deck can never overwrite a campaign.
  call get_environment_variable('PRIMS_REFUSE_EXISTING_OUT',parse_only_out,status=parse_only_status)
  if(parse_only_status==0.and.trim(parse_only_out)=='1')then
    inquire(file=trim(out_dir)//'/closure_contract.txt',exist=out_dir_holds_run)
    if(out_dir_holds_run)then
      write(error_unit,'(2a)')'[ERROR] out_dir already holds a run (PRIMS_REFUSE_EXISTING_OUT=1): ',trim(out_dir)
      error stop 4
    endif
  endif
  call execute_command_line('mkdir -p -- ' // shell_quote(trim(cfg%out_dir)),exitstat=ios)
  if(ios/=0)error stop 'Unable to create output directory'

  ! --- implicit time-step bounds (non-dimensional) ---
  ! If the user provides dt_min/dt_max/dt_start/cfl_target in the namelist, use them.
  ! Otherwise, fall back to safe defaults based on total non-dimensional time cfg%T.
  if (dt_min_s > 0.0_wp) then
    cfg%dt_min = dt_min_s / omega_t
  else if (dt_min > 0.0_wp) then
    cfg%dt_min = dt_min
  else
    cfg%dt_min = 1.0e-9_wp
  end if

  if (dt_max > 0.0_wp) then
    cfg%dt_max = dt_max
  else
    cfg%dt_max = dt_max_s / omega_t
  end if

  if (dt_start > 0.0_wp) then
    cfg%dt_start = dt_start
  else
    cfg%dt_start = dt_start_s / omega_t
  end if

  if (cfl_target > 0.0_wp) then
    cfg%cfl_target = cfl_target
  else
    cfg%cfl_target = 5.0_wp
  end if
  if (allocated(cfg%U0))     deallocate(cfg%U0)
  if (allocated(cfg%vns))    deallocate(cfg%vns)
  if (allocated(cfg%thetav)) deallocate(cfg%thetav)

  allocate(cfg%U0(N,3), cfg%vns(N), cfg%thetav(N))
  cfg%U0     = U
  cfg%vns    = vns_ext
  cfg%thetav = thetav_ext
  allocate(cfg%cell_width(N), cfg%face_positions(0:Nss))
  cfg%face_positions=physical_faces
  do i=1,Nss
    cfg%cell_width(nd+i)=cfg%face_positions(i)-cfg%face_positions(i-1)
  end do
  cfg%cell_width(:nd)=cfg%cell_width(nd+1)
  cfg%cell_width(N-nd+1:)=cfg%cell_width(N-nd)
  if(trim(boundary_method)/='LEGACY'.and.trim(boundary_method)/='STEADY_TRACE')error stop 'Unknown boundary_method'
  if(trim(single_phase_mode)/='STRICT'.and.trim(single_phase_mode)/='REDUCED')error stop 'Unknown single_phase_mode'
  if(trim(source_scheme)/='POINT'.and.trim(source_scheme)/='HYDROSTATIC')error stop 'Unknown source_scheme'
  call configure_pipe_riser_elevation(cfg)
  if(source_scheme=='HYDROSTATIC')then
    if(global_single_phase(U,cfg)==0)error stop 'HYDROSTATIC currently requires a declared global single phase; no mixed-flow extension'
    if(cfg%mul==0.and.cfg%mug==0)then
      call initialize_single_phase_hydrostatic(cfg,global_single_phase(U,cfg),U)
      call apply_ghost_cells(U,nd);cfg%U0=U
    endif
  endif
  open(newunit=ios,file=trim(out_dir)//'/run_metadata.txt',status='replace')
  write(ios,nml=PARAMS)
  write(ios,'(a,8(es24.16,1x))') 'Lr,CA,Cg,Gl,Gg,omega_P,omega_rho,omega_u: ', &
       Lr,CA,Cg,ml_flux,mg_flux,omega_P,omega_rho,omega_u
  write(ios,'(a)') 'FV1 + backward Euler; mass fluxes kg/m2/s; pressure Pa; time s. Regime is a label only.'
  close(ios)
  open(newunit=ios,file=trim(out_dir)//'/inlet_contract.txt',status='replace')
  write(ios,'(a,a)')'liquid_resolved=',trim(feed%liquid_mode)
  write(ios,'(a,a)')'gas_resolved=',trim(feed%gas_mode)
  write(ios,'(a,es25.16)')'gas_dp_drho_m2_s2=',Cg**2
  write(ios,'(a,es25.16)')'rho_standard_ideal_kg_m3=',P_standard/(Rg*T_standard)
  write(ios,'(a,es25.16)')'rho_at_Pstandard_EOS_kg_m3=',P_standard/Cg**2
  write(ios,'(a,es25.16)')'initial_inlet_face_pressure_Pa=',initial_pin*omega_P
  write(ios,'(a,es25.16)')'initial_liquid_mass_flux_kg_m2_s=',ml_flux
  write(ios,'(a,es25.16)')'initial_gas_mass_flux_kg_m2_s=',mg_flux
  write(ios,'(a,es25.16)')'steady_inlet_contract_relative_error=',inlet_contract_error
  write(ios,'(a,a)')'initial_inventory=',trim(initial_phase)
  write(ios,'(a,i0)')'initialization_iterations=',initialization_iteration
  close(ios)

  ! ---------------------------- Simulate ---------------------------------
  ! round 24: lumped equipment at equilibrium with the deck (valve coefficients from the mean gas mass flow)
  cfg%eq_pin_steady = initial_pin*omega_P
  if(feed_ref_inlet_Pa>0.0_wp)cfg%eq_pin_steady = feed_ref_inlet_Pa
  call equipment_init(cfg,equip_status)
  if(equip_status/=0)then
    write(error_unit,'(a,i0)')'Lumped equipment initialization failed, status=',equip_status
    error stop 4
  endif
  call sim%init(cfg)
  ! Closure contract: requested (deck) vs effective (dispatched per cell).
  ! Written BEFORE the transient so failed runs carry it; any cell whose
  ! dispatched closure differs from the resolved section closure stops here.
  allocate(effective_ids(cfg%nCells))
  call sim%effective_closures(effective_ids)
  open(newunit=contract_unit,file=trim(out_dir)//'/closure_contract.txt',status='replace')
  write(contract_unit,'(a)')'contract_version=1'
  call contract_int('closure_pipe_requested',closure_pipe_requested)
  write(contract_unit,'(a,i0)')'closure_pipe_effective=',cfg%closure_pipe
  call contract_int('closure_riser_requested',closure_riser_requested)
  write(contract_unit,'(a,i0)')'closure_riser_effective=',cfg%closure_riser
  write(contract_unit,'(2a)')'closure_riser_name=',trim(closure_name(cfg%closure_riser))
  write(contract_unit,'(2a)')'closure_pipe_name=',trim(closure_name(cfg%closure_pipe))
  write(contract_unit,'(a,i0)')'pipe_cells=',cfg%N_pipe
  write(contract_unit,'(a,i0)')'pipe_cells_dispatched_effective=',count(effective_ids(nd+1:nd+cfg%N_pipe)==cfg%closure_pipe)
  write(contract_unit,'(a,i0)')'riser_cells=',cfg%nCells-2*nd-cfg%N_pipe
  write(contract_unit,'(a,i0)')'riser_cells_dispatched_effective=', &
    count(effective_ids(nd+cfg%N_pipe+1:cfg%nCells-nd)==cfg%closure_riser)
  write(contract_unit,'(a,i0)')'junction_riser_trace_closure=',cfg%closure_riser
  write(contract_unit,'(a,i0)')'outlet_boundary_closure=',cfg%closure_riser
  write(contract_unit,'(2a)')'pipe_regime_mode=',trim(pipe_regime_mode)
  write(contract_unit,'(2a)')'gas_eos=',trim(gas_eos)
  write(contract_unit,'(2a)')'junction_model=',trim(junction_model)
  write(contract_unit,'(2a)')'junction_flux=',trim(junction_flux)
  write(contract_unit,'(2a)')'junction_trace=',trim(junction_trace)
  write(contract_unit,'(2a)')'junction_riser_limit=',trim(junction_riser_limit)
  write(contract_unit,'(2a)')'junction_transmission=',trim(junction_transmission)
  ! Written only when the extension is active: T1/T2 contracts stay byte-identical.
  if(trim(junction_seal)/='OFF')then
    write(contract_unit,'(2a)')'junction_seal=',trim(junction_seal)
    write(contract_unit,'(a,es10.3)')'junction_seal_face_tol=',junction_seal_face_tol
    ! Round 20261122 options: written only when not at their defaults (seal5 contracts unchanged).
    if(junction_seal_curve_steps/=0)write(contract_unit,'(a,i0)')'junction_seal_curve_steps=',junction_seal_curve_steps
    if(trim(junction_seal_jacobian)/='FD')write(contract_unit,'(2a)')'junction_seal_jacobian=',trim(junction_seal_jacobian)
    ! Round 20261124 option: written only when active (earlier contracts unchanged).
    if(trim(junction_seal_alpha0)/='DIRECT')then
      write(contract_unit,'(2a)')'junction_seal_alpha0=',trim(junction_seal_alpha0)
      write(contract_unit,'(a,es10.3)')'junction_seal_alpha0_threshold=',junction_seal_alpha0_threshold
    endif
  endif
  if(junction_t1_curve_steps/=8)write(contract_unit,'(a,i0)')'junction_t1_curve_steps=',junction_t1_curve_steps
  if(momentum_ledger)write(contract_unit,'(a)')'momentum_ledger=T'
  ! Round 20261124 option: written only when active (earlier contracts unchanged).
  if(trim(chexal_derivative)/='FD')write(contract_unit,'(2a)')'chexal_derivative=',trim(chexal_derivative)
  if(trim(bendiksen_transition)/='STEP')write(contract_unit,'(2a)')'bendiksen_transition=',trim(bendiksen_transition)
  if(trim(bendiksen_form)/='BBN')write(contract_unit,'(2a)')'bendiksen_form=',trim(bendiksen_form)
  if(trim(bendiksen_form)=='B1984')write(contract_unit,'(a,5(1x,es12.5))')'bendiksen_b1984_c0h_c0v_v0h_v0v_c0down=', &
    bendiksen_c0h,bendiksen_c0v,bendiksen_v0h,bendiksen_v0v,bendiksen_c0_down
  if(trim(bendiksen_blend)/='LEGACY')then
    write(contract_unit,'(2a)')'bendiksen_blend=',trim(bendiksen_blend)
    write(contract_unit,'(2a)')'bendiksen_interval=',trim(bendiksen_interval)
    if(trim(bendiksen_interval)=='FIXED')write(contract_unit,'(a,2(1x,es12.5))')'bendiksen_fr_lo_hi=',bendiksen_fr_lo,bendiksen_fr_hi
  endif
  if(trim(bendiksen_downflow)/='ABS')write(contract_unit,'(2a)')'bendiksen_downflow=',trim(bendiksen_downflow)
  if(trim(liquid_flux_positivity)/='OFF')write(contract_unit,'(2a)')'liquid_flux_positivity=',trim(liquid_flux_positivity)
  if(trim(newton_liquid_update)/='LINEAR')write(contract_unit,'(2a)')'newton_liquid_update=',trim(newton_liquid_update)
  if(trim(restart_closure_change)/='REFUSE')write(contract_unit,'(2a)')'restart_closure_change=',trim(restart_closure_change)
  if(trim(gas_limit_recovery)/='DIRECT')write(contract_unit,'(2a)')'gas_limit_recovery=',trim(gas_limit_recovery)
  if(trim(junction_gas_reversal)/='OFF')write(contract_unit,'(2a)')'junction_gas_reversal=',trim(junction_gas_reversal)
  if(trim(junction_h7r_scale)/='GAS')write(contract_unit,'(2a)')'junction_h7r_scale=',trim(junction_h7r_scale)
  if(trim(stratified_stability)/='OFF')write(contract_unit,'(2a)')'stratified_stability=',trim(stratified_stability)
  if(trim(interfacial_velocity_transition)/='LINEAR')write(contract_unit,'(2a)')'interfacial_velocity_transition=', &
    trim(interfacial_velocity_transition)
  if(evanescent_liquid_ablation/=0)write(contract_unit,'(a,i0)')'evanescent_liquid_ablation=',evanescent_liquid_ablation
  if(trim(drift_gas_limit)/='NONE')write(contract_unit,'(3a,es12.5)')'drift_gas_limit=',trim(drift_gas_limit), &
    ' drift_gas_limit_b=',drift_gas_limit_b
  if(trim(drift_relation)/='BENDIKSEN')write(contract_unit,'(3a,9(1x,es12.5))')'drift_relation=',trim(drift_relation), &
    ' A_B_Fv_a1_a2_m0_n1_n2_Ku=',shi2005_a,shi2005_b,shi2005_fv,shi2005_a1,shi2005_a2,shi2005_m0,shi2005_n1,shi2005_n2, &
    shi2005_ku
  if(trim(junction_t1_acoustic_curve)/='LINEAR')write(contract_unit,'(2a)')'junction_t1_acoustic_curve=',trim(junction_t1_acoustic_curve)
  if(trim(junction_t1_curve_events)/='LEGACY')write(contract_unit,'(2a)')'junction_t1_curve_events=',trim(junction_t1_curve_events)
  if(trim(junction_t1_curve_step)/='FIXED')write(contract_unit,'(2a)')'junction_t1_curve_step=',trim(junction_t1_curve_step)
  if(trim(junction_t1_curve_step)=='ADAPTIVE')write(contract_unit,'(a,es10.3)')'junction_t1_curve_rtol=',junction_t1_curve_rtol
  if(trim(junction_t1_frozen_recovery)/='OFF')write(contract_unit,'(2a)')'junction_t1_frozen_recovery=', &
    trim(junction_t1_frozen_recovery)
  if(trim(junction_t1_event_locate)/='PLAIN')write(contract_unit,'(2a)')'junction_t1_event_locate=', &
    trim(junction_t1_event_locate)
  if(trim(newton_jacobian)/='UPGRADE_FD')write(contract_unit,'(2a)')'newton_jacobian=',trim(newton_jacobian)
  if(junction_t1_acoustic_substeps/=1)write(contract_unit,'(a,i0)')'junction_t1_acoustic_substeps=',junction_t1_acoustic_substeps
  if(trim(u1_storage)/='DOUBLE')write(contract_unit,'(2a)')'u1_storage=',trim(u1_storage)
  if(trim(junction_seal_ijac_u2)/='RELATIVE')write(contract_unit,'(2a)')'junction_seal_ijac_u2=',trim(junction_seal_ijac_u2)
  if(trim(junction_seal_flux_scale)/='FLUX')write(contract_unit,'(2a)')'junction_seal_flux_scale=',trim(junction_seal_flux_scale)
  if(trim(domain_monitor)/='OFF')write(contract_unit,'(2a)')'domain_monitor=',trim(domain_monitor)
  if(trim(recovery_root_test)/='RESIDUAL')write(contract_unit,'(2a)')'recovery_root_test=',trim(recovery_root_test)
  if(trim(roe_path_quadrature)/='GAUSS')write(contract_unit,'(2a)')'roe_path_quadrature=',trim(roe_path_quadrature)
  if(trim(closure_geometry_cache)/='OFF')write(contract_unit,'(2a)')'closure_geometry_cache=',trim(closure_geometry_cache)
  if(trim(junction_front)/='AT_FACE')write(contract_unit,'(2a)')'junction_front=',trim(junction_front)
  if(trim(junction_trace_regime)/='OFF')write(contract_unit,'(2a)')'junction_trace_regime=',trim(junction_trace_regime)
  if(trim(burr_probe_basis)/='STATE')write(contract_unit,'(2a)')'burr_probe_basis=',trim(burr_probe_basis)
  if(burr_probe_diagnostics)write(contract_unit,'(a)')'burr_probe_diagnostics=T'
  if(trim(front_momentum_jump)/='NONE')write(contract_unit,'(2a)')'front_momentum_jump=',trim(front_momentum_jump)
  if(trim(gas_flux_positivity)/='OFF')write(contract_unit,'(2a)')'gas_flux_positivity=',trim(gas_flux_positivity)
  if(trim(newton_gas_update)/='LINEAR')write(contract_unit,'(2a)')'newton_gas_update=',trim(newton_gas_update)
  if(trim(boundary_jacobian_u2)/='CENTERED')write(contract_unit,'(2a)')'boundary_jacobian_u2=',trim(boundary_jacobian_u2)
  if(trim(restart_write)/='OFF')write(contract_unit,'(2a)')'restart_write=',trim(restart_write)
  if(trim(bdf2_admissibility)/='EXTRAPOLATION')write(contract_unit,'(2a)')'bdf2_admissibility=',trim(bdf2_admissibility)
  if(trim(riser_head_outlet)/='CELL')write(contract_unit,'(2a)')'riser_head_outlet=',trim(riser_head_outlet)
  if(global_balance)write(contract_unit,'(a)')'global_balance=T'
  if(trim(riser_head_dissolve)/='OFF')write(contract_unit,'(2a)')'riser_head_dissolve=',trim(riser_head_dissolve)
  if(trim(riser_head_start)/='LIST')write(contract_unit,'(2a)')'riser_head_start=',trim(riser_head_start)
  if(trim(riser_head_exit)/='NONE')write(contract_unit,'(2a)')'riser_head_exit=',trim(riser_head_exit)
  if(trim(eigen_gas_row)/='LAPACK')write(contract_unit,'(2a)')'eigen_gas_row=',trim(eigen_gas_row)
  if(trim(front_split_start)/='CELL')write(contract_unit,'(2a)')'front_split_start=',trim(front_split_start)
  if(trim(bdf2_remap_history)/='NONE')write(contract_unit,'(2a)')'bdf2_remap_history=',trim(bdf2_remap_history)
  if(trim(gas_flux_jacobian)/='PSI')write(contract_unit,'(2a)')'gas_flux_jacobian=',trim(gas_flux_jacobian)
  if(len_trim(inlet_gas_table)>0)write(contract_unit,'(2a)')'inlet_gas_table=',trim(inlet_gas_table)
  if(len_trim(separator_pressure_table)>0)write(contract_unit,'(2a)')'separator_pressure_table=',trim(separator_pressure_table)
  if(trim(newton_linear_scaling)/='NONE')write(contract_unit,'(2a)')'newton_linear_scaling=',trim(newton_linear_scaling)
  if(trim(gas_flux_bound_speed)/='WAVE')write(contract_unit,'(2a)')'gas_flux_bound_speed=',trim(gas_flux_bound_speed)
  if(trim(separator_model)/='CONSTANT')then
    write(contract_unit,'(2a)')'separator_model=',trim(separator_model)
    write(contract_unit,'(a,5(1x,es24.16))')'separator_V_Vl_tau_pdown_T=',separator_volume_m3,separator_liquid_m3, &
      separator_level_tau_s,separator_downstream_Pa,eq_Ts
    write(contract_unit,'(a,es24.16)')'separator_gas_valve_CdA_m2=',eq_Cs
    if(trim(separator_model)=='CRANFIELD')then
      write(contract_unit,'(a,6(1x,es24.16))')'cranfield_s104_D_H_head_zero_span_sp=',cran_s104_diameter_m, &
        cran_s104_height_m,cran_s104_head_m,cran_level_zero_m,cran_level_span_m,cran_level_sp
      write(contract_unit,'(a,7(1x,es24.16))')'cranfield_lc_kp_ti_td_tf_tt_tau_open=',cran_lc_kp,cran_lc_ti_s,cran_lc_td_s, &
        cran_lc_tf_s,cran_lc_tt_s,cran_lv_tau_s,cran_lv_open_eq
      write(contract_unit,'(a,3(1x,es24.16))')'cranfield_retdz_gaslinedp_s101gas=',cran_ret_dz_m,cran_gasline_dp_Pa, &
        cran_s101_gas_m3
      write(contract_unit,'(a,5(1x,es24.16))')'cranfield_pc_kc_ti_tt_tau_open=',cran_pc_kc_perbar,cran_pc_ti_s, &
        cran_pc_tt_s,cran_pc_tau_s,cran_pc_open_eq
      write(contract_unit,'(a,6(1x,es24.16))')'cranfield_Kv_Cg_Cvent_psp_Vs_zero=',cran_coef
    endif
  endif
  if(trim(gas_feed_model)/='CONSTANT')then
    write(contract_unit,'(2a)')'gas_feed_model=',trim(gas_feed_model)
    write(contract_unit,'(a,4(1x,es24.16))')'feed_p_V_T_pinref=',feed_pressure_Pa,feed_volume_m3,eq_Tf,cfg%eq_pin_steady
    write(contract_unit,'(a,es24.16)')'feed_valve_CdA_m2=',eq_Cf
  endif
  if(trim(separator_model)/='CONSTANT'.or.trim(gas_feed_model)/='CONSTANT') &
    write(contract_unit,'(a,es24.16)')'valve_gamma=',valve_gamma
  if(trim(outlet_backflow)=='RESERVOIR')write(contract_unit,'(2a,a,es25.16)')'outlet_backflow=',trim(outlet_backflow), &
    ' outlet_reservoir_alpha=',outlet_reservoir_alpha
  if(trim(outlet_backflow)=='GAS_RESERVOIR'.or.trim(outlet_backflow)=='LIQUID_RESERVOIR') &
    write(contract_unit,'(2a,a,es25.16)')'outlet_backflow=',trim(outlet_backflow),' outlet_liquid_head_m=',outlet_liquid_head_m
  if(trim(gas_residual_scale)/='FLOOR')write(contract_unit,'(2a)')'gas_residual_scale=',trim(gas_residual_scale)
  if(trim(spatial_reconstruction)/='NONE')write(contract_unit,'(4a)')'spatial_reconstruction=',trim(spatial_reconstruction), &
    ' muscl_limiter=',trim(muscl_limiter)
  if(len_trim(restart_file)>0)write(contract_unit,'(2a)')'restart_file=',trim(restart_file)
  if(trim(riser_front)/='OFF')write(contract_unit,'(2a)')'riser_front=',trim(riser_front)
  if(trim(junction_h4_start)/='CELL')write(contract_unit,'(2a)')'junction_h4_start=',trim(junction_h4_start)
  if(trim(closure_selection)/='FIXED')write(contract_unit,'(4a,2(a,i0))')'closure_selection=',trim(closure_selection), &
    ' burr_criterion=',trim(burr_criterion),' closure_pipe_drift=',closure_pipe_drift,' regime_max_updates=',regime_max_updates
  if(junction_seal_unqualified_riser)write(contract_unit,'(a)')'junction_seal_unqualified_riser=T (NOT_VERIFIED: seal junction outside its qualified closures)'
  if(trim(time_scheme)/='BE')write(contract_unit,'(4a)')'time_scheme=',trim(time_scheme),' bdf2_dissipation=',trim(bdf2_dissipation)
  write(contract_unit,'(2a)')'newton_globalization=',trim(newton_globalization)
  write(contract_unit,'(2a)')'dissipation_mode=',trim(dissipation_mode)
  write(contract_unit,'(2a)')'flux_scheme=',trim(flux_scheme)
  write(contract_unit,'(a,es12.4)')'tol_res=',tol_res
  write(contract_unit,'(2a)')'input_file=',trim(infile)
  close(contract_unit)
  if(any(effective_ids(nd+1:nd+cfg%N_pipe)/=cfg%closure_pipe).or. &
     any(effective_ids(nd+cfg%N_pipe+1:cfg%nCells-nd)/=cfg%closure_riser)) &
    error stop 'Closure contract violated: dispatched cell closure differs from the resolved section closure'
  ! Diagnostic (round 20261123, P0.3): linearization of the SEMI-DISCRETE operator
  ! dU/dt = L(U) around the initial state (normally a discrete steady state read
  ! with initial_u_file), then stop without time integration. Activated only by the
  ! environment variable PRIMS_LINEARIZATION_OUT; the namelist, run_metadata and
  ! every default path are unchanged.
  block
    character(len=512)::lin_out,lin_kind,ss_out
    integer::lin_status,kind_status,ss_status
    ! Round 20261124 (P0.4): PRIMS_STEADY_NEWTON_OUT=<file> solves L(U) = 0 directly
    ! (Newton, dt = infinity) from the initial state and writes the physical-cell U
    ! as an initial_u_file. Backward Euler cannot reach an unstable steady state when
    ! dt < 2 Re(lambda)/|lambda|^2 (the amplification 1/|1 - lambda dt| exceeds 1).
    ! Round 20261124 (P0.2): PRIMS_FACE_SCAN_OUT=<csv> evaluates every face of the
    ! initial state exactly as prepare_dissipation does (status, flux, H4/H7 info);
    ! with PRIMS_FACE_SEGMENT_U=<initial_u_file B> it also evaluates the JUNCTION face
    ! along U_A + theta (U_B - U_A), theta in [0,1] (PRIMS_FACE_SEGMENT_POINTS, default 2001).
    ! Round 20261124 (P0.2): PRIMS_NEWTON_PROBE_OUT=<csv> with PRIMS_NEWTON_PROBE_OLD=<u_old>
    ! and PRIMS_NEWTON_PROBE_DT=<dt_nd>: full Newton steps of ONE backward-Euler step from the
    ! initial state (the rejected iterate), with the assembled Jacobian; per iteration the
    ! scaled norm, the junction face (status, flux, H4/H7, g0) and the face along x + lambda dx.
    ! Round 20261124 (P0.2): PRIMS_GSCAN_IN=<file of 'UL1 UL2 UL3 UR1 UR2 UR3' lines> and
    ! PRIMS_GSCAN_OUT=<csv>: junction face of each pair with the g(z) sampling switched on.
    ! Round 20261124 (P0.3): PRIMS_POINT_STATE_IN=<'U1 U2 U3 cell' lines>, PRIMS_POINT_STATE_OUT=<csv>:
    ! primitives v and flux F of point_state with the closure dispatched to that cell.
    call get_environment_variable('PRIMS_POINT_STATE_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      block
        character(len=512)::pin
        real(wp)::uu(3),pv(6),pf(3),ps(3),pa(3,3),pd(3,3)
        integer::cell,iin,iout,ios_p,pst,cid
        call get_environment_variable('PRIMS_POINT_STATE_IN',pin)
        open(newunit=iin,file=trim(pin),status='old');open(newunit=iout,file=trim(ss_out),status='replace')
        write(iout,'(a)')'cell,status,alpha,rho_l,rho_g,p,u_l,u_g,F1,F2,F3'
        do
          read(iin,*,iostat=ios_p)uu,cell
          if(ios_p/=0)exit
          cid=cfg%closure_riser;if(cell<=nd+cfg%N_pipe)cid=cfg%closure_pipe
          call sim%point_state(uu,cfg%thetav(cell),pv,pf,ps,pa,pd,pst,.false.,cid)
          write(iout,'(i0,",",i0,9(",",es24.16))')cell,pst,pv,pf
        enddo
        close(iin);close(iout)
      end block
      stop 'point states written; no time integration'
    endif
    call get_environment_variable('PRIMS_GSCAN_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call gscan(trim(ss_out))
      stop 'g(z) scan written; no time integration'
    endif
    call get_environment_variable('PRIMS_NEWTON_PROBE_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call newton_probe(trim(ss_out))
      stop 'Newton probe written; no time integration'
    endif
    ! Round 11 (P0.4): PRIMS_JACOBIAN_CHECK_OUT=<csv> with PRIMS_NEWTON_PROBE_OLD/DT: column-wise
    ! check of the assembled block Jacobian (the matrix the Newton loop uses, current
    ! jac_dissipation_fd setting) against central differences of the TRUE residual (assemble),
    ! at steps h and h/4, with the out-of-band entries and a round-off noise estimate.
    call get_environment_variable('PRIMS_JACOBIAN_CHECK_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call jacobian_check(trim(ss_out))
      stop 'Jacobian check written; no time integration'
    endif
    ! Round 12 (P0.2): PRIMS_FULL_RESIDUAL_OUT=<csv> logs, per accepted step, the norm of the
    ! fully implicit residual of the accepted state next to the converged lagged one.
    call get_environment_variable('PRIMS_FULL_RESIDUAL_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      open(newunit=full_residual_log_unit,file=trim(ss_out),status='replace',action='write')
      write(full_residual_log_unit,'(a)')'step,time_s,dt_s,norm_lagged,norm_full,status_full'
      full_residual_log_on=.true.
    endif
    ! Round 14 (P0.5): PRIMS_SEAL_LAX_OUT=<csv> logs, per accepted step, the Lax margin of the H7 front.
    call get_environment_variable('PRIMS_SEAL_LAX_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      open(newunit=seal_lax_log_unit,file=trim(ss_out),status='replace',action='write')
      write(seal_lax_log_unit,'(a)')'step,time_s,configuration,front_speed_m_s,lax_margin_m_s,alpha_UL1,ug_UL1_m_s'
      seal_lax_log_on=.true.
    endif
    ! Round 13 (P0.3): PRIMS_PICARD_TRACE_OUT=<csv> logs every dissipation update of
    ! dissipation_mode='PICARD' (write-only).
    call get_environment_variable('PRIMS_PICARD_TRACE_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      open(newunit=picard_trace_unit,file=trim(ss_out),status='replace',action='write')
      write(picard_trace_unit,'(a)')'step,time_s,dt_s,iteration,norm_lagged_before,norm_full_after,cell,equation,'// &
        'face,rel_dD,faces_changed,UL1,UL2,UL3,UR1,UR2,UR3,Db11,Db21,Db31,Db12,Db22,Db32,Db13,Db23,Db33,'// &
        'Da11,Da21,Da31,Da12,Da22,Da32,Da13,Da23,Da33,'// &
        'L_Reg_2000,L_Reg_2300,L_Rel_2000,L_Rel_2200,L_Rel_2300,R_Reg_2000,R_Reg_2300,R_Rel_2000,R_Rel_2200,R_Rel_2300'
      picard_trace_on=.true.
    endif
    ! Round 13 (P0.3): PRIMS_PICARD_OPERATOR_OUT=<csv> (with PRIMS_NEWTON_PROBE_OLD/DT): blocks of
    ! the lagged Jacobian J_lag and of G = (dR/dD)(dD/dU) at the initial state, for the
    ! iteration matrix B = -J_lag^{-1} G of the Picard update. Nothing is integrated.
    call get_environment_variable('PRIMS_PICARD_OPERATOR_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call picard_operator_dump(trim(ss_out))
      stop 'Picard operator written; no time integration'
    endif
    ! Round 12 (P0.1): PRIMS_JACOBIAN_FWD_OUT=<csv> (with PRIMS_NEWTON_PROBE_OLD/DT): gas-mass
    ! columns with U2 below PRIMS_JACOBIAN_FWD_U2MAX (default 1e-9) by FORWARD differences
    ! with absolute steps h >> U2 (admissible: gas mass only increases), and J v actions.
    call get_environment_variable('PRIMS_JACOBIAN_FWD_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call jacobian_forward_check(trim(ss_out))
      stop 'Jacobian forward check written; no time integration'
    endif
    ! Round 11 (P0.3): PRIMS_ROE_AUDIT_OUT=<csv>: per regular face of the initial state, the Roe
    ! path matrix A, |A| from roe_absA_from_A, the speed and the end states/fluxes (secant test).
    call get_environment_variable('PRIMS_ROE_AUDIT_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call roe_audit(trim(ss_out))
      stop 'Roe audit written; no time integration'
    endif
    ! Round 11 (P1.1): PRIMS_PIECEWISE_EVENTS_OUT=<csv> logs every regime crossing located by
    ! the PIECEWISE acoustic curve (write-only; numerics unchanged).
    call get_environment_variable('PRIMS_PIECEWISE_EVENTS_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      open(newunit=piecewise_log_unit,file=trim(ss_out),status='replace',action='write')
      write(piecewise_log_unit,'(a)')'step,indicator,s_e,e_u0,e_u1,p0,p1,theta'
      piecewise_log_on=.true.
      call get_environment_variable('PRIMS_PIECEWISE_EVENTS_ALL',ss_out,status=ss_status)
      piecewise_log_all=ss_status==0.and.trim(ss_out)=='1'
    endif
    call get_environment_variable('PRIMS_FACE_SCAN_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call face_scan(trim(ss_out))
      stop 'face scan written; no time integration'
    endif
    call get_environment_variable('PRIMS_STEADY_NEWTON_OUT',ss_out,status=ss_status)
    if(ss_status==0.and.len_trim(ss_out)>0)then
      call steady_newton(trim(ss_out))
      stop 'steady Newton finished; no time integration'
    endif
    call get_environment_variable('PRIMS_LINEARIZATION_OUT',lin_out,status=lin_status)
    if(lin_status==0.and.len_trim(lin_out)>0)then
      ! PRIMS_LINEARIZATION_KIND=ANALYTIC (round 20261124): J from the solver's own
      ! assembled block Jacobian (lagged dissipation) instead of central differences.
      call get_environment_variable('PRIMS_LINEARIZATION_KIND',lin_kind,status=kind_status)
      if(kind_status==0.and.trim(lin_kind)=='ANALYTIC')then
        call write_analytic_linearization(trim(lin_out))
      else
        call write_semidiscrete_linearization(trim(lin_out))
      endif
      stop 'linearization written; no time integration'
    endif
  end block
  call sim%simulate(U, vns_ext, thetav_ext, cfg%T, max_iter=max_iter, &
                   it_target=it_target, use_it_target=use_it_target, it_p=it_p, &
                   dt_fac_min=dt_fac_min, dt_fac_max=dt_fac_max, &
                   dt_growth=dt_growth, dt_shrink=dt_shrink, &
                   newton_fast=newton_fast, newton_slow=newton_slow, status=sim_status)
  if (sim_status/=0) then
    write(error_unit,'(a,i0)') 'Transient did not reach requested final time; status=',sim_status
    error stop 3
  end if

  ! ----------------------------- Output ----------------------------------
  outname = trim(cfg%out_dir)//'/results_'//trim(adjustl(regime))//'.dat'
  open(unit=20, file=trim(outname), status='replace', action='write')
  write(20,'(a)') '# s_nd  s_m   alpha   P_Pa   ul_mps   ug_mps'

  do i = nd+1, N-nd
    ! This legacy output used implicit Bendiksen in every riser. Recover with
    ! the simulated section closure, including a horizontal fixed-drift pipe.
    ! Only this post-processing file changes; monitor/fields use the operator.
    output_closure=cfg%closure_riser
    if(i<=nd+cfg%N_pipe)output_closure=cfg%closure_pipe
    call compute_primitive_variables( &
      U(i,1), U(i,2), U(i,3), thetav_ext(i), &
      nCg, nCl, nrho_l0, nP_l0, &
      D, AREA, eps, G, mu_l, mu_g, sigma, njl, &
      omega_u, omega_rho, tol, tola, max_iter, &
      alpha_i, nrhol_i, nrhog_i, P_nd, ul_nd, ug_nd, phase,status=output_status,closure_id=output_closure)
    if(output_status/=0)then
      write(error_unit,'(a,i0,a,i0)') 'Final output recovery failed at cell ',i,', status=',output_status
      error stop 4
    endif

    rho_l_dim = nrhol_i * omega_rho
    rho_g_dim = nrhog_i * omega_rho
    ul_dim    = ul_nd * omega_u
    ug_dim    = ug_nd * omega_u

    ! barotropic pressure (same as Python steady_at)
    P_dim = P_l0 + (Cl*Cl) * (rho_l_dim - rho_l0)

    s_dim = vns_ext(i) * Lr

    write(20,'(6(1x,es16.8))') vns_ext(i), s_dim, alpha_i, P_dim, ul_dim, ug_dim
  end do

  close(20)
  write(*,'(a,1x,a)') 'Done. Wrote', trim(outname)

contains

  subroutine write_semidiscrete_linearization(path)
    !! With Uold = U and dt = 1 (nondimensional), assemble returns R = -L(U), where
    !! L is the semi-discrete operator of dU/dt = L(U) (cell averages, M = I).
    !! Columns of dL/dU by central differences of the solver's own assemble, step
    !! h = 1e-5 * max(|U_k|, floor_k) with the solver's scale floors (1e-3, 1e-7, 1).
    !! Two linearizations are written:
    !!   LAG : dissipation coefficients frozen at the base state (what one LAGGED
    !!         Newton iteration differentiates);
    !!   FULL: dissipation re-prepared at every perturbed state (the derivative of
    !!         the semi-discrete operator actually integrated as dt -> 0).
    !! Unformatted stream file: int32 n, nd, N_pipe; real64 omega_t, omega_u, Lr;
    !! theta(n), width(n), U(n,3), L(U)(n,3), JLAG(3n,3n), JFULL(3n,3n) (column major,
    !! unknown index 3*(cell-1)+component). Any failed evaluation stops with its code.
    character(len=*),intent(in)::path
    real(wp),allocatable::r0(:,:),rp(:,:),rm(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:),jlag(:,:),jfull(:,:),up(:,:),um(:,:)
    integer::lo,hi,np,j,k,col,code,iu,pass
    real(wp)::norm,fin(3),fout(3),h,floor_k
    ! NOTE: Fortran is case-insensitive; a local 'n' would shadow the host's N.
    lo=nd+1;hi=N-nd;np=hi-lo+1
    allocate(r0(3,np),rp(3,np),rm(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np),jlag(3*np,3*np),jfull(3*np,3*np),up(N,3),um(N,3))
    call sim%prepare_dissipation(U,code)
    if(code/=0)then
      write(error_unit,'(a,i0)')'linearization: prepare_dissipation(base) status=',code;error stop 5
    endif
    call sim%assemble(U,U,1.0_wp,r0,ja,jb,jc,norm,fin,fout,code,.false.)
    if(code/=0)then
      write(error_unit,'(a,i0)')'linearization: assemble(base) status=',code;error stop 5
    endif
    do pass=1,2
      do j=lo,hi
        do k=1,3
          col=3*(j-lo)+k
          floor_k=1.0_wp;if(k==1)floor_k=1e-3_wp;if(k==2)floor_k=1e-7_wp
          h=1e-5_wp*max(abs(U(j,k)),floor_k)
          up=U;um=U;up(j,k)=up(j,k)+h;um(j,k)=um(j,k)-h
          if(pass==2)call sim%prepare_dissipation(up,code)
          if(code==0)call sim%assemble(up,up,1.0_wp,rp,ja,jb,jc,norm,fin,fout,code,.false.)
          if(code/=0)then
            write(error_unit,'(a,4(i0,1x))')'linearization: plus evaluation failed (pass cell comp status) ',pass,j,k,code
            error stop 5
          endif
          if(pass==2)call sim%prepare_dissipation(um,code)
          if(code==0)call sim%assemble(um,um,1.0_wp,rm,ja,jb,jc,norm,fin,fout,code,.false.)
          if(code/=0)then
            write(error_unit,'(a,4(i0,1x))')'linearization: minus evaluation failed (pass cell comp status) ',pass,j,k,code
            error stop 5
          endif
          ! R = -L  =>  dL/dU = -(R+ - R-)/(2h)
          if(pass==1)jlag(:,col)=-reshape(rp-rm,[3*np])/(2*h)
          if(pass==2)jfull(:,col)=-reshape(rp-rm,[3*np])/(2*h)
        enddo
      enddo
      if(pass==1)write(output_unit,'(a)')'[LINEARIZATION] LAG done'
    enddo
    call sim%prepare_dissipation(U,code)
    open(newunit=iu,file=path,access='stream',form='unformatted',status='replace',action='write')
    write(iu)int(np,4),int(nd,4),int(cfg%N_pipe,4),omega_t,omega_u,Lr
    write(iu)cfg%thetav(lo:hi),cfg%cell_width(lo:hi),U(lo:hi,1),U(lo:hi,2),U(lo:hi,3)
    write(iu)-r0(1,:),-r0(2,:),-r0(3,:)
    write(iu)jlag,jfull
    close(iu)
    write(output_unit,'(2a)')'[LINEARIZATION] written ',path
  end subroutine write_semidiscrete_linearization

  subroutine dense_from_blocks(np,ja,jb,jc,jl)
    !! J_L = I - dR/dU for R assembled with Uold = U and dt = 1 (R = -L).
    integer,intent(in)::np
    real(wp),intent(in)::ja(3,3,np),jb(3,3,np),jc(3,3,np)
    real(wp),intent(out)::jl(3*np,3*np)
    integer::i,k,q
    jl=0
    do i=1,np
      k=3*(i-1)
      jl(k+1:k+3,k+1:k+3)=-jb(:,:,i)
      if(i>1)jl(k+1:k+3,k-2:k)=-ja(:,:,i)
      if(i<np)jl(k+1:k+3,k+4:k+6)=-jc(:,:,i)
      do q=1,3
        jl(k+q,k+q)=jl(k+q,k+q)+1.0_wp
      enddo
    enddo
  end subroutine dense_from_blocks

  subroutine write_analytic_linearization(path)
    !! Round 20261124 (P0.1): J_L = dL/dU from the solver's assembled block Jacobian
    !! (lagged dissipation, analytic flux and source Jacobians, implicit junction face,
    !! one-sided boundary differences), i.e. the analytic counterpart of JLAG. Also per
    !! physical cell: primitives v = (alpha, rho_l, rho_g, p, u_l, u_g), flux Jacobian
    !! A = dF/dU and source Jacobian dS = dS/dU from point_state with the dispatched
    !! section closure (hyperbolicity and frozen-coefficient high-frequency bounds).
    !! Stream file: int32 n, nd, N_pipe, kind=2; real64 omega_t, omega_u, Lr; theta(n),
    !! width(n), U(n,3), L(U)(n,3); J_L(3n,3n); v(6,n); A(3,3,n); dS(3,3,n); int32 status(n).
    character(len=*),intent(in)::path
    real(wp),allocatable::r0(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:),jl(:,:),pv(:,:),pa(:,:,:),pds(:,:,:)
    integer,allocatable::pst(:)
    real(wp)::norm,fin(3),fout(3),f(3),s(3)
    integer::lo,hi,np,i,code,iu,cid
    lo=nd+1;hi=N-nd;np=hi-lo+1
    allocate(r0(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np),jl(3*np,3*np),pv(6,np),pa(3,3,np),pds(3,3,np),pst(np))
    call sim%prepare_dissipation(U,code)
    if(code/=0)then
      write(error_unit,'(a,i0)')'analytic linearization: prepare_dissipation status=',code;error stop 5
    endif
    call sim%assemble(U,U,1.0_wp,r0,ja,jb,jc,norm,fin,fout,code,.true.)
    if(code/=0)then
      write(error_unit,'(a,i0)')'analytic linearization: assemble status=',code;error stop 5
    endif
    call dense_from_blocks(np,ja,jb,jc,jl)
    do i=lo,hi
      cid=cfg%closure_riser;if(i<=nd+cfg%N_pipe)cid=cfg%closure_pipe
      call sim%point_state(U(i,:),cfg%thetav(i),pv(:,i-lo+1),f,s,pa(:,:,i-lo+1),pds(:,:,i-lo+1),pst(i-lo+1), &
        .true.,cid)
    enddo
    open(newunit=iu,file=path,access='stream',form='unformatted',status='replace',action='write')
    write(iu)int(np,4),int(nd,4),int(cfg%N_pipe,4),int(2,4),omega_t,omega_u,Lr
    write(iu)cfg%thetav(lo:hi),cfg%cell_width(lo:hi),U(lo:hi,1),U(lo:hi,2),U(lo:hi,3)
    write(iu)-r0(1,:),-r0(2,:),-r0(3,:)
    write(iu)jl,pv,pa,pds,int(pst,4)
    close(iu)
    write(output_unit,'(2a)')'[LINEARIZATION] analytic written ',path
  end subroutine write_analytic_linearization

  subroutine steady_newton(path)
    !! Newton on the steady discrete residual L(U) = 0 (dt = infinity), Jacobian from
    !! the assembled blocks (lagged dissipation re-prepared at every iterate, so the
    !! converged state solves the same L as the transient). Backtracking on the
    !! solver-scaled max norm. Stops at max|L|/scale <= 1e-13, or when 20 halvings do
    !! not decrease the norm (round-off floor, reported). Writes U (physical cells,
    !! %.17e) and path//'.log' (iterations, boundary mass fluxes).
    character(len=*),intent(in)::path
    real(wp),allocatable::r(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:),jm(:,:),rhs(:),ut(:,:),sc(:,:)
    integer,allocatable::ipiv(:)
    integer::lo,hi,np,i,it,code,info,iu,il,ls,m
    real(wp)::norm,fin(3),fout(3),nrm,nrm_new,lam
    external::dgesv
    lo=nd+1;hi=N-nd;np=hi-lo+1;m=3*np
    allocate(r(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np),jm(m,m),rhs(m),ipiv(m),ut(N,3),sc(3,np))
    open(newunit=il,file=path//'.log',status='replace',action='write')
    write(il,'(a)')'iteration,max_scaled_L,lambda,liquid_in,liquid_out,gas_in,gas_out'
    nrm=huge(1.0_wp);lam=0.0_wp
    do it=0,60
      call sim%prepare_dissipation(U,code)
      if(code==0)call sim%assemble(U,U,1.0_wp,r,ja,jb,jc,norm,fin,fout,code,.true.)
      if(code/=0)then
        write(il,'(a,i0)')'assemble failed at the current iterate, status=',code;exit
      endif
      do i=1,np
        sc(:,i)=[max(U(lo+i-1,1),1e-3_wp),max(U(lo+i-1,2),1e-7_wp),max(abs(U(lo+i-1,3)),1.0_wp)]
      enddo
      nrm=maxval(abs(r)/sc)
      write(il,'(i0,6(",",es23.15))')it,nrm,lam,fin(1),fout(1),fin(2),fout(2)
      write(output_unit,'(a,i3,a,es12.4)')'[STEADY] iteration ',it,' max|L|/scale ',nrm
      if(nrm<=1e-13_wp)exit
      call dense_from_blocks(np,ja,jb,jc,jm)
      rhs=reshape(r,[m])          ! Newton for L = 0 with R = -L: J_L dU = R
      call dgesv(m,1,jm,m,ipiv,rhs,m,info)
      if(info/=0)then
        write(il,'(a,i0)')'dgesv info=',info;exit
      endif
      lam=1.0_wp
      do ls=0,20
        ut=U
        ut(lo:hi,:)=U(lo:hi,:)+lam*transpose(reshape(rhs,[3,np]))
        call apply_ghost_cells(ut,nd)
        call sim%prepare_dissipation(ut,code)
        if(code==0)call sim%assemble(ut,ut,1.0_wp,r,ja,jb,jc,norm,fin,fout,code,.false.)
        if(code==0)then
          nrm_new=maxval(abs(r)/sc)
          if(nrm_new<nrm)exit
        endif
        lam=lam/2
      enddo
      if(ls>20)then
        write(il,'(a)')'no decrease in 20 halvings: round-off floor reached at the current iterate'
        exit
      endif
      U=ut
    enddo
    close(il)
    open(newunit=iu,file=path,status='replace',action='write')
    do i=lo,hi
      write(iu,'(3es25.17)')U(i,:)
    enddo
    close(iu)
    write(output_unit,'(2a)')'[STEADY] written ',path
  end subroutine steady_newton

  subroutine gscan(path)
    use module_simulate_pipe_riser, only: junction_seal_gscan_on,junction_seal_gscan,junction_seal_inner_last, &
      junction_seal_gscan_z,junction_seal_gscan_qstart
    character(len=*),intent(in)::path
    character(len=512)::inp,zs
    real(wp)::ul(3),ur(3),fm(3),fp(3),info(3),v(6),f(3),s(3),a(3,3),ds(3,3),innr(8)
    integer::ij,iu,ii,ist,code,k,line,pst
    ij=nd+cfg%N_pipe
    call get_environment_variable('PRIMS_GSCAN_IN',inp,status=ist)
    if(ist/=0)error stop 'PRIMS_GSCAN_IN required'
    call get_environment_variable('PRIMS_GSCAN_Z0',zs,status=ist)
    if(ist==0.and.len_trim(zs)>0)read(zs,*)junction_seal_gscan_z(1)
    call get_environment_variable('PRIMS_GSCAN_Z1',zs,status=ist)
    if(ist==0.and.len_trim(zs)>0)read(zs,*)junction_seal_gscan_z(2)
    call get_environment_variable('PRIMS_GSCAN_QSTART',zs,status=ist)
    if(ist==0.and.len_trim(zs)>0)read(zs,*)junction_seal_gscan_qstart
    open(newunit=ii,file=trim(inp),status='old',action='read')
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'pair,status,config,s_front,g0,F1,F2,F3,alpha_R_cell,z_c,z,g,inner_status,fail_stage,fail_code,fail_U2,'// &
      'root_inner_it,root_inner_res,root_smin,root_smax,root_path,root_z,root_q1,root_q2'
    line=0
    do
      read(ii,*,iostat=ist)ul,ur
      if(ist/=0)exit
      line=line+1
      call sim%point_state(ur,cfg%thetav(ij+1),v,f,s,a,ds,pst,.false.,cfg%closure_riser)
      ! the face once WITHOUT sampling: its last inner solve is the one at the returned root
      call sim%face_pair(ul,ur,cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,code,left_cell=ij,junction_seal_info=info)
      innr=junction_seal_inner_last
      junction_seal_gscan_on=.true.
      call sim%face_pair(ul,ur,cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,code,left_cell=ij,junction_seal_info=info)
      junction_seal_gscan_on=.false.
      do k=0,200
        write(iu,'(i0,",",i0,8(",",es24.16),",",es12.5,",",es24.16,",",i0,",",i0,",",i0,",",es12.5,8(",",es24.16))') &
          line,code,info,fp,v(1), &
          sqrt(max(v(1),1e-30_wp)),junction_seal_gscan_z(1)+real(k,wp)/200.0_wp*(junction_seal_gscan_z(2)-junction_seal_gscan_z(1)), &
          junction_seal_gscan(1,k),nint(junction_seal_gscan(2,k)), &
          nint(junction_seal_gscan(3,k)),nint(junction_seal_gscan(4,k)),junction_seal_gscan(5,k),innr
      enddo
    enddo
    close(ii);close(iu)
    write(output_unit,'(a,i0,2a)')'[GSCAN] pairs ',line,' written ',path
  end subroutine gscan

  subroutine newton_probe(path)
    character(len=*),intent(in)::path
    character(len=512)::old_file,dts
    real(wp),allocatable::uo(:,:),x(:,:),xt(:,:),r(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:),jm(:,:),dx(:),sc(:,:)
    integer,allocatable::ipiv(:)
    real(wp)::dtn,norm,fin(3),fout(3),fm(3),fp(3),info(3),lam,nrmx
    integer::lo,hi,np,m,i,k,it,code,iu,ist,info_l,ij,l
    external::dgesv
    lo=nd+1;hi=N-nd;np=hi-lo+1;m=3*np;ij=nd+cfg%N_pipe
    allocate(uo(N,3),x(N,3),xt(N,3),r(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np),jm(m,m),dx(m),sc(3,np),ipiv(m))
    call get_environment_variable('PRIMS_NEWTON_PROBE_OLD',old_file,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_OLD required'
    call get_environment_variable('PRIMS_NEWTON_PROBE_DT',dts,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_DT required'
    read(dts,*)dtn
    uo=U
    open(newunit=k,file=trim(old_file),status='old',action='read')
    do i=lo,hi
      read(k,*)uo(i,:)
    enddo
    close(k)
    call apply_ghost_cells(uo,nd)
    x=U
    call sim%prepare_dissipation(uo,code)
    if(code/=0)error stop 'Newton probe: prepare_dissipation(old) failed'
    do i=1,np
      sc(:,i)=[max(uo(lo+i-1,1),1e-3_wp),max(uo(lo+i-1,2),1e-7_wp),max(abs(uo(lo+i-1,3)),1.0_wp)]
    enddo
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'kind,iteration,lambda,status,scaled_norm,max_dx_scaled,F1,F2,F3,config,s_front,g0,UL1,UL2,UL3,UR1,UR2,UR3'
    do it=0,8
      call sim%assemble(x,uo,dtn,r,ja,jb,jc,norm,fin,fout,code,.true.)
      call sim%face_pair(x(ij,:),x(ij+1,:),cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,ist,left_cell=ij,junction_seal_info=info)
      nrmx=huge(1.0_wp);if(code==0)nrmx=maxval(abs(r)/sc)
      write(iu,'(a,i0,a,es10.3,a,i0,15(",",es24.16))')'ITER,',it,',',0.0_wp,',',code,nrmx,0.0_wp,fp,info,x(ij,:),x(ij+1,:)
      if(code/=0)exit
      jm=0
      do i=1,np
        l=3*(i-1)
        jm(l+1:l+3,l+1:l+3)=jb(:,:,i)
        if(i>1)jm(l+1:l+3,l-2:l)=ja(:,:,i)
        if(i<np)jm(l+1:l+3,l+4:l+6)=jc(:,:,i)
      enddo
      dx=-reshape(r,[m])
      call dgesv(m,1,jm,m,ipiv,dx,m,info_l)
      if(info_l/=0)exit
      do k=0,60
        lam=1.0_wp;if(k>0)lam=2.0_wp**(-real(60-k,wp)*0.5_wp)
        if(k==60)lam=1.0_wp
        xt=x;xt(lo:hi,:)=x(lo:hi,:)+lam*transpose(reshape(dx,[3,np]))
        call sim%face_pair(xt(ij,:),xt(ij+1,:),cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,ist,left_cell=ij,junction_seal_info=info)
        write(iu,'(a,i0,a,es10.3,a,i0,15(",",es24.16))')'LINE,',it,',',lam,',',ist,0.0_wp, &
          maxval(abs(transpose(reshape(dx,[3,np])))/transpose(sc))*lam,fp,info,xt(ij,:),xt(ij+1,:)
      enddo
      x(lo:hi,:)=x(lo:hi,:)+transpose(reshape(dx,[3,np]))
      call apply_ghost_cells(x,nd)
    enddo
    close(iu)
    write(output_unit,'(2a)')'[NEWTON_PROBE] written ',path
  end subroutine newton_probe

  subroutine roe_audit(path)
    use module_simulate_pipe_riser, only: roe_last_a0, roe_last_dmat, roe_last_sp, roe_last_ends
    character(len=*),intent(in)::path
    real(wp)::fm(3),fp(3),dmat(3,3)
    integer::lo,hi,i,code,iu,ij
    lo=nd+1;hi=N-nd;ij=nd+cfg%N_pipe
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'face,status,junction,theta_l,theta_r,sp,A11,A21,A31,A12,A22,A32,A13,A23,A33,'// &
      'D11,D21,D31,D12,D22,D32,D13,D23,D33,UL1,UL2,UL3,UR1,UR2,UR3,FL1,FL2,FL3,FR1,FR2,FR3'
    do i=lo,hi-1
      roe_last_sp=-1
      call sim%face_pair(U(i,:),U(i+1,:),cfg%thetav(i),cfg%thetav(i+1),fm,fp,code,used_dissipation=dmat,left_cell=i)
      write(iu,'(i0,",",i0,",",i0,33(",",es24.16))')i,code,merge(1,0,i==ij.or.roe_last_sp<0),cfg%thetav(i), &
        cfg%thetav(i+1),roe_last_sp,roe_last_a0,roe_last_dmat,roe_last_ends
    enddo
    close(iu)
    write(output_unit,'(2a)')'[ROE_AUDIT] written ',path
  end subroutine roe_audit

  subroutine jacobian_forward_check(path)
    !! Round 12 P0.1. (1) Columns dR/dU2 of cells with a tiny gas mass: the central difference
    !! needs h <= U2 (admissibility) and is then below round-off. A FORWARD difference with
    !! h >> U2 is admissible (the perturbed state has MORE gas) and resolvable; its truncation
    !! is bounded by the Hoelder continuity of dF/dU2 at alpha -> 0+ (exponent 0.45), so the
    !! error must decrease with h until the round-off level eps*|U|/h. (2) Actions J v on
    !! admissible directions v (v2 >= 0), forward differences with Richardson in eps.
    character(len=*),intent(in)::path
    character(len=512)::old_file,dts,sel
    real(wp),allocatable::uo(:,:),x(:,:),xp(:,:),r0(:,:),rp(:,:),rq(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:)
    real(wp),allocatable::az(:,:,:),bz(:,:,:),cz(:,:,:),an(:,:),fd(:,:),v(:,:),jv(:,:)
    real(wp)::dtn,norm,fin(3),fout(3),h,err,san,sfd,outside,fm(3),fp(3),info0(3),info(3),u2max,rmax,ee,sd
    integer::lo,hi,np,i,j,k,m,code,iu,ist,ij,ilo,ihi,q,rows(2)
    integer(8)::lcg
    lo=nd+1;hi=N-nd;np=hi-lo+1;ij=nd+cfg%N_pipe
    allocate(uo(N,3),x(N,3),xp(N,3),r0(3,np),rp(3,np),rq(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np))
    allocate(az(3,3,np),bz(3,3,np),cz(3,3,np),an(3,np),fd(3,np),v(N,3),jv(3,np))
    call get_environment_variable('PRIMS_NEWTON_PROBE_OLD',old_file,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_OLD required'
    call get_environment_variable('PRIMS_NEWTON_PROBE_DT',dts,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_DT required'
    read(dts,*)dtn
    u2max=1e-9_wp
    call get_environment_variable('PRIMS_JACOBIAN_FWD_U2MAX',sel,status=ist)
    if(ist==0.and.len_trim(sel)>0)read(sel,*)u2max
    uo=U
    open(newunit=k,file=trim(old_file),status='old',action='read')
    do i=lo,hi
      read(k,*)uo(i,:)
    enddo
    close(k)
    call apply_ghost_cells(uo,nd)
    x=U
    call sim%prepare_dissipation(uo,code)
    if(code/=0)error stop 'forward check: prepare_dissipation(old) failed'
    call sim%assemble(x,uo,dtn,r0,ja,jb,jc,norm,fin,fout,code,.true.)
    if(code/=0)error stop 'forward check: assembly failed'
    call sim%face_pair(x(ij,:),x(ij+1,:),cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,ist,left_cell=ij,junction_seal_info=info0)
    rmax=max(maxval(abs(r0)),maxval(abs(x(lo:hi,:))))
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'kind,cell,U2,h,status,err,norm_an,norm_fd,outside_band,noise_rel,config_base,config_pert'
    do j=1,np
      i=lo+j-1
      if(x(i,2)>=u2max)cycle
      an=0;an(:,j)=jb(:,2,j);an(2,j)=an(2,j)-1.0_wp
      if(j>1)an(:,j-1)=jc(:,2,j-1)
      if(j<np)an(:,j+1)=ja(:,2,j+1)
      ilo=max(1,j-1);ihi=min(np,j+1);san=maxval(abs(an(:,ilo:ihi)))
      do m=8,18
        h=10.0_wp**(-m)
        xp=x;xp(i,2)=x(i,2)+h;call apply_ghost_cells(xp,nd)
        call sim%assemble(xp,uo,dtn,rp,az,bz,cz,norm,fin,fout,code,.false.)
        err=-1.0_wp;sfd=-1.0_wp;outside=-1.0_wp;info=-1.0_wp
        if(code==0)then
          fd=(rp-r0)/h;fd(2,j)=fd(2,j)-1.0_wp
          sfd=maxval(abs(fd(:,ilo:ihi)));err=maxval(abs(fd(:,ilo:ihi)-an(:,ilo:ihi)))/max(san,tiny(1.0_wp))
          outside=0
          do q=1,np
            if(q<ilo.or.q>ihi)outside=max(outside,maxval(abs(fd(:,q))))
          enddo
          call sim%face_pair(xp(ij,:),xp(ij+1,:),cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,ist,left_cell=ij,junction_seal_info=info)
        endif
        write(iu,'(a,i0,",",es24.16,",",es10.2,",",i0,5(",",es12.4),2(",",f4.1))')'FWD,',j,x(i,2),h,code,err,san,sfd, &
          outside,epsilon(1.0_wp)*rmax/h/max(san,tiny(1.0_wp)),info0(1),info(1)
      enddo
    enddo
    ! J v on admissible directions: v1 = r U1, v2 = |r| max(U2, 1e-6), v3 = r max(|U3|, 1)
    lcg=20261123_8
    do m=1,3
      v=0
      do i=lo,hi
        do k=1,3
          lcg=mod(lcg*6364136223846793005_8+1442695040888963407_8,9223372036854775807_8)
          sd=real(abs(mod(lcg,2000001_8)),wp)/1.0e6_wp-1.0_wp
          select case(k)
          case(1);v(i,1)=sd*x(i,1)
          case(2);v(i,2)=abs(sd)*max(x(i,2),1e-6_wp)
          case(3);v(i,3)=sd*max(abs(x(i,3)),1.0_wp)
          end select
        enddo
      enddo
      do j=1,np
        jv(:,j)=matmul(jb(:,:,j),v(lo+j-1,:))
        if(j>1)jv(:,j)=jv(:,j)+matmul(ja(:,:,j),v(lo+j-2,:))
        if(j<np)jv(:,j)=jv(:,j)+matmul(jc(:,:,j),v(lo+j,:))
        jv(:,j)=jv(:,j)-v(lo+j-1,:)
      enddo
      do k=6,9
        ee=10.0_wp**(-k)
        xp=x;xp(lo:hi,:)=x(lo:hi,:)+ee*v(lo:hi,:);call apply_ghost_cells(xp,nd)
        call sim%assemble(xp,uo,dtn,rp,az,bz,cz,norm,fin,fout,code,.false.)
        xp=x;xp(lo:hi,:)=x(lo:hi,:)+0.5_wp*ee*v(lo:hi,:);call apply_ghost_cells(xp,nd)
        call sim%assemble(xp,uo,dtn,rq,az,bz,cz,norm,fin,fout,ist,.false.)
        err=-1.0_wp;sfd=-1.0_wp
        if(code==0.and.ist==0)then
          ! Richardson of the forward difference (cancels the O(eps) term), identity removed
          fd=2.0_wp*(rq-r0)/(0.5_wp*ee)-(rp-r0)/ee
          do j=1,np
            fd(:,j)=fd(:,j)-v(lo+j-1,:)
          enddo
          sfd=maxval(abs(fd));err=maxval(abs(fd-jv))/maxval(abs(jv))
          rows=maxloc(abs(fd-jv))
        endif
        write(iu,'(a,i0,",",es24.16,",",es10.2,",",i0,5(",",es12.4),2(",",f4.1))')'JV,',m,0.0_wp,ee,code+ist,err, &
          maxval(abs(jv)),sfd,real(rows(2),wp),epsilon(1.0_wp)*rmax/ee/maxval(abs(jv)),info0(1),info0(1)
      enddo
    enddo
    close(iu)
    write(output_unit,'(2a)')'[JACOBIAN_FWD] written ',path
  end subroutine jacobian_forward_check

  subroutine picard_operator_dump(path)
    !! Round 13 (P0.3). At x = U (initial state) with old state and dt of the probe:
    !!   J_lag = dR(x; D)/dx with D = D(x) frozen (assembled block-tridiagonal matrix),
    !!   G(:,c) = [R(x; D(x + h e_c)) - R(x; D(x))]/h  (forward difference, h relative 1e-6:
    !!            only the dissipation sees the perturbed state),
    !! so that the Picard update U^{m+1} = Phi(U^m), R(U^{m+1}; D(U^m)) = 0, has the iteration
    !! matrix B = -J_lag^{-1} G. Lines: 'J,l,block(A|B|C),9 values (column major)' and
    !! 'G,j,k,h,status,row offsets -1..+1 x 3 values'. R is the dt-scaled residual of assemble.
    character(len=*),intent(in)::path
    character(len=512)::old_file,dts
    real(wp),allocatable::uo(:,:),x(:,:),xp(:,:),r0(:,:),rp(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:),az(:,:,:),bz(:,:,:),cz(:,:,:)
    real(wp)::dtn,norm,fin(3),fout(3),h,g(3,-1:1),outside,relh
    integer::lo,hi,np,i,k,q,code,iu,ist,j,l
    lo=nd+1;hi=N-nd;np=hi-lo+1
    allocate(uo(N,3),x(N,3),xp(N,3),r0(3,np),rp(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np),az(3,3,np),bz(3,3,np),cz(3,3,np))
    call get_environment_variable('PRIMS_NEWTON_PROBE_OLD',old_file,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_OLD required'
    call get_environment_variable('PRIMS_NEWTON_PROBE_DT',dts,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_DT required'
    read(dts,*)dtn
    ! optional relative difference step (default 1e-6): PRIMS_PICARD_OPERATOR_REL
    relh=1e-6_wp
    call get_environment_variable('PRIMS_PICARD_OPERATOR_REL',dts,status=ist)
    if(ist==0.and.len_trim(dts)>0)read(dts,*)relh
    uo=U
    open(newunit=k,file=trim(old_file),status='old',action='read')
    do i=lo,hi
      read(k,*)uo(i,:)
    enddo
    close(k)
    call apply_ghost_cells(uo,nd)
    x=U
    call sim%prepare_dissipation(x,code)
    if(code/=0)error stop 'Picard operator: prepare_dissipation(x) failed'
    call sim%assemble(x,uo,dtn,r0,ja,jb,jc,norm,fin,fout,code,.true.)
    if(code/=0)error stop 'Picard operator: assembly failed'
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a,i0,a,es24.16,a,es24.16)')'# np=',np,' dt_nd=',dtn,' omega_t=',cfg%omega_t
    do l=1,np
      write(iu,'(a,i0,a,9(",",es24.16))')'J,',l,',A',ja(:,:,l)
      write(iu,'(a,i0,a,9(",",es24.16))')'J,',l,',B',jb(:,:,l)
      write(iu,'(a,i0,a,9(",",es24.16))')'J,',l,',C',jc(:,:,l)
    enddo
    do j=1,np
      i=lo+j-1
      do k=1,3
        h=relh*max(abs(x(i,k)),merge(1e-3_wp,1.0_wp,k==1))
        if(k==2)h=relh*abs(x(i,k))
        xp=x;xp(i,k)=x(i,k)+h;call apply_ghost_cells(xp,nd)
        call sim%prepare_dissipation(xp,code)
        g=0;outside=-1;ist=code
        if(code==0)then
          call sim%assemble(x,uo,dtn,rp,az,bz,cz,norm,fin,fout,code,.false.)
          ist=code
          if(code==0)then
            outside=0
            do q=1,np
              if(abs(q-j)<=1)then
                g(:,q-j)=(rp(:,q)-r0(:,q))/h
              else
                outside=max(outside,maxval(abs(rp(:,q)-r0(:,q)))/h)
              endif
            enddo
          endif
        endif
        write(iu,'(a,i0,",",i0,",",es12.4,",",i0,10(",",es24.16))')'G,',j,k,h,ist,g,outside
      enddo
    enddo
    close(iu)
    write(output_unit,'(2a)')'[PICARD_OPERATOR] written ',path
  end subroutine picard_operator_dump
  subroutine jacobian_check(path)
    !! Column k of the assembled block-tridiagonal Jacobian versus
    !! [R(x + h e_k) - R(x - h e_k)]/(2h) of the true residual, h and h/4.
    !! Steps never leave the admissible set (h <= U/4 for the phase masses); a column
    !! whose difference is below the round-off level (eps*max|R|/h) is reported as such,
    !! not as agreement.
    character(len=*),intent(in)::path
    character(len=512)::old_file,dts,sel
    real(wp),allocatable::uo(:,:),x(:,:),xp(:,:),r(:,:),r0(:,:),rp(:,:),rm(:,:),ja(:,:,:),jb(:,:,:),jc(:,:,:)
    real(wp),allocatable::az(:,:,:),bz(:,:,:),cz(:,:,:),an(:,:),fd(:,:,:)
    real(wp)::dtn,norm,fin(3),fout(3),h,hs(2),err(2),scale_an,scale_fd,outside,noise,rmax,rel2
    integer::lo,hi,np,i,k,q,code,iu,ist,j,c1,c2,ilo,ihi,s
    lo=nd+1;hi=N-nd;np=hi-lo+1
    allocate(uo(N,3),x(N,3),xp(N,3),r(3,np),r0(3,np),rp(3,np),rm(3,np),ja(3,3,np),jb(3,3,np),jc(3,3,np))
    allocate(az(3,3,np),bz(3,3,np),cz(3,3,np),an(3,np),fd(3,np,2))
    call get_environment_variable('PRIMS_NEWTON_PROBE_OLD',old_file,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_OLD required'
    call get_environment_variable('PRIMS_NEWTON_PROBE_DT',dts,status=ist)
    if(ist/=0)error stop 'PRIMS_NEWTON_PROBE_DT required'
    read(dts,*)dtn
    ! optional cell window 'first last' (physical-cell indices 1..np); default all
    c1=1;c2=np
    call get_environment_variable('PRIMS_JACOBIAN_CHECK_CELLS',sel,status=ist)
    if(ist==0.and.len_trim(sel)>0)read(sel,*)c1,c2
    ! relative step of the gas-mass column (default 1e-6); larger values resolve tiny U2
    rel2=1e-6_wp
    call get_environment_variable('PRIMS_JACOBIAN_CHECK_REL2',sel,status=ist)
    if(ist==0.and.len_trim(sel)>0)read(sel,*)rel2
    uo=U
    open(newunit=k,file=trim(old_file),status='old',action='read')
    do i=lo,hi
      read(k,*)uo(i,:)
    enddo
    close(k)
    call apply_ghost_cells(uo,nd)
    x=U
    call sim%prepare_dissipation(uo,code)
    if(code/=0)error stop 'Jacobian check: prepare_dissipation(old) failed'
    call sim%assemble(x,uo,dtn,r0,ja,jb,jc,norm,fin,fout,code,.true.)
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'cell,comp,U,h,status,err_h,err_h4,norm_an,norm_fd,outside_band,noise,assembly_status'
    if(code/=0)then
      write(iu,'(a,i0)')'# assembly with Jacobian failed, status ',code
      close(iu);return
    endif
    ! residual rows contain U - U_old: their round-off scales with |U|, not with |R|
    rmax=max(maxval(abs(r0)),maxval(abs(x(lo:hi,:))))
    do j=c1,c2
      i=lo+j-1
      do k=1,3
        h=1e-7_wp*max(abs(x(i,k)),merge(1e-3_wp,1.0_wp,k==1))
        if(k==2)h=rel2*abs(x(i,k))
        if(k<=2)h=min(h,0.25_wp*x(i,k))
        hs=[h,0.25_wp*h];ist=0
        do s=1,2
          xp=x;xp(i,k)=x(i,k)+hs(s);call apply_ghost_cells(xp,nd)
          call sim%assemble(xp,uo,dtn,rp,az,bz,cz,norm,fin,fout,code,.false.)
          if(code/=0)then
            ist=code;exit
          endif
          xp=x;xp(i,k)=x(i,k)-hs(s);call apply_ghost_cells(xp,nd)
          call sim%assemble(xp,uo,dtn,rm,az,bz,cz,norm,fin,fout,code,.false.)
          if(code/=0)then
            ist=code;exit
          endif
          fd(:,:,s)=(rp-rm)/(2*hs(s))
        enddo
        ! analytic column: rows j-1 (C block of row j-1), j (B), j+1 (A block of row j+1)
        ! the identity of dR/dU (U - U_old) is removed from both, so the comparison is on the
        ! flux and source part dt*d(...)/dU, which is what the Jacobian approximates
        an=0
        an(:,j)=jb(:,k,j)
        if(j>1)an(:,j-1)=jc(:,k,j-1)
        if(j<np)an(:,j+1)=ja(:,k,j+1)
        an(k,j)=an(k,j)-1.0_wp
        if(ist==0)then
          fd(k,j,1)=fd(k,j,1)-1.0_wp;fd(k,j,2)=fd(k,j,2)-1.0_wp
        endif
        ilo=max(1,j-1);ihi=min(np,j+1)
        err=-1.0_wp;outside=-1.0_wp;scale_fd=-1.0_wp   ! -1: not computed (inadmissible sample)
        scale_an=maxval(abs(an(:,ilo:ihi)))
        if(ist==0)then
          do s=1,2
            err(s)=maxval(abs(fd(:,ilo:ihi,s)-an(:,ilo:ihi)))/max(scale_an,maxval(abs(fd(:,ilo:ihi,s))),tiny(1.0_wp))
          enddo
          scale_fd=maxval(abs(fd(:,ilo:ihi,1)))
          outside=0
          do q=1,np
            if(q<ilo.or.q>ihi)outside=max(outside,maxval(abs(fd(:,q,1))))
          enddo
        endif
        noise=epsilon(1.0_wp)*rmax/h
        write(iu,'(i0,",",i0,",",es24.16,",",es12.4,",",i0,6(",",es12.4),",",i0)')j,k,x(i,k),h,ist,err,scale_an, &
          scale_fd,outside,noise,0
      enddo
    enddo
    close(iu)
    write(output_unit,'(2a)')'[JACOBIAN_CHECK] written ',path
  end subroutine jacobian_check

  subroutine face_scan(path)
    character(len=*),intent(in)::path
    character(len=512)::seg_file,npts_s
    real(wp)::fm(3),fp(3),dmat(3,3),info(3),ub(N,3),ua(N,3),ul(3),ur(3),th
    integer::lo,hi,i,code,iu,ios_s,ist,npts,k,ij
    lo=nd+1;hi=N-nd;ij=nd+cfg%N_pipe
    open(newunit=iu,file=path,status='replace',action='write')
    write(iu,'(a)')'kind,face_left_cell,theta,status,FM1,FM2,FM3,FP1,FP2,FP3,config,s_front,g0'
    do i=lo,hi-1
      call sim%face_pair(U(i,:),U(i+1,:),cfg%thetav(i),cfg%thetav(i+1),fm,fp,code,used_dissipation=dmat, &
        left_cell=i,junction_seal_info=info)
      write(iu,'(a,i0,a,es9.2,a,i0,9(",",es24.16))')'FACE,',i,',',0.0_wp,',',code,fm,fp,info
    enddo
    call get_environment_variable('PRIMS_FACE_SEGMENT_U',seg_file,status=ist)
    if(ist==0.and.len_trim(seg_file)>0)then
      npts=2001
      call get_environment_variable('PRIMS_FACE_SEGMENT_POINTS',npts_s,status=ist)
      if(ist==0.and.len_trim(npts_s)>0)read(npts_s,*)npts
      ua=U;ub=U
      open(newunit=k,file=trim(seg_file),status='old',action='read')
      do i=lo,hi
        read(k,*,iostat=ios_s)ub(i,:)
        if(ios_s/=0)error stop 'face scan: segment file too short'
      enddo
      close(k)
      do k=0,npts-1
        th=real(k,wp)/real(max(npts-1,1),wp)
        ul=ua(ij,:)+th*(ub(ij,:)-ua(ij,:));ur=ua(ij+1,:)+th*(ub(ij+1,:)-ua(ij+1,:))
        call sim%face_pair(ul,ur,cfg%thetav(ij),cfg%thetav(ij+1),fm,fp,code,left_cell=ij,junction_seal_info=info)
        write(iu,'(a,i0,a,es24.16,a,i0,9(",",es24.16))')'SEGMENT,',ij,',',th,',',code,fm,fp,info
      enddo
    endif
    close(iu)
    write(output_unit,'(2a)')'[FACE_SCAN] written ',path
  end subroutine face_scan

  subroutine contract_int(key,value)
    character(*),intent(in)::key
    integer(i4),intent(in)::value
    if(value==-1)then
      write(contract_unit,'(2a)')key,'=DEFAULT'
    else
      write(contract_unit,'(a,a,i0)')key,'=',value
    endif
  end subroutine contract_int

  pure function closure_name(id) result(name)
    integer(i4),intent(in)::id
    character(len=32)::name
    select case(id)
    case(1);name='STRATIFIED'
    case(2);name='BENDIKSEN'
    case(3);name='BHAGWAT_AZEVEDO2015'
    case(4);name='MONTGOMERY'
    case(5);name='CHEXAL_1992_AUTO'
    case(6);name='CHEXAL_1992_HIGH'
    case(7);name='CHEXAL_1992_LOW'
    case default;name='UNKNOWN'
    end select
  end function closure_name
  function shell_quote(s) result(quoted)
    character(len=*),intent(in)::s
    character(len=:),allocatable::quoted
    integer::k
    quoted=achar(39)
    do k=1,len(s)
      if(s(k:k)==achar(39))then
        quoted=quoted//achar(39)//achar(92)//achar(39)//achar(39)
      else
        quoted=quoted//s(k:k)
      endif
    enddo
    quoted=quoted//achar(39)
  end function

  subroutine print_steady_state_summary(nodes, vns, vnp, alphav, nrholv, nrhogv, njlv, njgv, omega_u, omega_rho, omega_P, Lr, Lp)
    use mod_kinds, only: wp, i4
    integer(i4), intent(in) :: nodes
    real(wp), intent(in)    :: vns(:), vnp(:), alphav(:), nrholv(:), nrhogv(:), njlv(:), njgv(:)
    real(wp), intent(in)    :: omega_u, omega_rho, omega_P, Lr, Lp
    integer(i4) :: n, i_in, i_base, i_out, i
    real(wp)    :: s_base_nd
    character(len=5) :: tag

    n = size(vns)
    i_in   = 1
    i_out  = n
    ! "BASE" = juncao pipeline-riser. Para malhas uniformes em s_nd = s/Lr:
    ! s_base_nd ~ Lp/Lr. Usa o ponto mais proximo.
    s_base_nd = Lp / max(Lr, tiny(1.0_wp))
    i_base    = int(minloc(abs(vns - s_base_nd), dim=1), kind=i4)

    write(*,'(a)') ''
    write(*,'(a)') ' >>> Estado estacionario usado como condicao inicial (resumo) <<<'
    write(*,'(a)') '  (valores dimensionais recuperados via omegas)'
    write(*,'(a)') '  idx   tag    s_nd         s_m[m]       alpha       P[bar]      jl[m/s]     jg[m/s]     rho_l      rho_g'

    do i = 1, n
      tag = '     '
      if (i == i_in) then
        tag = 'INLET'
      else if (i == i_base) then
        tag = 'BASE '
      else if (i == i_out) then
        tag = 'OUT  '
      end if
      call print_point(tag, i, vns, vnp, alphav, nrholv, nrhogv, njlv, njgv, omega_u, omega_rho, omega_P, Lr)
    end do

  end subroutine print_steady_state_summary

  subroutine print_point(tag, idx, vns, vnp, alphav, nrholv, nrhogv, njlv, njgv, omega_u, omega_rho, omega_P, Lr)
    use mod_kinds, only: wp, i4
    character(len=*), intent(in) :: tag
    integer(i4), intent(in) :: idx
    real(wp), intent(in)    :: vns(:), vnp(:), alphav(:), nrholv(:), nrhogv(:), njlv(:), njgv(:)
    real(wp), intent(in)    :: omega_u, omega_rho, omega_P, Lr
    real(wp) :: s_nd, s_m, alpha, P_bar, jl_dim, jg_dim, rhol_dim, rhog_dim

    s_nd     = vns(idx)
    s_m      = vns(idx) * Lr
    alpha    = alphav(idx)
    P_bar    = (vnp(idx) * omega_P) / 1.0e5_wp
    jl_dim   = njlv(idx) * omega_u
    jg_dim   = njgv(idx) * omega_u
    rhol_dim = nrholv(idx) * omega_rho
    rhog_dim = nrhogv(idx) * omega_rho

    write(*,'(i5,1x,a5,1x,es11.3,1x,es11.3,1x,es10.3,1x,es10.3,1x,es10.3,1x,es10.3,1x,es10.3,1x,es10.3)') &
         idx, tag, s_nd, s_m, alpha, P_bar, jl_dim, jg_dim, rhol_dim, rhog_dim

  end subroutine print_point


  subroutine fill_ghost_geometry(vns, theta, nd)
    use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
    real(wp), intent(inout) :: vns(:)
    real(wp), intent(inout) :: theta(:)
    integer, intent(in) :: nd
    integer :: N, k, iL, iR
    real(wp) :: dxL, dxR

    N = size(vns)
    if (N < 2*nd + 2) return

    iL = nd + 1
    dxL = vns(iL+1) - vns(iL)
    if (.not. ieee_is_finite(dxL) .or. abs(dxL) < 1.0e-12_wp) dxL = 1.0e-3_wp

    do k = 1, nd
      vns(iL-k) = vns(iL) - real(k,wp)*dxL
      theta(iL-k) = theta(iL)
    end do

    iR = N - nd
    dxR = vns(iR) - vns(iR-1)
    if (.not. ieee_is_finite(dxR) .or. abs(dxR) < 1.0e-12_wp) dxR = dxL

    do k = 1, nd
      vns(iR+k) = vns(iR) + real(k,wp)*dxR
      theta(iR+k) = theta(iR)
    end do

  end subroutine fill_ghost_geometry

end program main
