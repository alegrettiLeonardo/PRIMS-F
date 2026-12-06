module module_simulate_pipe_riser
  !! Conservative finite volumes, backward Euler and a pivoted band Newton solve.
  !! Every physical cell is an unknown. Phase mass is never clipped or reset.
  !! A matched junction has one phase flux and two momentum traces: its point
  !! force permits the pressure/phase-flux continuity prescribed by Burr.
  use mod_kinds, only: wp,i4
  use module_config, only: sim_config_t,first_physical_cell,last_physical_cell
  use module_find, only: compute_primitive_variables,pressure_fun_uj
  use module_closure_law, only: strat_piece_freeze
  use module_closure_law, only: CdUd_bhagwat, bendiksen_variant_active, bendiksen_family_si, bendiksen_interval, ui_re_upper, &
    bendiksen_blend_id, drift_g_si, drift_extension_active, drift_relation_id, closure_record, drift_factored_active, &
    evanescent_liquid_ablation, BENDIKSEN_MIRROR
  use module_single_phase,only:global_single_phase,single_phase_assemble,single_phase_face,single_phase_boundary,PHASE_TRANSITION_REQUIRED,PHASE_INVALID
  use module_active_set, only: active_set_direction
  use module_flow_regime, only: burr15_result_t,burr15_stability,BURR15_NOT_EVALUATED,stratified_stability_margin
  use module_jacobian, only: DFduj
  use module_boundary_conditions, only: outlet_reservoir_count, outlet_kinematic_mixture_count, outlet_kinematic_pure_count
  use module_feed_contracts, only: bc_tab_gas_on, bc_tab_ps_on, bc_mug_now, bc_nps_now, separator_np, &
    sep_dyn_on, feed_dyn_on, feed_kind, sep_p_try, sep_p, sep_Mg, sep_Ml, sep_Mg1, sep_Ml1, feed_M, feed_M1, feed_p, &
    acc_sep, acc_feed, eq_Cs, eq_Cf, eq_mg_ref, equipment_begin_step, equipment_set_attempt, equipment_snapshot, &
    equipment_commit, separator_residual, sep_last_iters, sep_solve_total, sep_iter_total, feed_solve_total, &
    feed_iter_total, EQ_SEP_NOROOT, cran_on, cran_x, cran_x1, cran_coef, cran_acc
  use module_roe_solver, only: roe_solver_t,roe_absA_from_A
  use module_time_step, only: time_integrator_t
  use module_solver_utils, only: fluid_dynamics_t
  use module_boundary_conditions, only: boundary_flux,apply_ghost_cells
  use module_boundary_trace, only: steady_junction_trace
  use module_steady_state, only: solve_alpha_from_superficials,STEADY_NO_ROOT
  use mod_void_helpers, only: ffan,Dffan,alpha2gamma,alpha2gamma_mode,alpha2gamma_calls,alpha2gamma_hits
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite,ieee_value,ieee_quiet_nan
  use, intrinsic :: iso_c_binding,only:c_int,c_char,c_null_char
  use, intrinsic :: iso_fortran_env, only: output_unit,int64,int32
  implicit none
  private
  public :: pipeline_riser_simulator_t,junction_phase_upwind
  integer,parameter,public :: NEWTON_GLOBALIZATION_FAILURE=6000
  ! Diagnostic counters of the T1 junction (profiling only; never used by the
  ! numerics): face solves, CPU inside them, implicit face Jacobians, explicit
  ! seal-map evaluations. Reported in run_status.txt of T1 runs.
  integer(int64),save,public :: junction_face_solves=0,junction_face_ijac=0,junction_seal_res_calls=0
  real(wp),save,public :: junction_face_cpu=0
  ! Diagnostic record of the last H7 (liquid bridge) solution of t1s_face, for the
  ! independent Rankine-Hugoniot check of the moving front (P0.5): [s, U_L1(3), U*(3),
  ! p_L1, p*]; NaN after any other exit. Written only; never read by the numerics.
  real(wp),save,public :: junction_seal_front(9)=0
  ! Diagnostic (round 20261124, P0.2): when junction_seal_gscan_on is set by a diagnostic
  ! driver, t1s_face samples g(z) = Fg(U_L*) - Fg(U_R*(z)) on z = k/200, k = 0..200, before its
  ! own search: junction_seal_gscan(1,k) = g (NaN if the inner solve fails), (2,k) = status.
  ! Default .false.: never set and never read by the numerics.
  logical,save,public :: junction_seal_gscan_on=.false.
  real(wp),save,public :: junction_seal_gscan(5,0:200)=0
  real(wp),save,public :: junction_seal_gscan_z(2)=[0.0_wp,1.0_wp]   ! sampled z interval
  real(wp),save,public :: junction_seal_gscan_qstart(2)=0             ! >0: start of the sampled inner solves
  ! Diagnostic (write-only): stage and code of the last failing elementary evaluation in
  ! t1s_res: [stage (1 pipe acoustic curve, 2 riser acoustic curve, 3 kinematic curve,
  ! 4 pipe flux, 5 riser flux), code, U2 of the state entering that stage].
  real(wp),save,public :: junction_seal_res_fail(3)=0
  ! Diagnostic (write-only, round 20261124 P0.3): last exit of the inner 2x2 solve t1s_solve2:
  ! [iterations, final scaled residual, smallest and largest singular value of the scaled
  ! 2x2 Jacobian diag(1/sc) J diag(max(|q|,1)) of the last iteration (NaN if none), exit path
  ! (1 converged < 1e-14, 2 stagnation below the face tolerance, 3 round-off floor, 0 failure),
  ! z, q1, q2].
  real(wp),save,public :: junction_seal_inner_last(8)=0
  ! Diagnostic (write-only, round 10 P0.3): last attempt of the face difference Jacobian
  ! (face_pair/differentiate): [side, component, halving iteration, status of the +h sample,
  ! status of the -h sample, status of the 2h one-sided sample (-99 if not tried)].
  integer,save,public :: face_diff_last(6)=0
  ! Diagnostic (write-only, round 11 P1.1): unit of the PIECEWISE event log (main opens it when
  ! PRIMS_PIECEWISE_EVENTS_OUT is set; -1 = off) and a caller tag (accepted-step counter).
  ! Line: tag, indicator (1 Re_g-2000, 2 Re_g-2300, 3 Re_l-2000, 4 Re_l-2200, 5 Re_l-2300),
  ! s_e, indicator at u0 and at the linear end point, p0, p1, theta.
  integer,save,public :: piecewise_log_unit=-1, piecewise_log_tag=0
  logical,save,public :: piecewise_log_all=.false.   ! also log every evaluation (indicator 0)
  logical,save,public :: piecewise_log_on=.false.    ! newunit= units are negative: test this flag
  ! Diagnostic (write-only, round 11 P0.3): last Roe path matrix A, its |A| (roe_absA_from_A)
  ! and speed evaluated by a regular face (not overwritten by lagged or junction faces).
  real(wp),save,public :: roe_last_a0(3,3)=0, roe_last_dmat(3,3)=0, roe_last_sp=0
  real(wp),save,public :: roe_last_ends(3,4)=0   ! [U_L, U_R(mapped), F(U_L), F(U_R)]
  ! Diagnostic (write-only, round 12 P0.2): at every accepted step, the norm of the FULLY
  ! implicit residual R_full(U) = R(U; D(U)) of the accepted state (the lagged residual
  ! R_lag(U; D(U_old)) is what the Newton loop converges). Line: step, t, dt, norm_lag, norm_full, status.
  logical,save,public :: full_residual_log_on=.false.
  ! Diagnostic counter (round 12): dissipation updates of dissipation_mode='PICARD'.
  integer(int64),save,public :: picard_updates=0
  ! Diagnostic (write-only, round 13 P0.3): trace of every dissipation update of
  ! dissipation_mode='PICARD' (main opens the unit when PRIMS_PICARD_TRACE_OUT is set). Line:
  ! attempted step, t(s), dt(s), Newton iteration, lagged norm before the update, full norm after
  ! it, extended cell and equation of the largest scaled residual, face (left cell) with the
  ! largest relative change of the dissipation matrix, that relative change, number of faces
  ! changing by more than 1e-8, U_L(3), U_R(3), D_before(9), D_after(9) of that face.
  logical,save,public :: picard_trace_on=.false.
  ! Round 13: junction configuration (4 = H4, 7 = H7; NaN without the seal model) of the last
  ! BASE evaluation of the junction face; read by the BDF2 history restart only.
  real(wp),save,public :: junction_config_last=0
  ! Diagnostic (write-only, round 14 P0.5): data of the last wave-configuration refusal of the
  ! seal face (status 1621): [site (1 common limit g0 = 0, 2 H4, 3 H7), front speed s (0 if not
  ! H7), lambda_1..3 of the pipe star state, lambda_1..3 of the riser state tested (U_M for
  ! sites 1 and 3, U_R* for site 2), alpha and u_g of the pipe star state]. With
  ! PRIMS_SEAL_WAVE_OUT set, every FACE failure of assemble() appends it to that file.
  real(wp),save,public :: junction_seal_wave_last(10)=0
  ! Diagnostic (write-only, round 14): Lax margin lambda_2(U_L1) - s of the last ACCEPTED-type
  ! H7 solution of the seal face (the front is a compressive shock only while it is positive),
  ! with alpha and u_g of U_L1; NaN after any other exit.
  real(wp),save,public :: junction_seal_lax_last(3)=0
  ! Round 16 (closure_selection='DYNAMIC_BURR'): closure ID of every pipe cell (cell index, dummies
  ! included). Allocated only in that mode; otherwise cell_closure is the fixed rule, unchanged.
  integer,allocatable,save,public :: dyn_closure(:)
  ! Round 27.7 (junction_trace_regime='BURR_TD'): closure of the pipe-side trace of the junction face for the
  ! current step (0: the closure of the last pipe cell) and its counters.
  integer,save,public :: jt_cid=0
  integer(int64),save,public :: jt_switches=0, jt_retries=0, jt_inconsistent=0, jt_drift_steps=0, &
    jt_pd_fallbacks=0
  ! Round 27.8 (burr_probe_basis='FLOW_RATES' or burr_probe_diagnostics): flow-rate stratified candidate of every pipe
  ! cell from the last dynamic_regime_probe call: [alpha(U), margin_state, G_l, G_g, alpha_s, margin_flow] (margins
  ! in m2/s2, mass fluxes nondimensional) and its number of roots (-1: not evaluated). Write-only diagnostics.
  real(wp),allocatable,save,public :: drp_diag(:,:)
  integer,allocatable,save,public :: drp_nroots(:)
  ! Round 27.8: last trace probe [lambda_2 (nondimensional; NaN if not hyperbolic or not evaluated), own decision,
  ! adjacent-cell closure] of junction_trace_regime='CHARACTERISTIC'.
  real(wp),save,public :: jt_char_last(3)=0
  ! Round 17 (junction_front='SUBCELL'): void fraction of the stratified part of the last pipe cell
  ! (upstream neighbour, last accepted state) and the last H7 reconstruction
  ! [liquid fraction phi of the cell, front speed s, alpha_S, residual of the momentum split].
  logical,save,public :: front_subcell_on=.false.
  real(wp),save,public :: front_alpha_s=0, front_last(4)=0
  ! Tracked front: index of the pipe cell that holds it (0: none). Pipe cells with a larger index
  ! are single-phase liquid (U2 = 0 exactly, closure id CLOSURE_LIQUID).
  integer,save,public :: front_cell=0
  ! Pressure of the front cell at the last accepted state: selects the EOS root that continues the
  ! accepted state when the gas mass of the cell is negative within a step (see front_eos).
  real(wp),save,public :: front_pref=0
  ! Round 18 (riser_front='HEAD'): riser cell that holds the gas penetration front (mixture
  ! below, liquid above); 0: none. Reference void fraction and pressure of its reconstruction;
  ! void fraction of the riser trace of the last gas-transmitting junction solution.
  integer,save,public :: head_cell=0
  real(wp),save,public :: head_alpha=0, head_pref=0, junction_rstar_last=0
  ! Round 18 (junction_h4_start='EXPAND'): number of face solves that used the expanded start.
  integer(int64),save,public :: junction_h4_expand_count=0
  ! Round 19 (diagnostics only, never read by the scheme): limited gas flux of the last residual
  ! assembly, sum over the limited faces of |F2_Roe - F2_limited| (nondimensional), and number of
  ! boundary Jacobians taken with the one-sided stencil of boundary_jacobian_u2='FORWARD'.
  real(wp),save,public :: gaspos_dflux=0
  integer(int64),save,public :: boundary_forward_total=0
  ! Round 21 (spatial_reconstruction='MUSCL'): active flag, limiter (1 minmod, 2 van Leer, 3 MC),
  ! reconstructed face evaluations and cells kept at zero slope (non-regular stencil) of the last assembly.
  logical,save,public :: muscl_on=.false.
  integer,save,public :: muscl_kind=1
  integer(int64),save,public :: muscl_faces_total=0
  integer,save,public :: muscl_flat_cells=0, muscl_faces_last=0
  public :: muscl_slope, muscl_limit
  ! Round 20: riser_head_outlet='TRACE' active; evaluations of the outlet with the liquid trace;
  ! momentum fluxes [leaving the pipe, entering the riser] of the junction face of the last assembly.
  logical,save,public :: outlet_trace_on=.false.
  ! Round 22 (front_split_start='ROBUST'): reconstructions whose secant needed another start, and halved iterates
  integer(int64),save,public :: split_robust_starts=0, split_robust_halvings=0
  integer(int64),save,public :: outlet_trace_count=0
  real(wp),save,public :: asm_junction_f3(2)=0
  integer,parameter,public :: CLOSURE_LIQUID=8
  public :: front_eos, front_split, front_cell_eval, front_cell_jac
  ! Round 18 (gas_flux_positivity): limiter of the last residual assembly. gaspos_mode 0 off,
  ! 1 probe, 2 limited. gaspos_info = [U2_L, U2_R, Roe gas flux, upwind gas flux, bound, beta] of
  ! the face with the smallest Roe weight psi (nondimensional).
  integer,save,public :: gaspos_mode=0, gaspos_count=0, gaspos_face=0
  ! Round 27.2 (liquid_flux_positivity='LIMITED'): donor-cell bound of the liquid flux (evanescent liquid)
  logical,save,public :: liqpos_on=.false.,liqpos_jac=.false.
  ! Round 27.3 (junction_gas_reversal='MIRROR_SLUG'): reverse transmission of gas through the junction (riser -> pipe)
  ! when the gas of the riser trace moves down, u_g(U_M) < 0; counters of face solutions in that configuration
  logical,save,public :: jrev_on=.false.
  integer(8),save,public :: jrev_solves=0,jrev_gap_seals=0
  ! Round 27.4 (junction_gas_reversal='MIRROR_H7R'): liquid bridge with reverse gas penetration (configuration 10);
  ! h7r_fail = [solve, eigen-structure, wave configuration, lambda2(U_A) > 0 accepted-but-reported]
  logical,save,public :: h7r_on=.false.,h7r_mix_scale=.false.
  integer(8),save,public :: h7r_tries=0,h7r_solves=0,h7r_fail(4)=0
  ! Round 27.4: H4 Illinois iterations whose inner solve stalled and were moved inside the bracket
  integer(8),save,public :: h4_retries=0,h4_full_solves=0
  ! Round 27.5 (junction_t1_acoustic_curve='INTEGRAL'): integral-curve evaluations and located regime switches
  integer(8),save,public :: curve_int_calls=0,curve_int_events=0,curve_int_g0_rescues=0
  ! R27.8 (FROZEN): Filippov sliding entries, sliding sub-steps and exits from a closure switch of the acoustic curve
  integer(8),save,public :: curve_int_slides=0,curve_int_slide_steps=0,curve_int_slide_exits=0
  ! step contractions where the frozen piece was not evaluable at the full step, and new parts started at the contracted
  ! fraction without a crossing before it
  integer(8),save,public :: curve_int_contractions=0,curve_int_contract_parts=0
  ! junction_t1_event_locate='CONTRACT': event-location trial fractions contracted to an evaluable one with the crossing
  ! bracketed before it (located), and contractions without such a crossing (original failure returned)
  integer(8),save,public :: curve_loc_contractions=0,curve_loc_failures=0
  integer(8),save,public :: curve_int_adapt_steps=0,curve_int_adapt_rejects=0,curve_int_adapt_halvings=0
  ! junction_t1_curve_step='REFINE': multiplier of M held for the current time step, raise flag of the current face
  ! solve, counters (raises, time steps that ended with a multiplier > 1, face re-solves) and largest multiplier
  integer,save :: curve_m_mult=1,curve_m_mult_max=1
  logical,save :: curve_m_raised=.false.
  integer(8),save,public :: curve_refine_raises=0,curve_refine_steps=0,curve_refine_resolves=0
  ! junction_t1_frozen_recovery='NATURAL': frozen recoveries retried with the natural pieces, accepted, refused
  integer(8),save,public :: frz_rec_retries=0,frz_rec_accepts=0,frz_rec_refusals=0
  ! transversal / grazing decisions at single-switch events; largest |rate| ratio min(|ra|,|rb|)/max(|ra|,|rb|) at a grazing
  ! decision and smallest |ra| (per unit of the sub-step pressure span) at transversal ones
  integer(8),save,public :: curve_int_transversal=0,curve_int_grazes=0
  real(wp),save,public :: curve_int_graze_rmax=0.0_wp,curve_int_trans_rmin=huge(1.0_wp),curve_int_graze_ramax=0.0_wp
  logical,save,public :: curve_int_on=.false.
  ! Round 27.6 (stratified_stability='BARNEA1991', diagnostic): junction wave-curve states with a complex spectrum,
  ! by class: 0 not stratified / criterion not evaluable, 1 IKH <= 0 or X_TD >= 1 (outside the stratified domain),
  ! 2 IKH > 0 and X_TD < 1 with 2000 < Re_l < 2200 (interfacial-velocity blend band of the closure), 3 other
  logical,save,public :: skh_on=.false.
  integer(8),save,public :: skh_cnt(0:3)=0
  integer,save :: skh_unit=-1
  logical,save :: skh_open=.false.   ! newunit= returns negative unit numbers
  real(wp),save :: skh_t=0.0_wp
  ! Round 27.5: CPU time and count of the junction face solves by resulting configuration (0 = refused,
  ! 4 H4, 7 H7 / common limit, 8 liquid-left seal, 9 H4R, 10 H7R); diagnostic only
  integer,save :: junction_cfg_now=0
  real(wp),save,public :: jface_cpu(0:10)=0
  integer(8),save,public :: jface_cnt(0:10)=0
  ! Round 27.5: reverse-face Jacobian columns that needed a one-sided stencil (no admissible central sample)
  integer(8),save,public :: face_fd_onesided=0
  ! Round 27.5: the one-sided fallback of the reverse-face Jacobian belongs to the R27.5 opt-ins (INTEGRAL curve or
  ! MIXTURE H7R scale); with neither, the R27.4 stencils are used unchanged.
  logical,save,public :: face_fd_fallback=.false.
  integer(8),save,public :: liqpos_faces=0
  ! round 27.3: active branch (+1 / -1 / 0) and beta of the liquid bound of the last face_pair call with a Jacobian
  integer,save :: liqpos_act_out=0
  real(wp),save :: liqpos_beta_out=0.0_wp
  ! round 24 (gas_flux_bound_speed='GAS'): speed of the positivity bound = largest gas velocity of the face states
  logical,save,public :: bound_gas_speed=.false.
  ! Round 23 (gas_residual_scale='FLUX_FROZEN'): gas scale of the base iterate, norm of the last assembly with it
  real(wp),allocatable,save,public :: gscale_frz(:)
  real(wp),save,public :: norm_frz_last=0
  logical,save,public :: gscale_frz_on=.false.
  real(wp),save,public :: gaspos_min_psi=1, gaspos_info(6)=0
  integer,save,public :: regime_updates_total=0,regime_inconsistent_steps=0,regime_changes_total=0
  ! Diagnostic (write-only, round 14): with PRIMS_SEAL_LAX_OUT set (main opens the unit), one
  ! line per accepted step: step, t(s), configuration, front speed (m/s), Lax margin
  ! lambda_2(U_L1) - s (m/s), alpha and u_g (m/s) of U_L1.
  logical,save,public :: seal_lax_log_on=.false.
  integer,save,public :: seal_lax_log_unit=-1
  ! Diagnostic counters (round 13): BDF2 steps, backward-Euler steps of a BDF2 run (start-up
  ! and restarts), history restarts at a change of junction configuration, steps whose
  ! extrapolated dissipation state was inadmissible (frozen at U^n instead), and difference
  ! columns of the coupled dissipation Jacobian.
  integer(int64),save,public :: bdf2_steps=0,bdf2_be_steps=0,bdf2_event_restarts=0,bdf2_dissipation_fallbacks=0
  ! ... steps taken with backward Euler because the linear extrapolation of a phase mass was
  ! not positive (BDF2 is not positivity preserving: a cell that empties quickly would be
  ! asked for a negative mass), and BDF2 attempts retried with backward Euler after a rejection.
  integer(int64),save,public :: bdf2_positivity_restarts=0,bdf2_failure_restarts=0
  integer(int64),save,public :: coupled_fd_columns=0
  integer,save,public :: picard_trace_unit=-1
  integer,save,public :: full_residual_log_unit=-1
  ! Diagnostic: if PRIMS_ASSEMBLY_FAIL_OUT is set, every assemble() failure appends
  ! 'status,index,stage,face_diff_last(1:6)' to that file. Unset (default): nothing is written.
  interface
    function checkpoint_rename(old,new)bind(C,name='rename')result(status)
      import c_int,c_char
      character(c_char),intent(in)::old(*),new(*)
      integer(c_int)::status
    end function
  end interface
  type :: pipeline_riser_simulator_t
    type(sim_config_t) :: cfg
    type(roe_solver_t) :: roe_solver
    type(fluid_dynamics_t) :: fd
    type(time_integrator_t) :: ti
    real(wp) :: alpha_eps=1e-12_wp,min_dt=1e-12_wp,max_dt=1e-3_wp
    real(wp) :: dt_growth=1.2_wp,dt_shrink=0.5_wp
    integer(i4) :: newton_fast=3,newton_slow=8,max_backtrack=18,maxit_root=100
    real(wp),allocatable :: ul_prev(:),ug_prev(:)
    integer(i4),allocatable :: idx_prev(:)
    real(wp),allocatable :: lagged_dissipation(:,:,:)
  contains
    procedure :: init,ensure_prev_arrays,update_prev_arrays,process_cell,simulate
    procedure :: point_state,face_pair,assemble
    procedure :: prepare_dissipation
    procedure :: effective_closures
    procedure :: admissibility_margin,constrained_direction
  end type
contains
  subroutine prepare_dissipation(this,U,status)
    !! Lag only the artificial-viscosity coefficients, consistently in the
    !! residual AND its derivative. Both physical fluxes remain implicit.
    !! This avoids a discontinuous numerical flux when a C0 empirical law's
    !! Jacobian crosses a Reynolds branch during Newton iterations.
    class(pipeline_riser_simulator_t),intent(inout)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(out)::status
    real(wp)::fm(3),fp(3),dmat(3,3),ua(3),ub(3)
    integer,allocatable::fid(:)
    integer::i,lo,hi
    status=0
    if(global_single_phase(U,this%cfg)>0)then
      if(allocated(this%lagged_dissipation))deallocate(this%lagged_dissipation)
      return
    endif
    if(trim(this%cfg%dissipation_mode)/='LAGGED'.and.trim(this%cfg%dissipation_mode)/='PICARD')then
      if(allocated(this%lagged_dissipation))deallocate(this%lagged_dissipation)
      return
    endif
    lo=first_physical_cell(this%cfg);hi=last_physical_cell(this%cfg)
    if(.not.allocated(this%lagged_dissipation))allocate(this%lagged_dissipation(3,3,size(U,1)))
    this%lagged_dissipation=0
    do i=lo,hi-1
      call front_face_states(this,U,i,ua,ub,fid,status)
      if(status/=0)return
      call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,status,used_dissipation=dmat,left_cell=i,force_ids=fid)
      if(status/=0)return
      this%lagged_dissipation(:,:,i)=dmat
    enddo
  end subroutine
  subroutine init(this,cfg)
    class(pipeline_riser_simulator_t),intent(inout)::this
    type(sim_config_t),intent(in)::cfg
    this%cfg=cfg
    this%min_dt=cfg%dt_min;this%max_dt=cfg%dt_max
    muscl_on=trim(cfg%spatial_reconstruction)=='MUSCL'
    muscl_kind=1
    if(trim(cfg%muscl_limiter)=='VANLEER')muscl_kind=2
    if(trim(cfg%muscl_limiter)=='MC')muscl_kind=3
    this%maxit_root=cfg%maxit
    call this%ensure_prev_arrays(cfg%nCells)
  end subroutine

  subroutine ensure_prev_arrays(this,n_cells)
    class(pipeline_riser_simulator_t),intent(inout)::this
    integer(i4),intent(in)::n_cells
    if(allocated(this%ul_prev))then
      if(size(this%ul_prev)/=n_cells)deallocate(this%ul_prev,this%ug_prev,this%idx_prev)
    endif
    if(.not.allocated(this%ul_prev))then
      allocate(this%ul_prev(n_cells),this%ug_prev(n_cells),this%idx_prev(n_cells))
      this%ul_prev=0;this%ug_prev=0;this%idx_prev=0
    endif
  end subroutine

  subroutine update_prev_arrays(this,U,thetav)
    class(pipeline_riser_simulator_t),intent(inout)::this
    real(wp),intent(in)::U(:,:),thetav(:)
    real(wp)::v(6),f(3),s(3),a(3,3),ds(3,3)
    integer::i,code
    call this%ensure_prev_arrays(size(U,1))
    do i=1,size(U,1)
      call this%point_state(U(i,:),thetav(i),v,f,s,a,ds,code,.false.,cell_closure(this,thetav(i),i))
      if(code/=0)cycle
      this%ul_prev(i)=v(5);this%ug_prev(i)=v(6)
      this%idx_prev(i)=merge(0,1,cell_closure(this,thetav(i),i)==1)
    enddo
  end subroutine

  subroutine effective_closures(this,ids)
    !! Closure ID actually dispatched to every cell by the operators (the same
    !! cell_closure used by point_state, faces, sources and Jacobians). Written
    !! to closure_contract.txt so that requested and executed closures can be
    !! audited; it does not change any computation.
    class(pipeline_riser_simulator_t),intent(in)::this
    integer,intent(out)::ids(:)
    integer::i
    do i=1,size(ids)
      ids(i)=cell_closure(this,this%cfg%thetav(i),i)
    enddo
  end subroutine effective_closures

  integer function cell_closure(this,theta,i) result(cid)
    class(pipeline_riser_simulator_t), intent(in) :: this
    real(wp), intent(in) :: theta
    integer, intent(in), optional :: i
    logical :: in_pipe
    ! The supplied mesh section resolves the shared horizontal angle.
    ! Retain the signed-angle convention for nonhorizontal operators.
    in_pipe=theta<0.0_wp
    if(theta==0.0_wp.and.present(i).and.this%cfg%N_pipe>0)in_pipe=i<=this%cfg%num_dummy_cells+this%cfg%N_pipe
    cid=this%cfg%closure_riser
    if(in_pipe)then
      cid=this%cfg%closure_pipe
      if(present(i).and.allocated(dyn_closure))then
        if(i>=1.and.i<=size(dyn_closure))cid=dyn_closure(i)
      endif
      if(present(i).and.front_cell>0)then
        if(i>front_cell)cid=CLOSURE_LIQUID
      endif
    endif
  end function cell_closure

  integer function front_two_phase_closure() result(cid)
    !! Round 27.7: closure of the two-phase (upstream) part of the pipe cell that holds the tracked
    !! liquid front. FIXED (rounds 17-27.6): the stratified closure, 1. DYNAMIC_BURR: the regime that
    !! dynamic_regime_probe chose for that cell from the stratified candidate of its two-phase part
    !! (the liquid part is always CLOSURE_LIQUID). Frozen within a step, like every pipe regime.
    cid=1
    if(front_cell>0.and.allocated(dyn_closure))then
      if(front_cell<=size(dyn_closure))cid=dyn_closure(front_cell)
    endif
  end function front_two_phase_closure

  subroutine front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)
    !! Round 17: pressure and volumetric gas content of a conservative state with the EOS of
    !! compute_primitive_variables (U1/rho_l(p) + U2/rho_g(p) = 1), written so that it stays defined
    !! when U2 passes through zero (w <= 0). Needed by the cell that holds the front in the step in
    !! which the front crosses a cell face. For U2 < 0 the EOS has two positive roots, p and
    !! -a Cg^2 Cl^2 U2 / p (they exchange order at w = -p/(rho_l Cl^2), about -1e-4); the root nearest
    !! to front_pref, the pressure of the front cell at the accepted state, continues the
    !! reconstruction (1-phi) US + phi UL. Nothing is clipped.
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3)
    real(wp),intent(out)::p,rl,rg,w,dpdu1
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo,pref
    real(wp)::a,q,b,disc,p2,pr
    pr=front_pref;if(present(pref))pr=pref
    code=-22;p=0;rl=0;rg=0;w=0;dpdu1=0
    a=this%cfg%nrho_l0-this%cfg%nP_l0/this%cfg%nCl**2
    q=U(2)*(this%cfg%nCg/this%cfg%nCl)**2
    b=a-U(1)-q
    if(present(u1_lo))b=((a-U(1))-u1_lo)-q
    disc=b*b+4*a*q
    if(.not.(disc>0.0_wp))return
    disc=sqrt(disc)
    if(b<0.0_wp)then
      p=0.5_wp*this%cfg%nCl**2*(disc-b)
      if(U(2)<0.0_wp.and.pr>0.0_wp)then
        p2=-a*this%cfg%nCg**2*this%cfg%nCl**2*U(2)/p
        if(abs(p2-pr)<abs(p-pr))p=p2
      endif
    else
      p=2*a*this%cfg%nCg**2*U(2)/(b+disc)
    endif
    rg=p/this%cfg%nCg**2;rl=this%cfg%nrho_l0+(p-this%cfg%nP_l0)/this%cfg%nCl**2
    if(.not.(p>0.0_wp.and.rl>0.0_wp.and.ieee_is_finite(p)))return
    w=U(2)/rg
    dpdu1=rg/(rl*w/this%cfg%nCg**2+rg*(1-w)/this%cfg%nCl**2)
    code=0
  end subroutine front_eos

  subroutine front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo,cid,pref)
    !! Round 17: conservative sub-cell reconstruction of the pipe cell that holds the liquid front.
    !! The cell (average U, pressure p and average void fraction w from the EOS) is a stratified
    !! part of void fraction alpha_s (length fraction 1-phi) followed by a pure-liquid part
    !! (length fraction phi), both at p:
    !!   phi = 1 - w/alpha_s
    !!   US1 = (1-alpha_s) rho_l(p), US2 = alpha_s rho_g(p),  UL = (rho_l(p), 0, rho_l u_L)
    !! so that (1-phi) US + phi UL = U for the two phase masses identically. The front between the
    !! two parts moves with speed s; the relative fluxes F - s U are continuous across it:
    !!   gas     alpha_s rho_g (u_g,S - s) = 0            =>  s = u_g,S
    !!   liquid  (1-alpha_s) rho_l (u_l,S - s) = rho_l (u_L - s)   =>  u_L = s alpha_s + (1-alpha_s) u_l,S
    !! and the mixture momentum of the cell closes the split:
    !!   U3 = (1-phi) US3 + phi rho_l u_L   =>   US3 = U3 - phi alpha_s (rho_l-rho_g) u_g(US)
    !! with u_g(US) from the stratified closure (one scalar equation, secant iterations).
    !! The same formulas extend to phi > 1 (U2 < 0) and phi < 0: the states of a step during which
    !! the front leaves the cell. U is never modified. sfr = s. code /= 0: failed evaluation.
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3),theta,alpha_s
    real(wp),intent(out)::US(3),UL(3),phi,sfr
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo,pref
    ! round 18: closure of the two-phase part (default 1, stratified pipe) and reference pressure
    integer,intent(in),optional::cid
    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,k,scl
    integer::it,cidl
    cidl=1;if(present(cid))cidl=cid
    US=U;UL=U;phi=0;sfr=0
    if(.not.(alpha_s>0.0_wp.and.alpha_s<1.0_wp))then
      code=-23;return
    endif
    if(trim(this%cfg%front_momentum_jump)=='RANKINE_HUGONIOT'.or.cidl/=1)then
      ! riser interfaces always use the complete jump conditions
      call front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,cidl,u1_lo,pref);return
    endif
    call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)
    if(code/=0)return
    phi=1.0_wp-w/alpha_s
    US(1)=(1.0_wp-alpha_s)*rl;US(2)=alpha_s*rg
    k=phi*alpha_s*(rl-rg);scl=max(abs(U(3)),abs(k),1e-30_wp)
    m0=U(3)
    US(3)=m0;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cidl)
    if(code/=0)return
    g0=m0-U(3)+k*v(6)
    m1=U(3)-k*v(6);g1=g0
    do it=1,40
      US(3)=m1;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cidl)
      if(code/=0)return
      g1=m1-U(3)+k*v(6)
      if(abs(g1)<=64*epsilon(1.0_wp)*scl.or.m1==m0.or.g1==g0)exit
      m2=m1-g1*(m1-m0)/(g1-g0)
      m0=m1;g0=g1;m1=m2
    enddo
    front_last(4)=g1/scl
    if(abs(g1)>1e-10_wp*scl)then
      code=-21;return
    endif
    sfr=v(6)
    UL=[rl,0.0_wp,rl*(sfr*alpha_s+(1.0_wp-alpha_s)*v(5))]
    code=0
  end subroutine front_split

  subroutine front_split_rh(this,U,theta,alpha_s,US,UL,phi,sfr,code,cid,u1_lo,pref)
    !! Round 18: reconstruction of the front cell with the COMPLETE Rankine-Hugoniot conditions.
    !! Stratified part US at p_S, liquid part UL at p_L, front speed s:
    !!   gas       alpha_S rho_g (u_g - s) = 0
    !!   liquid    rho_L (u_L - s) = (1-alpha_S) rho_lS (u_l - s) =: M
    !!   momentum  pi_P (p_L - p_S) = M (u_l - u_L)        (dynamic pressure jump, >= 0)
    !! and the three cell averages (1-phi) US + phi UL = U:
    !!   U2 = (1-phi) alpha_S rho_g(p_S)
    !!   U1 = rho_l(p_S) (1 - alpha_S (1-phi)) + phi (p_L - p_S)/c_l^2
    !!   U3 = (1-phi) m_S + phi rho_L u_L.
    !! Fixed point on d = p_L - p_S (its effect on the masses is d/(rho_l c_l^2) ~ 1e-7): the EOS
    !! of the cell with U1 reduced by phi d/c_l^2 gives p_S and phi, a scalar secant gives m_S, the
    !! jump conditions give u_L and d. Same extension to phi > 1 and phi < 0 as front_split.
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3),theta,alpha_s
    real(wp),intent(out)::US(3),UL(3),phi,sfr
    integer,intent(out)::code
    integer,intent(in)::cid
    real(wp),intent(in),optional::u1_lo,pref
    real(wp)::p,rl,rg,w,dpdu1,v(6),f(3),s(3),a(3,3),ds(3,3),m0,m1,m2,g0,g1,scl,dpl,dnew,rll,ue(3),phi0,pip,ulq,c2
    integer::it,outer,kst
    logical::done,robust
    US=U;UL=U;phi=0;sfr=0
    pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2);c2=this%cfg%nCl**2
    dpl=0.0_wp;done=.false.;g1=0;scl=1;ulq=0;rll=0
    robust=trim(this%cfg%front_split_start)=='ROBUST'
    do outer=1,40
      phi0=phi
      ue=U;ue(1)=U(1)-phi0*dpl/c2
      call front_eos(this,ue,p,rl,rg,w,dpdu1,code,u1_lo,pref)
      if(code/=0)return
      phi=1.0_wp-w/alpha_s
      rll=rl+dpl/c2
      US(1)=(1.0_wp-alpha_s)*rl;US(2)=alpha_s*rg
      scl=max(abs(U(3)),abs(phi*alpha_s*(rl-rg)),1e-30_wp)
      m0=U(3)
      US(3)=m0;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cid)
      if(code/=0.and.robust)then
        ! round 22: the momentum of the cell average is not an evaluable state of the two-phase part
        do kst=1,3
          m0=merge(0.0_wp,(1.0_wp-alpha_s)*U(3)/real(kst,wp),kst==3)
          US(3)=m0;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cid)
          if(code==0)exit
        enddo
        if(code==0)split_robust_starts=split_robust_starts+1
      endif
      if(code/=0)return
      g0=(1.0_wp-phi)*m0+phi*(rll*v(6)+(1.0_wp-alpha_s)*rl*(v(5)-v(6)))-U(3)
      m1=m0-g0;g1=g0
      do it=1,40
        US(3)=m1;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cid)
        if(code/=0.and.robust)then
          do kst=1,40
            m1=0.5_wp*(m0+m1)
            US(3)=m1;call this%point_state(US,theta,v,f,s,a,ds,code,.false.,cid)
            split_robust_halvings=split_robust_halvings+1
            if(code==0.or.m1==m0)exit
          enddo
        endif
        if(code/=0)return
        g1=(1.0_wp-phi)*m1+phi*(rll*v(6)+(1.0_wp-alpha_s)*rl*(v(5)-v(6)))-U(3)
        if(abs(g1)<=64*epsilon(1.0_wp)*scl.or.m1==m0.or.g1==g0)exit
        m2=m1-g1*(m1-m0)/(g1-g0)
        m0=m1;g0=g1;m1=m2
      enddo
      if(abs(g1)>1e-10_wp*scl)then
        code=-21;return
      endif
      sfr=v(6)
      ulq=sfr+(1.0_wp-alpha_s)*(rl/rll)*(v(5)-sfr)
      dnew=(1.0_wp-alpha_s)*rl*(v(5)-sfr)*(v(5)-ulq)/pip
      if(outer>1.and.abs(dnew-dpl)<=1e-14_wp*max(p,1.0_wp).and.abs(phi-phi0)<=1e-14_wp)then
        done=.true.;exit
      endif
      dpl=dnew
    enddo
    if(.not.done)then
      code=-24;return
    endif
    front_last(4)=g1/scl
    UL=[rll,0.0_wp,rll*ulq]
    code=0
  end subroutine front_split_rh

  subroutine front_cell_eval(this,U,theta,alpha_s,US,UL,phi,sfr,S,code,u1_lo,cid,pref)
    !! Round 17: reconstruction of the front cell and its source term, the length-weighted sum of
    !! the sources of the two parts: S = (1-phi) S(US) + phi S(UL).
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3),theta,alpha_s
    real(wp),intent(out)::US(3),UL(3),phi,sfr,S(3)
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo,pref
    integer,intent(in),optional::cid
    real(wp)::v(6),f(3),ss(3),sl(3),a(3,3),ds(3,3)
    integer::cidl
    cidl=1;if(present(cid))cidl=cid
    S=0
    call front_split(this,U,theta,alpha_s,US,UL,phi,sfr,code,u1_lo,cid,pref)
    if(code/=0)return
    call this%point_state(US,theta,v,f,ss,a,ds,code,.false.,cidl)
    if(code/=0)return
    call this%point_state(UL,theta,v,f,sl,a,ds,code,.false.,CLOSURE_LIQUID)
    if(code/=0)return
    S=(1.0_wp-phi)*ss+phi*sl
  end subroutine front_cell_eval

  subroutine front_cell_jac(this,U,theta,alpha_s,dus,dul,dsm,code,u1_lo,cid,pref)
    !! Round 17: d(US, UL, S)/dU of front_cell_eval by central differences. The step of U1 is
    !! limited to a relative pressure change of 1e-6 (dp/dU1 is large in a nearly full cell).
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3),theta,alpha_s
    real(wp),intent(out)::dus(3,3),dul(3,3),dsm(3,3)
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo,pref
    integer,intent(in),optional::cid
    real(wp)::h(3),up(3),um(3),a1(3),b1(3),c1(3),a2(3),b2(3),c2(3),ph,sf,p,rl,rg,w,dpdu1
    integer::k
    dus=0;dul=0;dsm=0
    call front_eos(this,U,p,rl,rg,w,dpdu1,code,u1_lo,pref)
    if(code/=0)return
    h=[1e-6_wp*min(abs(U(1)),abs(p/dpdu1)),1e-6_wp*alpha_s*rg,1e-6_wp*max(abs(U(3)),1e-3_wp*abs(U(1)))]
    do k=1,3
      up=U;um=U;up(k)=U(k)+h(k);um(k)=U(k)-h(k)
      call front_cell_eval(this,up,theta,alpha_s,a1,b1,ph,sf,c1,code,u1_lo,cid,pref)
      if(code/=0)return
      call front_cell_eval(this,um,theta,alpha_s,a2,b2,ph,sf,c2,code,u1_lo,cid,pref)
      if(code/=0)return
      dus(:,k)=(a1-a2)/(2*h(k));dul(:,k)=(b1-b2)/(2*h(k));dsm(:,k)=(c1-c2)/(2*h(k))
    enddo
  end subroutine front_cell_jac

  pure subroutine muscl_ratios(kind,a,b,cl,cr)
    !! Round 21: phi(a,b)/a and phi(a,b)/b on the branch of the limiter (0 where a b <= 0)
    integer,intent(in)::kind
    real(wp),intent(in)::a,b
    real(wp),intent(out)::cl,cr
    real(wp)::c(3)
    cl=0.0_wp;cr=0.0_wp
    if(.not.(a*b>0.0_wp))return
    select case(kind)
    case(2)
      cl=2.0_wp*b/(a+b);cr=2.0_wp*a/(a+b)
    case(3)
      c=[2.0_wp*abs(a),0.5_wp*abs(a+b),2.0_wp*abs(b)]
      if(c(1)<=c(2).and.c(1)<=c(3))then
        cl=2.0_wp;cr=2.0_wp*a/b
      else if(c(3)<=c(2))then
        cl=2.0_wp*b/a;cr=2.0_wp
      else
        cl=0.5_wp*(a+b)/a;cr=0.5_wp*(a+b)/b
      endif
    case default
      if(abs(a)<=abs(b))then
        cl=1.0_wp;cr=a/b
      else
        cl=b/a;cr=1.0_wp
      endif
    end select
  end subroutine muscl_ratios
  pure subroutine muscl_limit(kind,a,b,phi,pa,pb)
    !! Round 21: limited slope phi(a,b) of the one-sided slopes a (left) and b (right) and its partial
    !! derivatives on the selected branch (0 where a b <= 0). kind 1 minmod, 2 van Leer, 3 MC.
    integer,intent(in)::kind
    real(wp),intent(in)::a,b
    real(wp),intent(out)::phi,pa,pb
    real(wp)::sg,c(3)
    phi=0.0_wp;pa=0.0_wp;pb=0.0_wp
    if(.not.(a*b>0.0_wp))return
    select case(kind)
    case(2)
      phi=2.0_wp*a*b/(a+b);pa=2.0_wp*b*b/(a+b)**2;pb=2.0_wp*a*a/(a+b)**2
    case(3)
      sg=sign(1.0_wp,a);c=[2.0_wp*abs(a),0.5_wp*abs(a+b),2.0_wp*abs(b)]
      if(c(1)<=c(2).and.c(1)<=c(3))then
        phi=2.0_wp*a;pa=2.0_wp
      else if(c(3)<=c(2))then
        phi=2.0_wp*b;pb=2.0_wp
      else
        phi=0.5_wp*(a+b);pa=0.5_wp;pb=0.5_wp
      endif
    case default
      if(abs(a)<=abs(b))then
        phi=a;pa=1.0_wp
      else
        phi=b;pb=1.0_wp
      endif
    end select
  end subroutine muscl_limit
  subroutine muscl_slope(this,U,i,sig,dsg,ok,u1_lo,incl,incr,side)
    !! Round 21: limited slope (per unit nondimensional length) of the conservative variables of cell i
    !! and its derivatives: dsg(k,1..3) = d sig_k / d U_k of cells i-1, i, i+1 (componentwise limiter).
    !! Only for a regular stencil: three physical cells of the same section (pipe or riser), none of them
    !! tracked, the same closure, no liquid closure, positive gas mass. Otherwise ok = .false., sig = 0.
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(in)::i
    real(wp),intent(out)::sig(3),dsg(3,3)
    logical,intent(out)::ok
    real(wp),intent(in),optional::u1_lo(:)
    ! face increments: left face U_i - incl, right face U_i + incr (ratio form, see muscl_ratios)
    real(wp),intent(out),optional::incl(3),incr(3)
    ! side: 0 no reconstruction, 1 left face only (one-sided slope from i-1), 2 right face only
    ! (one-sided from i+1), 3 both faces (centred limited slope)
    integer,intent(out),optional::side
    integer::lo,hi,iN,k,c0,sd
    logical::okl,okr
    real(wp)::dm,dp,dl,dr,phi,pa,pb,cl,cr
    ok=.false.;sig=0.0_wp;dsg=0.0_wp;sd=0
    if(present(incl))incl=0.0_wp
    if(present(incr))incr=0.0_wp
    if(present(side))side=0
    lo=first_physical_cell(this%cfg);hi=last_physical_cell(this%cfg);iN=lo+this%cfg%N_pipe-1
    if(i<lo.or.i>hi)return
    if(i==front_cell.or.i==head_cell)return
    c0=cell_closure(this,this%cfg%thetav(i),i)
    if(c0==CLOSURE_LIQUID.or..not.(U(i,2)>0.0_wp))return
    okl=nb_ok(i-1);okr=nb_ok(i+1)
    if(okl.and.okr)then
      sd=3
    else if(okl.and.i==hi)then
      sd=1      ! outlet cell: one-sided toward the interior
    else if(okr.and.i==lo)then
      sd=2      ! inlet cell: one-sided toward the interior
    else
      return
    endif
    if(present(side))side=sd
    if(sd/=3)then
      ! one-sided slope: linear interpolation to the face toward the regular neighbour
      do k=1,3
        if(sd==1)then
          dm=0.5_wp*(this%cfg%cell_width(i-1)+this%cfg%cell_width(i))
          dl=U(i,k)-U(i-1,k)
          if(k==1.and.present(u1_lo))then
            if(size(u1_lo)>=i)dl=dl+(u1_lo(i)-u1_lo(i-1))
          endif
          sig(k)=dl/dm;dsg(k,1)=-1.0_wp/dm;dsg(k,2)=1.0_wp/dm
          if(present(incl))incl(k)=(0.5_wp*this%cfg%cell_width(i)/dm)*dl
        else
          dp=0.5_wp*(this%cfg%cell_width(i)+this%cfg%cell_width(i+1))
          dr=U(i+1,k)-U(i,k)
          if(k==1.and.present(u1_lo))then
            if(size(u1_lo)>=i+1)dr=dr+(u1_lo(i+1)-u1_lo(i))
          endif
          sig(k)=dr/dp;dsg(k,2)=-1.0_wp/dp;dsg(k,3)=1.0_wp/dp
          if(present(incr))incr(k)=(0.5_wp*this%cfg%cell_width(i)/dp)*dr
        endif
      enddo
      return
    endif
    dm=0.5_wp*(this%cfg%cell_width(i-1)+this%cfg%cell_width(i))
    dp=0.5_wp*(this%cfg%cell_width(i)+this%cfg%cell_width(i+1))
    do k=1,3
      dl=U(i,k)-U(i-1,k);dr=U(i+1,k)-U(i,k)
      if(k==1.and.present(u1_lo))then
        if(size(u1_lo)>=i+1)then
          dl=dl+(u1_lo(i)-u1_lo(i-1));dr=dr+(u1_lo(i+1)-u1_lo(i))
        endif
      endif
      call muscl_limit(muscl_kind,dl/dm,dr/dp,phi,pa,pb)
      sig(k)=phi;dsg(k,1)=-pa/dm;dsg(k,2)=pa/dm-pb/dp;dsg(k,3)=pb/dp
      if(present(incl).or.present(incr))then
        call muscl_ratios(muscl_kind,dl/dm,dr/dp,cl,cr)
        if(present(incl))incl(k)=(0.5_wp*this%cfg%cell_width(i)/dm*cl)*dl
        if(present(incr))incr(k)=(0.5_wp*this%cfg%cell_width(i)/dp*cr)*dr
      endif
    enddo
    ok=.true.
  contains
    logical function nb_ok(j)
      !! neighbour j is a regular cell of the same section and closure, with gas, not tracked
      integer,intent(in)::j
      nb_ok=.false.
      if(j<lo.or.j>hi)return
      if((j<=iN).neqv.(i<=iN))return
      if(j==front_cell.or.j==head_cell)return
      if(cell_closure(this,this%cfg%thetav(j),j)/=c0)return
      nb_ok=U(j,2)>0.0_wp
    end function nb_ok
  end subroutine muscl_slope
  subroutine front_face_states(this,U,i,ua,ub,fid,code,u1_lo,kl,kr)
    !! Rounds 17/18: the two states (and closures) seen by the fixed face i|i+1 when interfaces are
    !! tracked. A tracked cell shows to each of its faces the part of its reconstruction that
    !! touches that face:
    !!   pipe front (kind 1): stratified part to the left face, liquid part to the right face;
    !!   riser head (kind 3): mixture to the lower face, liquid part to the upper face.
    !! A liquid part is a single-phase liquid state (closure CLOSURE_LIQUID): the gas flux through a
    !! fixed face is zero only where the region next to it is liquid. kl, kr: kind of the tracked
    !! cell that supplied the left / right state (0: the cell state itself).
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(in)::i
    real(wp),intent(out)::ua(3),ub(3)
    integer,allocatable,intent(inout)::fid(:)
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo(:)
    integer,intent(out),optional::kl,kr
    real(wp)::u2p(3),ulq(3),frac,sfr
    integer::idl,idr,kkl,kkr
    code=0;ua=U(i,:);ub=U(i+1,:);kkl=0;kkr=0
    if(present(kl))kl=0
    if(present(kr))kr=0
    if(allocated(fid))deallocate(fid)
    if(front_cell<=0.and.head_cell<=0)return
    if(i==front_cell)kkl=1
    if(i==head_cell)kkl=3
    if(i+1==front_cell)kkr=1
    if(i+1==head_cell)kkr=3
    if(kkl==0.and.kkr==0)return
    idl=cell_closure(this,this%cfg%thetav(i),i);idr=cell_closure(this,this%cfg%thetav(i+1),i+1)
    if(kkl/=0)then
      call tracked_split(this,U,i,kkl,u2p,ulq,frac,sfr,code,u1_lo)
      if(code/=0)return
      ua=ulq;idl=CLOSURE_LIQUID
    endif
    if(kkr/=0)then
      call tracked_split(this,U,i+1,kkr,u2p,ulq,frac,sfr,code,u1_lo)
      if(code/=0)return
      ub=u2p
    endif
    fid=[idl,idr]
    if(present(kl))kl=kkl
    if(present(kr))kr=kkr
  end subroutine front_face_states

  subroutine tracked_split(this,U,ic,kind,u2p,ulq,frac,sfr,code,u1_lo)
    !! reconstruction of tracked cell ic: two-phase part, liquid part, liquid length fraction, speed
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(in)::ic,kind
    real(wp),intent(out)::u2p(3),ulq(3),frac,sfr
    integer,intent(out)::code
    real(wp),intent(in),optional::u1_lo(:)
    real(wp),allocatable::lo1
    if(present(u1_lo))lo1=u1_lo(ic)
    select case(kind)
    case(1)
      call front_split(this,U(ic,:),this%cfg%thetav(ic),front_alpha_s,u2p,ulq,frac,sfr,code,lo1,front_two_phase_closure())
    case default
      call front_split(this,U(ic,:),this%cfg%thetav(ic),head_alpha,u2p,ulq,frac,sfr,code,lo1,this%cfg%closure_riser,head_pref)
    end select
  end subroutine tracked_split

  subroutine dynamic_regime_probe(this,U,ids,margin,nchanged,u1_lo)
    !! Round 16: closure of every physical pipe cell as a function of its conservative state.
    !! The STRATIFIED candidate is recovered from U (closure 1); the cell is stratified while the
    !! candidate exists and its stability margin ug**2 - ucrit**2 is negative, and uses
    !! closure_pipe_drift otherwise. One state function serves both directions of the transition;
    !! no history, hysteresis or state modification. A single-phase cell keeps the stratified ID.
    !! Round 27.7 (junction_front='SUBCELL'): the cell that holds the tracked liquid front is a
    !! two-phase part US plus a liquid part; its regime is the regime of US, whose stratified
    !! candidate is the stratified split of the cell (front_split with closure 1). The criterion is
    !! thus always evaluated on a stratified candidate, as for every other cell, and there is no
    !! circularity between the closure in use and the regime test. Cells downstream of the front
    !! are single-phase liquid (CLOSURE_LIQUID in cell_closure) and keep the stratified ID.
    !! u1_lo (u1_storage='DELTA'): low-order words of U1, used in the pressure recovery exactly as
    !! in the residual (absent: the round 16 recovery from the high-order word only).
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:)
    integer,intent(out)::ids(:),nchanged
    real(wp),intent(out)::margin(:)
    real(wp),intent(in),optional::u1_lo(:)
    real(wp)::v(6),f(3),s(3),a(3,3),ds(3,3),m,us_(3),ul_(3),ph_,sf_
    real(wp)::w_(6),sv_(3),as_,mf_
    real(wp),allocatable::lo1
    integer::i,code,form,st,kcur,c2_,nr_,stf_,csp_
    logical::rates_on,rates_diag
    rates_on=trim(this%cfg%burr_probe_basis)=='FLOW_RATES'
    rates_diag=this%cfg%burr_probe_diagnostics
    m=ieee_value(0.0_wp,ieee_quiet_nan)
    form=1
    if(trim(this%cfg%burr_criterion)=='BURR53')form=2
    if(trim(this%cfg%burr_criterion)=='PRINTED')form=3
    ids=this%cfg%closure_pipe;margin=ieee_value(0.0_wp,ieee_quiet_nan);nchanged=0
    do i=this%cfg%num_dummy_cells+1,this%cfg%num_dummy_cells+this%cfg%N_pipe
      if(allocated(lo1))deallocate(lo1)
      if(present(u1_lo))then
        if(size(u1_lo)>=i)lo1=u1_lo(i)
      endif
      if(front_cell>0.and.i>front_cell)then
        ! single-phase liquid behind the tracked front: no regime decision
        if(allocated(dyn_closure))then
          if(ids(i)/=dyn_closure(i))nchanged=nchanged+1
        endif
        cycle
      endif
      csp_=0
      if(i==front_cell)then
        call front_split(this,U(i,:),this%cfg%thetav(i),front_alpha_s,us_,ul_,ph_,sf_,code,lo1,1)
        csp_=code
        if(code==0)call this%point_state(us_,this%cfg%thetav(i),v,f,s,a,ds,code,.false.,1)
      else
        call this%point_state(U(i,:),this%cfg%thetav(i),v,f,s,a,ds,code,.false.,1,u1_lo=lo1)
      endif
      if(code/=0)then
        ids(i)=this%cfg%closure_pipe_drift
      else
        m=stratified_stability_margin(v(1),v(6)*this%cfg%omega_u,v(2)*this%cfg%omega_rho,v(3)*this%cfg%omega_rho, &
          this%cfg%thetav(i),this%cfg%D_H,this%cfg%G,form,st)
        margin(i)=m
        if(st==0)then
          if(m>=0.0_wp)ids(i)=this%cfg%closure_pipe_drift
        else if(st/=2)then
          ids(i)=this%cfg%closure_pipe_drift
        endif
      endif
      if(rates_on.or.rates_diag)then
        ! Round 27.8: Taitel-Dukler candidate at the phase mass fluxes of the cell (or of the two-phase part of the
        ! front cell) under the closure it currently uses
        kcur=this%cfg%closure_pipe
        if(allocated(dyn_closure))then
          if(i<=size(dyn_closure))kcur=dyn_closure(i)
        endif
        if(i==front_cell)then
          sv_=us_
        else
          sv_=U(i,:)
        endif
        if(allocated(drp_diag))then
          drp_diag(i,:)=ieee_value(0.0_wp,ieee_quiet_nan);drp_nroots(i)=-1;drp_diag(i,7)=real(kcur,wp)
          if(code==0)drp_diag(i,1:2)=[v(1),m]
        endif
        c2_=1
        if(i/=front_cell.or.csp_==0)then
          if(i==front_cell)then
            call this%point_state(sv_,this%cfg%thetav(i),w_,f,s,a,ds,c2_,.false.,kcur)
          else
            call this%point_state(sv_,this%cfg%thetav(i),w_,f,s,a,ds,c2_,.false.,kcur,u1_lo=lo1)
          endif
        endif
        nr_=0;stf_=1;mf_=ieee_value(0.0_wp,ieee_quiet_nan)
        if(c2_==0)then
          call stratified_rate_candidate(this,w_(4),sv_(1)*w_(5),sv_(2)*w_(6),this%cfg%thetav(i),form,as_,mf_,nr_,stf_)
          if(allocated(drp_diag))then
            drp_diag(i,3:6)=[sv_(1)*w_(5),sv_(2)*w_(6),as_,mf_];drp_nroots(i)=nr_
          endif
        endif
        if(rates_on.and.kcur/=this%cfg%closure_pipe)then
          ! a cell in the drift closure: the flow-rate candidate decides (the state basis would reinterpret the
          ! drift holdup as a stratified level); a cell in the stratified closure keeps the state decision above,
          ! which is the same test because its state is its own flow-rate equilibrium
          ids(i)=this%cfg%closure_pipe_drift
          if(nr_>0.and.(stf_==0.and.mf_<0.0_wp.or.stf_==2))ids(i)=this%cfg%closure_pipe
        endif
      endif
      if(allocated(dyn_closure))then
        if(ids(i)/=dyn_closure(i))nchanged=nchanged+1
      endif
    enddo
  end subroutine dynamic_regime_probe

  subroutine stratified_rate_candidate(this,p,gl,gg,theta,form,alpha_s,margin,nroots,st)
    !! Round 27.8 (burr_probe_basis='FLOW_RATES'): the stratified candidate that carries the phase mass fluxes gl, gg
    !! (nondimensional; those of the state under the closure it currently uses) at its pressure p (nondimensional):
    !! the root alpha_s of G_l(alpha) = gl for U(alpha) = ((1-alpha) rho_l(p), alpha rho_g(p), gl + gg) recovered with
    !! the stratified closure 1 (local momentum equilibrium). This is the equilibrium liquid level of the Taitel-Dukler
    !! flow map at these flow rates; for a state already in the stratified closure it is the state itself, so the
    !! decision equals the round 16 state basis there. margin (m2/s2) and st are those of stratified_stability_margin
    !! (form as in dynamic_regime_probe). nroots = sign changes of G_l(alpha) - gl on a fixed scan grid; with several,
    !! the root with the largest alpha (thinnest liquid layer) is refined. nroots = 0 or st = 1: no candidate.
    !! Nothing is clipped; the state of the cell is not modified.
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::p,gl,gg,theta
    integer,intent(in)::form
    real(wp),intent(out)::alpha_s,margin
    integer,intent(out)::nroots,st
    integer,parameter::NGR=24
    real(wp),parameter::agr(NGR)=[1.0e-4_wp,0.02_wp,0.05_wp,0.1_wp,0.2_wp,0.3_wp,0.4_wp,0.5_wp,0.6_wp,0.7_wp, &
      0.8_wp,0.9_wp,0.95_wp,0.98_wp,0.99_wp,0.995_wp,0.998_wp,0.999_wp,0.9995_wp,0.9998_wp,0.9999_wp,0.99999_wp, &
      0.999999_wp,0.9999999_wp]
    real(wp)::fg(NGR),rl,rg,a0,a1,f0,f1,am,fm,v(6),f_(3),s_(3),aa_(3,3),dd_(3,3)
    integer::k,kb,it,side,code
    alpha_s=ieee_value(0.0_wp,ieee_quiet_nan);margin=alpha_s;nroots=0;st=1
    rl=this%cfg%nrho_l0+(p-this%cfg%nP_l0)/this%cfg%nCl**2;rg=p/this%cfg%nCg**2
    if(.not.(rl>0.0_wp.and.rg>0.0_wp.and.ieee_is_finite(gl).and.ieee_is_finite(gg)))return
    do k=1,NGR
      fg(k)=resid(agr(k))
    enddo
    kb=0
    do k=1,NGR-1
      if(ieee_is_finite(fg(k)).and.ieee_is_finite(fg(k+1)))then
        if(fg(k)==0.0_wp.or.fg(k)*fg(k+1)<0.0_wp)then
          nroots=nroots+1;kb=k
        endif
      endif
    enddo
    if(kb==0)return
    a0=agr(kb);a1=agr(kb+1);f0=fg(kb);f1=fg(kb+1);side=0;am=a0;fm=f0
    if(f0/=0.0_wp)then
      do it=1,200
        ! Illinois regula falsi inside the bracket; bisection when the secant leaves it or a residual fails
        am=(a0*f1-a1*f0)/(f1-f0)
        if(.not.(am>a0.and.am<a1))am=0.5_wp*(a0+a1)
        fm=resid(am)
        if(.not.ieee_is_finite(fm))then
          am=0.5_wp*(a0+a1);fm=resid(am)
          if(.not.ieee_is_finite(fm))return
        endif
        if(fm==0.0_wp)exit
        if(fm*f1>0.0_wp)then
          a1=am;f1=fm
          if(side==-1)f0=0.5_wp*f0
          side=-1
        else
          a0=am;f0=fm
          if(side==1)f1=0.5_wp*f1
          side=1
        endif
        if(a1-a0<=1.0e-14_wp)exit
      enddo
    endif
    call this%point_state([(1.0_wp-am)*rl,am*rg,gl+gg],theta,v,f_,s_,aa_,dd_,code,.false.,1)
    if(code/=0)return
    alpha_s=am
    margin=stratified_stability_margin(v(1),v(6)*this%cfg%omega_u,v(2)*this%cfg%omega_rho,v(3)*this%cfg%omega_rho, &
      theta,this%cfg%D_H,this%cfg%G,form,st)
  contains
    real(wp) function resid(a)
      real(wp),intent(in)::a
      real(wp)::w(6),ff(3),ss(3),aa(3,3),dd(3,3)
      integer::c
      call this%point_state([(1.0_wp-a)*rl,a*rg,gl+gg],theta,w,ff,ss,aa,dd,c,.false.,1)
      if(c/=0)then
        resid=ieee_value(0.0_wp,ieee_quiet_nan)
      else
        resid=(1.0_wp-a)*rl*w(5)-gl
      endif
    end function resid
  end subroutine stratified_rate_candidate

  subroutine point_state(this,U,theta,v,F,S,A,dS,status,need_jac,closure_id,u1_lo)
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(3),theta
    ! Round 12 (u1_storage='DELTA'): low-order word of U(1); used ONLY in the pressure
    ! recovery (the single place where U1 is cancelled against rho_l0). Absent: unchanged.
    real(wp),intent(in),optional::u1_lo
    real(wp),intent(out)::v(6),F(3),S(3),A(3,3),dS(3,3)
    integer,intent(out)::status
    logical,intent(in),optional::need_jac
    integer,intent(in),optional::closure_id
    real(wp)::alpha,rl,rg,p,ul,ug,rhom,j,mu,re,ff,fr,fe,pip,grav,drag
    real(wp)::da(3),dp(3),dul(3),dug(3),dj(3),dr(3),dre(3),dm(3),den,hold,jrec
    integer::cid,idx,code
    logical::want,liquid_cell,fac
    v=ieee_value(0.0_wp,ieee_quiet_nan);F=v(:3);S=F;A=0;dS=0
    status=1;want=.true.;if(present(need_jac))want=need_jac
    cid=cell_closure(this,theta)
    if(present(closure_id))cid=closure_id
    if(cid==CLOSURE_LIQUID)then
      ! Round 17: single-phase liquid cell behind the tracked front. U2 is identically zero; the
      ! primitive variables are the exact U2 = 0 branch of compute_primitive_variables.
      if(U(2)/=0.0_wp)then
        status=18;return
      endif
      cid=1;liquid_cell=.true.
    else
      liquid_cell=.false.
    endif
    call compute_primitive_variables(U(1),U(2),U(3),theta,this%cfg%nCg,this%cfg%nCl, &
       this%cfg%nrho_l0,this%cfg%nP_l0,this%cfg%D_H,this%cfg%AREA,this%cfg%eps,this%cfg%G, &
       this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%njl,this%cfg%omega_u,this%cfg%omega_rho, &
       this%cfg%tol,this%cfg%tola,this%maxit_root,alpha,rl,rg,p,ul,ug,idx,status=code,closure_id=cid,u1_lo=u1_lo, &
       holdup=hold,jmix=jrec)
    if(code/=0)then
      status=10+code;return
    endif
    v=[alpha,rl,rg,p,ul,ug]
    pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
    F=[U(1)*ul,U(2)*ug,U(1)*ul**2+U(2)*ug**2+pip*p]
    rhom=U(1)+U(2);j=(1-alpha)*ul+alpha*ug
    mu=this%cfg%mu_l*(1-alpha)+this%cfg%mu_g*alpha
    ! Round 27.3 (gas_limit_recovery='FACTORED'): holdup e = U1/rho_l instead of 1 - alpha (exact near the gas limit)
    fac=((cid==2.and.U(2)>0.0_wp).or.cid==BENDIKSEN_MIRROR).and..not.liquid_cell.and.drift_factored_active()
    if(fac)then
      j=jrec;mu=this%cfg%mu_l*hold+this%cfg%mu_g*alpha
    endif
    re=rhom*this%cfg%omega_rho*abs(j)*this%cfg%omega_u*this%cfg%D_H/mu
    grav=this%cfg%G*this%cfg%Lr/this%cfg%omega_u**2
    drag=2*this%cfg%Lr/this%cfg%D_H
    S=0
    if(re<2000.0_wp)then
      ! Analytic laminar extension through zero velocity, with finite derivative.
      S(3)=-rhom*grav*sin(theta)-32*this%cfg%Lr*mu*j/(this%cfg%omega_rho*this%cfg%omega_u*this%cfg%D_H**2)
    else
      ff=ffan(this%cfg%eps/this%cfg%D_H,re,code)
      if(code/=0)then
        status=20+code;return
      endif
      S(3)=-rhom*grav*sin(theta)-drag*rhom*ff*j*abs(j)
    endif
    if(want.and.liquid_cell)then
      ! F = (U3, 0, U3^2/U1 + pi_P p(U1)), dp/dU1 = c_l^2: acoustic pair u -+ c, no gas equation
      A=0;A(1,3)=1.0_wp;A(3,1)=pip*this%cfg%nCl**2-ul**2;A(3,3)=2*ul
      dj=[-ul/U(1),0.0_wp,1.0_wp/U(1)];dr=[1.0_wp,0.0_wp,0.0_wp];dm=0.0_wp
    else if(want.and.fac)then
      ! Round 27.3: dF/dU and the gradients of the velocities from the factored relation; no division by a phase mass
      A=DFduj(alpha,rl,rg,ul,ug,this%cfg%nCl,this%cfg%nCg,theta,this%cfg%D_H,this%cfg%AREA, &
           this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
           this%cfg%omega_rho,this%cfg%omega_P,this%cfg%tol,status=code,closure_id=cid,holdup=hold, &
           dul_dU=dul,dug_dU=dug,dj_dU=dj)
      if(code/=0)then
        status=30+code;return
      endif
      den=rl*alpha/this%cfg%nCg**2+rg*hold/this%cfg%nCl**2
      da=[-alpha/this%cfg%nCg**2,hold/this%cfg%nCl**2,0.0_wp]/den
      dr=[1.0_wp,1.0_wp,0.0_wp];dm=(this%cfg%mu_g-this%cfg%mu_l)*da
    else if(want)then
      A=DFduj(alpha,rl,rg,ul,ug,this%cfg%nCl,this%cfg%nCg,theta,this%cfg%D_H,this%cfg%AREA, &
           this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
           this%cfg%omega_rho,this%cfg%omega_P,this%cfg%tol,status=code,closure_id=cid)
      if(code/=0)then
        status=30+code;return
      endif
      den=rl*alpha/this%cfg%nCg**2+rg*(1-alpha)/this%cfg%nCl**2
      da=[-alpha/this%cfg%nCg**2,(1-alpha)/this%cfg%nCl**2,0.0_wp]/den
      dp=[rg,rl,0.0_wp]/den
      dul=A(1,:);dul(1)=dul(1)-ul;dul=dul/U(1)
      dug=A(2,:);dug(2)=dug(2)-ug;dug=dug/U(2)
      dj=(ug-ul)*da+(1-alpha)*dul+alpha*dug
      dr=[1.0_wp,1.0_wp,0.0_wp];dm=(this%cfg%mu_g-this%cfg%mu_l)*da
    endif
    if(want)then
      if(re<2000.0_wp)then
        dS(3,:)=-grav*sin(theta)*dr-32*this%cfg%Lr/(this%cfg%omega_rho*this%cfg%omega_u*this%cfg%D_H**2)*(mu*dj+j*dm)
      else
        call Dffan(re,this%cfg%eps/this%cfg%D_H,fr,fe,code)
        if(code/=0)then
          status=40+code;return
        endif
        dre=re*(dr/rhom+dj/j-dm/mu)
        dS(3,:)=-grav*sin(theta)*dr-drag*(ff*j*abs(j)*dr+rhom*fr*j*abs(j)*dre+2*rhom*ff*abs(j)*dj)
      endif
    endif
    if(.not.all(ieee_is_finite(F)).or..not.all(ieee_is_finite(S)))return
    status=0
  end subroutine

  subroutine skh_record(cfg,cid,th,v)
    !! Round 27.6 (diagnostic): classify a junction wave-curve state whose spectrum is complex (code -7) with the
    !! interfacial-stability criteria of the stratified closure and append it to stratified_stability_events.csv.
    use module_closure_law,only:stratified_kh_margins
    type(sim_config_t),intent(in)::cfg
    integer,intent(in)::cid
    real(wp),intent(in)::th,v(6)
    real(wp)::res(8)
    integer::k,code
    res=ieee_value(0.0_wp,ieee_quiet_nan);code=1;k=0
    if(cid==1)call stratified_kh_margins(v(1),v(2)*cfg%omega_rho,v(3)*cfg%omega_rho,v(5)*cfg%omega_u, &
      v(6)*cfg%omega_u,th,cfg%D_H,cfg%AREA,cfg%eps,cfg%G,cfg%mu_l,cfg%mu_g,res,code)
    if(code==0)then
      if(res(1)<=0.0_wp.or.res(3)>=1.0_wp)then
        k=1
      else if(res(8)>2000.0_wp.and.res(8)<ui_re_upper())then
        k=2
      else
        k=3
      endif
    endif
    skh_cnt(k)=skh_cnt(k)+1
    if(skh_open.and.sum(skh_cnt)<=20000)write(skh_unit,'(es24.16,a,i0,12(a,es24.16),a,i0)') skh_t,',',cid,',',v(1), &
      ',',v(4)*cfg%omega_P,',',v(5)*cfg%omega_u,',',v(6)*cfg%omega_u,',',res(8),',',res(4),',',res(1),',',res(2), &
      ',',res(3),',',res(5),',',res(6),',',res(7),',',k
  end subroutine skh_record

  subroutine face_pair(this,UL,UR,thetaL,thetaR,FM,FP,status,JL,JR,KL,KR,speed,fd_one_sided,blocking_active,junction_trace,dissipation_matrix,used_dissipation,left_cell, &
      junction_seal_info,u1_lo_pair,regime_probe,force_ids,u1_donor)
    use module_lapack_small,only:dgeev_3x3
    use module_matrix_roe,only:calculate_roe_matrix
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::UL(3),UR(3),thetaL,thetaR
    real(wp),intent(out)::FM(3),FP(3)
    integer,intent(out)::status
    integer,intent(out),optional::fd_one_sided
    integer,intent(in),optional::left_cell
    logical,intent(out),optional::blocking_active
    real(wp),intent(out),optional::junction_trace(6)
    real(wp),intent(out),optional::junction_seal_info(3)
    real(wp),intent(in),optional::dissipation_matrix(3,3)
    real(wp),intent(out),optional::used_dissipation(3,3)
    real(wp),intent(out),optional::JL(3,3),JR(3,3),KL(3,3),KR(3,3),speed
    ! Round 12 (u1_storage='DELTA'): low-order words of UL(1) and UR(1). They enter the
    ! pressure of the two BASE states and the liquid-mass increment of the dissipation term.
    real(wp),intent(in),optional::u1_lo_pair(2)
    ! round 27.3 (MUSCL faces, liquid_flux_positivity='BOUND'): cell averages of the liquid mass of the two cells
    real(wp),intent(in),optional::u1_donor(2)
    ! Diagnostic (round 13, write-only callers): when present, only the regime indicators of the
    ! stratified closure at UL and UR are returned (t1s_regime; NaN where it does not apply)
    ! and no flux is computed.
    real(wp),intent(out),optional::regime_probe(5,2)
    ! Round 17: closures of the two states when they are not the closures of the two cells:
    ! the liquid part of the cell that holds the front against a liquid cell or against the riser.
    integer,intent(in),optional::force_ids(2)
    real(wp)::vl(6),vr(6),fl(3),fr(3),sl(3),sr(3),al(3,3),ar(3,3),ds(3,3),ab(3,3),aa(3,3),amax
    real(wp)::up(3),um(3),fm1(3),fp1(3),fm2(3),fp2(3),h,lj(3,3),rj(3,3),lk(3,3),rk(3,3)
    integer::code,k,cp,cm,n_one_sided,id_left,id_right
    ! Round 27.7: closure that maps the pipe trace of the legacy (non-T1) junction. FIXED: closure_pipe as
    ! before; DYNAMIC_BURR: the regime of the left cell (the face operator already uses id_left).
    integer::pipe_trace_cid
    logical::jac,match,blocking_mode,base_blocked,t1
    real(wp)::base_seal(3),base_trace(6),override_speed,eig_real(3),eig_imag(3),eig_vec(3,3)
    ! Implicit Jacobian of the seal face (junction_seal_jacobian='IMPLICIT'): requested
    ! only for the BASE evaluation; zsol/qsol = last converged inner solve (the state
    ! whose traces give the returned flux); nz_last/nz_frozen hold the curve steps fixed
    ! while the explicit maps are differentiated.
    logical::sjac_req
    real(wp)::sjac(3,6),zsol,qsol(2)
    integer::sjac_stat,nz_last,nz_frozen
    ! Round 12 (u1_storage='DELTA'): the last state produced by the acoustic curve (U_M on the
    ! riser side) and the exact low-order word of its U1; t1s_curvez starts from its pressure.
    real(wp)::aux_u(3),aux_lo
    logical::aux_set
    ! Round 13 (newton_jacobian='COUPLED'): jump vector of the last dissipation term formed
    ! by basic (mapped - x, with the DELTA low words) and its copy for the base states.
    real(wp)::du_last(3),du_base(3)
    ! Round 18 (gas_flux_positivity): Roe weight, Roe and upwind gas fluxes, bound and beta of the
    ! last flux formed by basic, and their copies for the base states.
    real(wp)::gp_last(10),gp_base(10),gfl2,gfr2
    ! Round 27.3 (liquid_flux_positivity='BOUND'): Roe weight, branch and bound speed of the liquid flux of the last
    ! evaluation of basic, and their copy for the base states
    real(wp)::lp_last(3),lp_base(3)
    ! Round 27.3 (reverse transmission): closure of the pipe trace and whether the pipe state is single-phase liquid
    logical::rev_lliq
    integer::rev_idl
    if(present(used_dissipation))used_dissipation=ieee_value(0.0_wp,ieee_quiet_nan)
    if(present(dissipation_matrix))then
      ! The caller may freeze numerical viscosity at the beginning of a time
      ! step. This SAME matrix is then used in every base/FD/residual call;
      ! only freezing the Jacobian would leave a different nonlinear equation.
      status=72
      if(.not.all(ieee_is_finite(dissipation_matrix)))return
      call dgeev_3x3(dissipation_matrix,eig_real,eig_imag,eig_vec,code)
      if(code/=0)return
      override_speed=maxval(hypot(eig_real,eig_imag))
    endif
    n_one_sided=0;aux_set=.false.;aux_u=0.0_wp;aux_lo=0.0_wp
    if(present(fd_one_sided))fd_one_sided=0
    jac=present(JL).or.present(JR).or.present(KL).or.present(KR)
    blocking_mode=trim(this%cfg%junction_model)=='BLOCKING'
    t1=trim(this%cfg%junction_transmission)=='T1'
    id_left=cell_closure(this,thetaL);id_right=cell_closure(this,thetaR)
    match=thetaL<0.and.thetaR>=0
    if(present(left_cell).and.this%cfg%N_pipe>0)then
      id_left=cell_closure(this,thetaL,left_cell)
      id_right=cell_closure(this,thetaR,left_cell+1)
      if(thetaL==0.0_wp.and.thetaR>=0.0_wp)match=left_cell==this%cfg%num_dummy_cells+this%cfg%N_pipe
    endif
    ! Both traces share this cfg: area, EOS, material properties and wall law
    ! are global scalars, not section-specific fields. With identical closure
    ! and inclination the physical face operator is identical. Cell widths
    ! belong to residual integration and must not create a point junction.
    ! Exact equality is intentional: a geometric bend is never rounded away.
    match=match.and.(id_left/=id_right.or.thetaL/=thetaR)
    match=match.and.(trim(this%cfg%junction_model)=='MATCHED'.or.blocking_mode)
    if(present(force_ids))then
      id_left=force_ids(1);id_right=force_ids(2)
      ! liquid | liquid is an ordinary face; liquid | riser closure stays the junction face
      if(id_right==CLOSURE_LIQUID)match=.false.
    endif
    if(jt_cid>0.and.present(left_cell).and.this%cfg%N_pipe>0)then
      ! Round 27.7: closure of the pipe-side trace of the junction (junction_trace_regime='BURR_TD')
      if(left_cell==this%cfg%num_dummy_cells+this%cfg%N_pipe.and.id_left/=CLOSURE_LIQUID)id_left=jt_cid
    endif
    pipe_trace_cid=this%cfg%closure_pipe
    if(allocated(dyn_closure).and.id_left/=CLOSURE_LIQUID.and.present(left_cell))pipe_trace_cid=id_left
    if(present(regime_probe))then
      FM=0.0_wp;FP=0.0_wp;status=0
      regime_probe=ieee_value(0.0_wp,ieee_quiet_nan)
      call t1s_regime(UL,thetaL,id_left,regime_probe(:,1),code)
      if(code/=0)regime_probe(:,1)=ieee_value(0.0_wp,ieee_quiet_nan)
      call t1s_regime(UR,thetaR,id_right,regime_probe(:,2),code)
      if(code/=0)regime_probe(:,2)=ieee_value(0.0_wp,ieee_quiet_nan)
      return
    endif
    if(present(blocking_active))blocking_active=.false.
    if(present(junction_trace))junction_trace=ieee_value(0.0_wp,ieee_quiet_nan)
    base_seal=ieee_value(0.0_wp,ieee_quiet_nan)
    if(present(junction_seal_info))junction_seal_info=base_seal
    nz_frozen=0;nz_last=0;zsol=0;qsol=0;sjac=ieee_value(0.0_wp,ieee_quiet_nan);sjac_stat=-1
    sjac_req=jac.and.match.and.t1.and.trim(this%cfg%junction_seal)/='OFF'.and. &
      trim(this%cfg%junction_seal_jacobian)=='IMPLICIT'
    du_last=0.0_wp;gp_last=0.0_wp;gp_last(1)=1.0_wp;lp_last=[1.0_wp,0.0_wp,0.0_wp]
    call basic(UL,UR,FM,FP,status,al,ar,ab,amax,base_blocked,base_trace,base_seal)
    sjac_req=.false.
    du_base=du_last;gp_base=gp_last;gfl2=fl(2);gfr2=fr(2);lp_base=lp_last
    if(gaspos_mode>0.and.status==0.and.gp_base(1)<1.0_wp.and..not.present(used_dissipation))then
      gaspos_count=gaspos_count+1
      gaspos_dflux=gaspos_dflux+(1.0_wp-gp_base(1))*abs(gp_base(2)-gp_base(3))
      if(gp_base(1)<gaspos_min_psi)then
        gaspos_min_psi=gp_base(1);gaspos_face=0
        if(present(left_cell))gaspos_face=left_cell
        gaspos_info=[UL(2),UR(2),gp_base(2),gp_base(3),gp_base(4),gp_base(5)]
      endif
    endif
    if(match.and.t1)junction_config_last=base_seal(1)
    if(present(junction_seal_info))junction_seal_info=base_seal
    if(status/=0)return
    if(present(speed))speed=amax
    if(present(used_dissipation))used_dissipation=ab
    if(present(blocking_active))blocking_active=base_blocked
    if(present(junction_trace))junction_trace=base_trace
    if(.not.jac)return
    lj=0.5_wp*(al+ab);rj=0.5_wp*(ar-ab);lk=lj;rk=rj
    if(gaspos_mode>=2.and.gp_base(1)<1.0_wp)then
      ! gas row of the limited flux: psi (Roe row) + (1-psi) (upwind row); d(psi)/dU is not carried
      lj(2,:)=gp_base(1)*lj(2,:);rj(2,:)=gp_base(1)*rj(2,:)
      if(gfl2>0.0_wp)lj(2,:)=lj(2,:)+(1.0_wp-gp_base(1))*al(2,:)
      if(gfr2<0.0_wp)rj(2,:)=rj(2,:)+(1.0_wp-gp_base(1))*ar(2,:)
      lk=lj;rk=rj
    endif
    if(gaspos_mode==2.and.gp_base(1)<1.0_wp.and.trim(this%cfg%gas_flux_jacobian)=='EXACT')then
      ! round 23: exact derivative of the active bound G = beta U2_L (upper) or -beta U2_R (lower). With the frozen
      ! dissipation, beta = max(sp, |u_g,L|, |u_g,R|) depends on U only through the velocity argument, and
      ! U2 grad u_g = (row 2 of dF/dU) - u_g e2.
      block
        real(wp)::e2(3),gl_(3),gr_(3),x2,y2,bet
        e2=[0.0_wp,1.0_wp,0.0_wp];bet=gp_base(5);x2=gp_base(8);y2=gp_base(9)
        gl_=0.0_wp;gr_=0.0_wp
        ! U2_L grad(beta) wrt UL and U2_R grad(beta) wrt UR (zero unless the velocity is the argument of beta)
        if(nint(gp_base(7))==1)gl_=sign(1.0_wp,vl(6))*(al(2,:)-vl(6)*e2)
        if(nint(gp_base(7))==2)gr_=sign(1.0_wp,vr(6))*(ar(2,:)-vr(6)*e2)
        if(nint(gp_base(6))==1)then
          lj(2,:)=bet*e2+gl_
          rj(2,:)=0.0_wp
          if(y2>0.0_wp)rj(2,:)=(x2/y2)*gr_
        else
          rj(2,:)=-bet*e2-gr_
          lj(2,:)=0.0_wp
          if(x2>0.0_wp)lj(2,:)=-(y2/x2)*gl_
        endif
        lk=lj;rk=rj
      end block
    endif
    liqpos_act_out=0
    if(liqpos_jac.and.lp_base(1)<1.0_wp.and..not.match)then
      liqpos_act_out=nint(lp_base(2));liqpos_beta_out=lp_base(3)
      ! Round 27.3: exact derivative of the active liquid bound F1 = beta U1_L (upper) or -beta U1_R (lower). With the
      ! frozen dissipation beta is the frozen wave speed (it bounds |u_l| of both states: lambda_2 lies between the
      ! phase velocities); in the rare case that a phase velocity is the argument of beta its gradient is not carried.
      lj(1,:)=0.0_wp;rj(1,:)=0.0_wp
      if(lp_base(2)>0.0_wp)then
        lj(1,1)=lp_base(3)
      else
        rj(1,1)=-lp_base(3)
      endif
      lk=lj;rk=rj
    endif
    if(match.and.t1.and.trim(this%cfg%junction_seal)/='OFF'.and.trim(this%cfg%junction_seal_jacobian)=='IMPLICIT')then
      ! dF*/dW of the converged H4/H7 equations (implicit function theorem); the SAME
      ! flux is used on both sides of the face (FM=FP). A failed or singular local
      ! linearization is reported (status 73), never replaced by another derivative.
      if(sjac_stat/=0)then
        ! 73 evaluation failure of an elementary map, 74 singular E_v, 75 not computed
        status=merge(73,merge(74,75,sjac_stat==1629),sjac_stat==1625);return
      endif
      lj=sjac(:,1:3);rj=sjac(:,4:6);lk=lj;rk=rj
    else if(trim(this%cfg%newton_jacobian)=='COUPLED'.and..not.match.and..not.present(dissipation_matrix))then
      ! Round 13: J_full = J_lag + (dR/dD)(dD/dU). lj/rj hold the frozen-dissipation part
      ! 0.5 (A +- D); the dependence of D = |A_Roe(U_L,U_R)| on the two states is added by
      ! forward differences of D alone (admissible: a phase mass only increases).
      call coupled_dissipation(code)
      if(code/=0)then
        status=76;return
      endif
      lk=lj;rk=rj
    else if((this%cfg%jac_dissipation_fd.or.match).and..not.(id_left==CLOSURE_LIQUID.and.id_right==CLOSURE_LIQUID))then
      do k=1,3
        call differentiate(1,k,lj(:,k),lk(:,k),code)
        if(code/=0)then
          status=70;return
        endif
        call differentiate(2,k,rj(:,k),rk(:,k),code)
        if(code/=0)then
          status=71;return
        endif
      enddo
    endif
    if(present(fd_one_sided))fd_one_sided=n_one_sided
    if(present(JL))JL=lj
    if(present(JR))JR=rj
    if(present(KL))KL=lk
    if(present(KR))KR=rk
  contains
    subroutine coupled_dissipation(istat)
      !! Adds -0.5 (dD/dU_k) dU to the columns of lj (left state) and rj (right state).
      !! Step: relative 1e-7 with floors; for the gas mass at least a pressure change of
      !! 1e-7 p, so that a tiny U2 (1e-22 under H7) still gives a resolvable difference.
      integer,intent(out)::istat
      real(wp)::xs(3),ys(3),f1(3),f2(3),q1(3,3),q2(3,3),dp_(3,3),w,hh,lam(3),rv(3,3),vv(6),gp(3),ga(3),col(3),hp(2)
      integer::side,kk,ic,try
      istat=0
      hp=0.0_wp
      do side=1,2
        call t1_eig(merge(UL,UR,side==1),merge(thetaL,thetaR,side==1),merge(id_left,id_right,side==1),lam,rv,vv,gp,ga,ic)
        if(ic==0.and.abs(gp(2))>0.0_wp)hp(side)=1e-7_wp*abs(vv(4))/abs(gp(2))
      enddo
      do side=1,2
        do kk=1,3
          xs=UL;ys=UR
          if(side==1)then
            hh=1e-7_wp*max(abs(UL(kk)),merge(1e-3_wp,1.0_wp,kk==1))
            if(kk==2)hh=max(1e-7_wp*abs(UL(2)),hp(1))
          else
            hh=1e-7_wp*max(abs(UR(kk)),merge(1e-3_wp,1.0_wp,kk==1))
            if(kk==2)hh=max(1e-7_wp*abs(UR(2)),hp(2))
          endif
          do try=1,2
            xs=UL;ys=UR
            if(side==1)then
              xs(kk)=UL(kk)+hh
            else
              ys(kk)=UR(kk)+hh
            endif
            call basic(xs,ys,f1,f2,ic,q1,q2,dp_,w)
            if(ic==0)exit
            if(kk==2)exit            ! the gas mass is never decreased
            hh=-hh                   ! liquid mass / momentum: the other side
          enddo
          if(ic/=0)then
            istat=ic;return
          endif
          col=-0.5_wp*matmul((dp_-ab)/hh,du_base)
          if(side==1)then
            lj(:,kk)=lj(:,kk)+col
          else
            rj(:,kk)=rj(:,kk)+col
          endif
          coupled_fd_columns=coupled_fd_columns+1
        enddo
      enddo
    end subroutine coupled_dissipation
    subroutine differentiate(side,component,dm,dp,istat)
      !! Differentiate the SAME admissible face operator. Near a model-domain
      !! boundary a centered perturbation can fail although the base is valid.
      !! Use a second-order one-sided difference then, with two admissible
      !! samples. If neither side supports that stencil, reduce h; no state,
      !! flux, pressure or phase mass is clipped to manufacture a derivative.
      integer,intent(in)::side,component
      real(wp),intent(out)::dm(3),dp(3)
      integer,intent(out)::istat
      real(wp)::xp(3),xm(3),yp(3),ym(3),fmp(3),fpp(3),fmm(3),fpm(3),fm2(3),fp2(3)
      real(wp)::qa(3,3),qb(3,3),qd(3,3),wave,step,base(3),step_min,sp_(3),sm_(3),s2_(3)
      integer::ip,im,i2,it
      logical::seal
      ! Seal extension: the face flux is piecewise smooth (H4|H7, continuous at the
      ! switch). A sample in the other configuration is treated like an inadmissible
      ! one, so the difference is one-sided ON THE BASE CONFIGURATION: a consistent
      ! element of the B-subdifferential (semismooth Newton), not a mix of both sides.
      seal=match.and.t1.and.trim(this%cfg%junction_seal)/='OFF'.and.ieee_is_finite(base_seal(1))
      base=UL
      if(side==2)base=UR
      step=this%cfg%jac_dissipation_fd_eps*max(abs(base(component)),merge(1e-5_wp,1e-2_wp,component==2))
      if(component<=2)step=min(step,0.2_wp*base(component))
      step_min=32.0_wp*epsilon(1.0_wp)*max(abs(base(component)),1e-8_wp)
      istat=1
      do it=1,10
        if(step<=step_min)return
        xp=UL;xm=UL;yp=UR;ym=UR
        if(side==1)then
          xp(component)=UL(component)+step;xm(component)=UL(component)-step
        else
          yp(component)=UR(component)+step;ym(component)=UR(component)-step
        endif
        call basic(xp,yp,fmp,fpp,ip,qa,qb,qd,wave,sinfo=sp_)
        call basic(xm,ym,fmm,fpm,im,qa,qb,qd,wave,sinfo=sm_)
        if(seal)then
          if(ip==0.and.nint(sp_(1))/=nint(base_seal(1)))ip=-1
          if(im==0.and.nint(sm_(1))/=nint(base_seal(1)))im=-1
        endif
        face_diff_last=[side,component,it,ip,im,-99]
        if(ip==0.and.im==0)then
          dm=(fmp-fmm)/(2*step);dp=(fpp-fpm)/(2*step)
          istat=0;return
        else if(ip==0)then
          if(side==1)xp(component)=UL(component)+2*step
          if(side==2)yp(component)=UR(component)+2*step
          call basic(xp,yp,fm2,fp2,i2,qa,qb,qd,wave,sinfo=s2_)
          if(seal.and.i2==0)then
            if(nint(s2_(1))/=nint(base_seal(1)))i2=-1
          endif
          face_diff_last(6)=i2
          if(i2==0)then
            dm=(-3*FM+4*fmp-fm2)/(2*step);dp=(-3*FP+4*fpp-fp2)/(2*step)
            n_one_sided=n_one_sided+1;istat=0;return
          endif
        else if(im==0)then
          if(side==1)xm(component)=UL(component)-2*step
          if(side==2)ym(component)=UR(component)-2*step
          call basic(xm,ym,fm2,fp2,i2,qa,qb,qd,wave,sinfo=s2_)
          if(seal.and.i2==0)then
            if(nint(s2_(1))/=nint(base_seal(1)))i2=-1
          endif
          face_diff_last(6)=i2
          if(i2==0)then
            dm=(3*FM-4*fmm+fm2)/(2*step);dp=(3*FP-4*fpm+fp2)/(2*step)
            n_one_sided=n_one_sided+1;istat=0;return
          endif
        endif
        step=0.5_wp*step
      enddo
    end subroutine differentiate
    subroutine t1_face(x,y,thl_,thr_,flux,istat,spd,trace)
      !! T1 junction Riemann solver (EXPERIMENTAL). Stationary zero-length layer
      !! AT the face transmitting Gl, Gg and F3 (Burr eqs.72-75, no singular
      !! source). Same structure and unknowns as the independent reference
      !! validation/diagnostics/junction_constitutive/junction_riemann_ref.f90:
      !!   U_L* on the 1-wave from U_L (pipe closure), parameter p_L*;
      !!   U_M  on the 3-wave from U_R (riser closure), parameter p_M;
      !!   U_R* on the 2-wave from U_M, parameter ln(alpha_R*);
      !!   F_L(U_L*) = F_R(U_R*).
      !! Acoustic 1- and 3-waves (weak: dp/p ~ 1e-3) are linearized along the
      !! eigenvector, parametrized by the pressure; the kinematic 2-wave, which
      !! carries the strong void-fraction change, is the RK4 integral curve in
      !! ln(alpha) (alpha stays positive). Newton with difference Jacobian and
      !! damping; wave configuration (H4) checked at the solution.
      !! Status 1610 complex spectrum, 1611 wave configuration violated,
      !! 1612 singular Newton matrix, 1613 no admissible damped step,
      !! 1614 no convergence, 1615 eigen/evaluation failure,
      !! 1616 alpha_R* -> 0 (closed limit required; never projected).
      real(wp),intent(in)::x(3),y(3),thl_,thr_
      real(wp),intent(out)::flux(3),spd
      integer,intent(out)::istat
      real(wp),intent(out),optional::trace(6)
      real(wp)::lamx(3),rx(3,3),lamy(3),ry(3,3),gpx(3),gax(3),gpy(3),gay(3),vx(6),vy(6)
      real(wp)::s(3),sn(3),res(3),rn(3),jm(3,3),jinv(3,3),det,ds(3),scl(3),h,lam,ust(3,3),fl_(3)
      real(wp)::vls(6),vrs(6),lm1(3),lm2(3),lm3(3),rr(3,3),pipl,dqx,dqy,rprev,rnow
      integer::it,k,code,j
      flux=ieee_value(0.0_wp,ieee_quiet_nan);spd=flux(1);istat=1615
      pipl=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
      call t1_eig(x,thl_,id_left,lamx,rx,vx,gpx,gax,code)
      if(code/=0)then
        istat=merge(1610,1615,code==-7);return
      endif
      call t1_eig(y,thr_,id_right,lamy,ry,vy,gpy,gay,code)
      if(code/=0)then
        istat=merge(1610,1615,code==-7);return
      endif
      spd=max(maxval(abs(lamx)),maxval(abs(lamy)))
      dqx=dot_product(gpx,rx(:,1));dqy=dot_product(gpy,ry(:,3))
      if(.not.(abs(dqx)>0.0_wp.and.abs(dqy)>0.0_wp))then
        istat=1615;return
      endif
      call t1_flux(x,thl_,id_left,fl_,vls,code)
      if(code/=0)return
      s=[vx(4),log(vy(1)),vy(4)]
      scl=[max(abs(fl_(1)),1e-8_wp),max(abs(fl_(2)),abs(fl_(1))*1e-6_wp,1e-14_wp),pipl*vx(4)]
      call t1_res(x,y,thl_,thr_,rx(:,1),dqx,ry(:,3),dqy,vx(4),vy(4),s,res,ust,code)
      if(code/=0)return
      rprev=huge(1.0_wp)
      do it=1,40
        ! Converge to round-off: the face flux must not carry inner-iteration
        ! noise into the global residual (tol_res=1e-10). Accept 1e-14, or a
        ! stagnated iterate (reduction < 2x) once below 1e-13 (a 1e-11 floor left
        ! ~3e-10 in the global residual: SS3 T1 MAX_NEWTON at 10.56 s).
        rnow=maxval(abs(res)/scl)
        if(rnow<1e-14_wp.or.(rnow<1e-13_wp.and.rnow>0.5_wp*rprev))then
          call t1_eig(ust(:,1),thl_,id_left,lm1,rr,vls,gpx,gax,code)
          if(code==0)call t1_eig(ust(:,2),thr_,id_right,lm2,rr,vrs,gpy,gay,code)
          if(code==0)call t1_eig(ust(:,3),thr_,id_right,lm3,rr,vy,gpy,gay,code)
          if(code/=0)then
            istat=1615;return
          endif
          if(.not.(lm1(1)<0.0_wp.and.lm2(2)>0.0_wp.and.lm3(3)>0.0_wp))then
            istat=1611;return
          endif
          call t1_flux(ust(:,1),thl_,id_left,flux,vls,code)
          if(code/=0)then
            istat=1615;return
          endif
          istat=0
          if(present(trace))trace=[vls(4),flux(1),flux(2),vls(1),vrs(1),vrs(4)]
          return
        endif
        do j=1,3
          sn=s;h=1e-7_wp*max(abs(s(j)),1.0_wp);sn(j)=s(j)+h
          call t1_res(x,y,thl_,thr_,rx(:,1),dqx,ry(:,3),dqy,vx(4),vy(4),sn,rn,ust,code)
          if(code/=0)then
            sn(j)=s(j)-h
            call t1_res(x,y,thl_,thr_,rx(:,1),dqx,ry(:,3),dqy,vx(4),vy(4),sn,rn,ust,code)
            if(code/=0)then
              istat=1615;return
            endif
            jm(:,j)=(res-rn)/h
          else
            jm(:,j)=(rn-res)/h
          endif
        enddo
        det=jm(1,1)*(jm(2,2)*jm(3,3)-jm(2,3)*jm(3,2))-jm(1,2)*(jm(2,1)*jm(3,3)-jm(2,3)*jm(3,1)) &
           +jm(1,3)*(jm(2,1)*jm(3,2)-jm(2,2)*jm(3,1))
        if(.not.ieee_is_finite(det).or.det==0.0_wp)then
          istat=1612;return
        endif
        jinv(1,1)=jm(2,2)*jm(3,3)-jm(2,3)*jm(3,2);jinv(1,2)=jm(1,3)*jm(3,2)-jm(1,2)*jm(3,3)
        jinv(1,3)=jm(1,2)*jm(2,3)-jm(1,3)*jm(2,2);jinv(2,1)=jm(2,3)*jm(3,1)-jm(2,1)*jm(3,3)
        jinv(2,2)=jm(1,1)*jm(3,3)-jm(1,3)*jm(3,1);jinv(2,3)=jm(1,3)*jm(2,1)-jm(1,1)*jm(2,3)
        jinv(3,1)=jm(2,1)*jm(3,2)-jm(2,2)*jm(3,1);jinv(3,2)=jm(1,2)*jm(3,1)-jm(1,1)*jm(3,2)
        jinv(3,3)=jm(1,1)*jm(2,2)-jm(1,2)*jm(2,1)
        ds=-matmul(jinv/det,res)
        ds(2)=max(min(ds(2),3.0_wp),-3.0_wp)
        lam=1.0_wp
        do k=1,30
          sn=s+lam*ds
          if(sn(2)<log(1e-14_wp))then
            istat=1616;return
          endif
          call t1_res(x,y,thl_,thr_,rx(:,1),dqx,ry(:,3),dqy,vx(4),vy(4),sn,rn,ust,code)
          if(code==0)then
            if(maxval(abs(rn)/scl)<maxval(abs(res)/scl).or.k==30)exit
          endif
          lam=0.5_wp*lam
        enddo
        if(code/=0)then
          istat=1613;return
        endif
        rprev=rnow
        s=sn;res=rn
      enddo
      istat=1614
    end subroutine t1_face
    subroutine t1s_face(x,y,thl_,thr_,flux,istat,spd,trace,info)
      !! T1 junction with the SEAL LIMIT (EXPERIMENTAL, junction_seal='LIQUID_BRIDGE').
      !! Waves: pipe 1-wave and riser 3-wave linearized along r(U_cell) in p (weak);
      !! riser kinematic 2-wave in z = sqrt(alpha) on (U1,U3), U2 rebuilt exactly from
      !! the EOS (rho_l = U1/(1-alpha) -> p, U2 = alpha p/Cg^2), so every stage has
      !! U2 > 0 and the endpoint alpha=0 needs no closure call (dU/dz = 2z dU/dalpha,
      !! dU/dalpha finite as alpha->0+: lambda2 -> Vgj(0), see the P0.2 derivation).
      !! Stage G0: H4 with alpha_R*=0; g0 = Fg(U_L*), the pipe gas flux at the face.
      !!  g0 >  0: H4 (gas passes): root of g(z)=Fg(U_L*)-Fg(U_R*) bracketed in
      !!           (0, z_hi] (g(0)=g0>0), Illinois iterations with inner (p_L*,p_M) solves.
      !!  g0 <= 0: H7 liquid bridge: U_L1 = 1-curve(U_L;p_L1); pipe accumulation front
      !!           U_L1 -> U* (pure liquid) with speed s = u_g(U_L1) (gas Rankine-Hugoniot,
      !!           U2*=0); U* = alpha=0 endpoint of the riser 2-curve from U_M(p_M);
      !!           s[U1]=[F1], s[U3]=[F3]. Admissible only if s <= 0 (front in the pipe)
      !!           and lambda2(U_L1) > s (gas enters the front). Flux F(U*) = (U3*,0,F3*).
      !! At g0 = 0 both configurations give the same flux (s = 0, U_L1 = U_L*).
      !! info = [configuration 4|7, s, g0]. Status 1620 complex spectrum, 1621 wave
      !! configuration violated, 1622 singular inner matrix, 1623 no admissible damped
      !! step, 1624 no convergence, 1625 evaluation failure, 1626 H7 with s>0
      !! (inconsistent), 1627 H4 root not bracketed. No fallback to T1/T2.
      real(wp),intent(in)::x(3),y(3),thl_,thr_
      real(wp),intent(out)::flux(3),spd
      integer,intent(out)::istat
      real(wp),intent(out),optional::trace(6),info(3)
      real(wp)::lamx(3),rx(3,3),lamy(3),ry(3,3),gpx(3),gax(3),gpy(3),gay(3),vx(6),vy(6)
      real(wp)::q(2),qs(2),o(12),ust(3,3),g0,zlo,zhi,glo,ghi,zm,gm,sfront,l1(3),l2(3),l3(3),rr(3,3),v1(6),v2(6),v3(6)
      real(wp)::fstar(3),vstar(6),sclg,qg0(2),za,ga,vh4(3)
      integer::code,k,side
      flux=ieee_value(0.0_wp,ieee_quiet_nan);spd=flux(1);istat=1625
      if(present(info))info=flux
      junction_seal_front=flux(1)
      junction_seal_lax_last=flux
      junction_rstar_last=0.0_wp
      if(id_left==CLOSURE_LIQUID)then
        ! round 17: the pipe side of the face is single-phase liquid (a liquid cell, or the liquid
        ! part of the cell that holds the tracked front)
        call t1s_liquid_left(x,y,thl_,thr_,flux,istat,spd,trace,info);return
      endif
      call t1_eig(x,thl_,id_left,lamx,rx,vx,gpx,gax,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      call t1_eig(y,thr_,id_right,lamy,ry,vy,gpy,gay,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      spd=max(maxval(abs(lamx)),maxval(abs(lamy)))
      ! Search for a sign change of g(z) = Fg(U_L*) - Fg(U_R*(z)), z = sqrt(alpha_R*):
      ! first at the riser cell value z_c; upwards if g(z_c) >= 0 (gas passes, the
      ! closed limit is never needed); downwards by factors of 4 (at most 6 times)
      ! if g(z_c) < 0; only then the closed limit z = 0 (stage G0) decides by the
      ! SIGN of g0. Every evaluation is a converged inner solve; failures are reported.
      ! g(z) = Fg(U_L*) - Fg(U_R*(z)), z = sqrt(alpha_R*). Decision by signs only:
      !  g(z_c) >= 0 at the riser cell value: the root lies above (gas passes);
      !  g(z_c) <  0: the closed limit z=0 (stage G0) decides by the sign of g0
      !   (g0<=0: H7; g0>0: root in (0,z_c)). If the kinematic curve to alpha=0
      !   leaves the closure domain, z is reduced by factors of 4 instead.
      ! Roots are computed by Newton on (p_L*,z,p_M) from a bracket-informed start,
      ! with the bracketed Illinois search as fallback. Every evaluation is a
      ! converged inner solve; failures are reported, never replaced.
      q=[vx(4),vy(4)];qg0=q
      if(junction_seal_gscan_on)then
        if(all(junction_seal_gscan_qstart>0.0_wp))q=junction_seal_gscan_qstart
        do k=0,200
          junction_seal_res_fail=0
          call t1s_solve2r(junction_seal_gscan_z(1)+real(k,wp)/200.0_wp*(junction_seal_gscan_z(2)-junction_seal_gscan_z(1)), &
            q,q,x,y,thl_,thr_,qs,o,ust,code)
          junction_seal_gscan(2,k)=real(code,wp)
          junction_seal_gscan(3:5,k)=junction_seal_res_fail
          junction_seal_gscan(1,k)=ieee_value(0.0_wp,ieee_quiet_nan)
          if(code==0)junction_seal_gscan(1,k)=o(2)-o(5)
        enddo
        q=[vx(4),vy(4)]   ! the face's own search starts exactly as without sampling
      endif
      zhi=min(sqrt(max(vy(1),1e-30_wp)),0.999_wp)
      call t1s_solve2r(zhi,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
      if(istat/=0.and.zhi<1e-3_wp.and.trim(this%cfg%junction_h4_start)=='EXPAND')then
        ! round 18: evanescent gas in the riser cell (alpha < 1e-6): the inner problem at its own z
        ! is ill-conditioned. The same search starts from the first solvable larger z.
        code=istat
        do k=0,5
          zhi=min(1e-3_wp*4.0_wp**k,0.9_wp)
          q=qg0
          call t1s_solve2r(zhi,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
          if(istat==0)exit
        enddo
        if(istat/=0)istat=code
        junction_h4_expand_count=junction_h4_expand_count+1
      endif
      if(istat/=0.and.curve_int_on)then
        ! Round 27.5 (junction_t1_acoustic_curve='INTEGRAL'): the integral curve of the pipe 1-wave can leave the
        ! hyperbolic domain of the stratified closure (complex spectrum along the wave, code -7) at the riser-cell z
        ! although the closed limit z = 0 is solvable (T3C05, t = 40.879 s: z = 0.60-0.65 unsolvable, z = 0 ... 0.55
        ! solvable with g < 0). The configuration is then decided by stage G0 exactly as when g(z_c) < 0: g0 <= 0 gives
        ! the bridge (H7 / H7R), which does not use z_c; g0 > 0 keeps the failure (a bracket would need g(z_c)).
        q=qg0
        call t1s_solve2r(0.0_wp,q,q,x,y,thl_,thr_,qs,o,ust,code)
        if(code==0)then
          g0=o(2);qg0=qs
          if(g0<0.0_wp.and.trim(this%cfg%junction_seal)/='H4_ONLY'.and. &
             abs(g0)>this%cfg%junction_seal_face_tol*max(abs(o(1)),abs(g0)))then
            if(present(info))info=[4.0_wp,0.0_wp,g0]
            curve_int_g0_rescues=curve_int_g0_rescues+1
            q=qg0;istat=0
            goto 700
          endif
        endif
      endif
      if(istat/=0)return
      ghi=o(2)-o(5);q=qs
      if(abs(ghi)<=this%cfg%junction_seal_face_tol*max(abs(o(2)),abs(o(1))))then
        ! the riser cell value already solves g=0 within the face tolerance
        gm=ghi;zm=zhi
        if(present(info))info(1)=4.0_wp
        goto 650
      endif
      if(ghi>=0.0_wp)then
        ! root above z_c: secant extrapolation from the last two solved points
        ! (g(z) is smooth), overshooting by 1 % of the step so that the sign
        ! change is bracketed; where the inner problem has no admissible solution
        ! the trial moves back towards zlo (whose inner problem is solved).
        zlo=zhi;glo=ghi;zm=min(1.1_wp*zhi,zlo+0.5_wp*(1-zlo));za=zlo;ga=glo
        do k=1,60
          call t1s_solve2r(zm,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
          if(istat/=0)then
            zm=zlo+0.5_wp*(zm-zlo)
            if(zm-zlo<=1e-14_wp*zm)exit
            cycle
          endif
          gm=o(2)-o(5)
          if(gm<=0.0_wp)then
            zhi=zm;ghi=gm;exit
          endif
          za=zlo;ga=glo;zlo=zm;glo=gm;q=qs
          if(glo<ga)then
            zm=zlo-glo*(zlo-za)/(glo-ga)
            zm=zm+0.01_wp*(zm-zlo)
          else
            zm=zlo+2*(zlo-za)
          endif
          zm=min(zm,zlo+0.5_wp*(1-zlo))
        enddo
        if(istat/=0.or.gm>0.0_wp)then
          istat=1627;return
        endif
        qs=q
      else
        ! closed limit first (stage G0), with the deterministic restarts
        call t1s_solve2r(0.0_wp,q,q,x,y,thl_,thr_,qs,o,ust,istat)
        if(istat==0)then
          g0=o(2);qg0=qs
          if(present(info))info=[4.0_wp,0.0_wp,g0]
          if(abs(g0)<=this%cfg%junction_seal_face_tol*max(abs(o(1)),abs(g0)))then
            ! |g0| at the round-off floor: z=0 solves the H4 equations within the face
            ! tolerance and is the s=0 limit of H7 (same equations): the common limit
            ! (gas-free riser trace, Gg*=0) is returned, continuous with both.
            call t1_eig(ust(:,1),thl_,id_left,l1,rr,v1,gpx,gax,code)
            if(code==0)call t1_eig(ust(:,3),thr_,id_right,l3,rr,v3,gpy,gay,code)
            if(code/=0)then
              istat=merge(1620,1625,code==-7);return
            endif
            if(.not.(l1(1)<0.0_wp.and.seal_riser_ok(l3,v3).and.l3(3)>0.0_wp))then
              junction_seal_wave_last=[1.0_wp,0.0_wp,l1,l3,v1(1),v1(6)]
              istat=1621;return
            endif
            if(this%cfg%junction_seal_curve_steps>0)then
              flux=[o(4),o(5),o(7)];v2=0;v2(4)=o(8);code=0   ! pure liquid: curve pressure
            else
              call t1_flux(ust(:,2),thr_,id_right,flux,v2,code)
            endif
            if(code/=0)then
              istat=1625;return
            endif
            istat=0;junction_cfg_now=7
            if(present(trace))trace=[v1(4),flux(1),flux(2),v1(1),0.0_wp,v2(4)]
            ! common limit H4(z=0) = H7(s=0): the H7 one-sided derivative (J-) is used
            if(sjac_req)call t1s_ijac(7,0.0_wp,qg0,x,y,thl_,thr_,sjac,sjac_stat)
            return
          else if(g0<0.0_wp)then
            if(trim(this%cfg%junction_seal)=='H4_ONLY')then
              istat=1628;return   ! operator B: no gas-transmitting root, H7 not available
            endif
            q=qg0
            goto 700
          endif
          ! g0>0>g(z_c): the root is bracketed in (0,z_c)
          zlo=0.0_wp;glo=g0
          q=qg0
        else
          ! the kinematic curve to alpha=0 left the closure domain: reduce z by 4
          zlo=zhi;glo=ghi
          do k=1,6
            zlo=0.25_wp*zhi
            call t1s_solve2r(zlo,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
            if(istat/=0)return
            glo=o(2)-o(5)
            if(glo>=0.0_wp)exit
            zhi=zlo;ghi=glo;q=qs
          enddo
          if(glo<0.0_wp)then
            istat=1627;return
          endif
        endif
        qs=q
      endif
        if(present(info))info(1)=4.0_wp
        ! Illinois (modified regula falsi): the bracket always contains the root
        sclg=max(abs(o(2)),abs(o(1)))
        side=0;zm=zhi;gm=ghi
        do k=1,100
          if(abs(gm)<=1e-15_wp*sclg.or.zhi-zlo<=1e-14_wp*zhi)exit
          zm=(zlo*ghi-zhi*glo)/(ghi-glo)
          if(.not.(zm>zlo.and.zm<zhi))zm=0.5_wp*(zlo+zhi)
          call t1s_solve2r(zm,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
          if(istat/=0.and.h7r_on)then
            ! Round 27.4 (junction_gas_reversal='MIRROR_H7R'): the inner (p_L*, p_M) solve can stall where a Reynolds
            ! branch of the stratified pipe closure (friction factor 16/Re | 2000-2300 | turbulent: continuous, with
            ! kinks) lies inside the fan; g(z) stays continuous (T3C11, t = 102.165 s: inner failure only at
            ! z = 0.4650, solved at 0.4640 and 0.4660). The bracket is kept; the Illinois point is moved to the
            ! quarter points of the bracket. Same equations, same tolerances; a root is still accepted only if
            ! |g| <= junction_seal_face_tol at a solved point.
            block
              integer::kr
              real(wp),parameter::zfr(4)=[0.25_wp,0.75_wp,0.125_wp,0.875_wp]
              do kr=1,4
                zm=zlo+zfr(kr)*(zhi-zlo)
                call t1s_solve2r(zm,q,qg0,x,y,thl_,thr_,qs,o,ust,istat)
                if(istat==0)exit
              enddo
              h4_retries=h4_retries+1
              if(istat/=0)then
                ! the inner map (p_L*, p_M) -> (F1, F3) folds inside the bracket (inner Jacobian condition ~1e4 at
                ! the stall, ~30 elsewhere): the fixed-z parametrization cannot pass the fold, the complete H4 system
                ! in (p_L*, z, p_M) can. Started from the solved bracket end zlo (warm start q).
                vh4=[q(1),zlo,q(2)]
                call h4_full_solve(x,y,thl_,thr_,vh4,zlo,zhi,o,ust,istat)
                if(istat==0)then
                  h4_full_solves=h4_full_solves+1
                  zm=vh4(2);gm=o(2)-o(5);q=[vh4(1),vh4(3)]
                  goto 650
                endif
              endif
            end block
          endif
          if(istat/=0)return
          gm=o(2)-o(5)
          if(gm>0.0_wp)then
            zlo=zm;glo=gm;q=qs
            if(side==-1)ghi=0.5_wp*ghi
            side=-1
          else
            zhi=zm;ghi=gm
            if(side==1)glo=0.5_wp*glo
            side=1
          endif
        enddo
        ! The gas flux of the closures carries round-off relative to the MIXTURE
        ! flux (velocities are recovered from the mixture momentum), so the
        ! mismatch is measured against max(|Fg|,|F1|), not |Fg| alone.
650     continue
        sclg=max(abs(o(2)),abs(o(1)))
        if(abs(gm)>this%cfg%junction_seal_face_tol*sclg)then
          istat=1624;return
        endif
        call t1_eig(ust(:,1),thl_,id_left,l1,rr,v1,gpx,gax,code)
        if(code==0)call t1_eig(ust(:,2),thr_,id_right,l2,rr,v2,gpy,gay,code)
        if(code==0)call t1_eig(ust(:,3),thr_,id_right,l3,rr,v3,gpy,gay,code)
        if(code/=0)then
          istat=merge(1620,1625,code==-7);return
        endif
        ! characteristic count of H4: exactly one outgoing family on the pipe side
        ! (lambda1<0<lambda2 at U_L*), two on the riser side (lambda2, lambda3 > 0)
        if(.not.(l1(1)<0.0_wp.and.l1(2)>0.0_wp.and.l2(2)>0.0_wp.and.l3(3)>0.0_wp))then
          junction_seal_wave_last=[2.0_wp,0.0_wp,l1,l2,v1(1),v1(6)]
          istat=1621;return
        endif
        ! Transmitted flux evaluated on the RISER trace: there Gg is a smooth function
        ! of the root variable alpha_R*; on the pipe trace it is amplified by
        ! du_g/dU3 ~ 1/U2 of the stratified closure (round-off of the inner solve).
        ! Both traces agree within the face tolerance.
        call t1_flux(ust(:,2),thr_,id_right,flux,v2,code)
        if(code/=0)then
          istat=1625;return
        endif
        istat=0;junction_cfg_now=4
        if(present(trace))trace=[v1(4),flux(1),flux(2),v1(1),v2(1),v2(4)]
        junction_rstar_last=v2(1)
        if(sjac_req)call t1s_ijac(4,zsol,qsol,x,y,thl_,thr_,sjac,sjac_stat)
        return
      ! H7 liquid bridge
700   continue
      call t1s_solve2(7,0.0_wp,x,y,thl_,thr_,q,o,ust,istat)
      if(istat/=0)return
      sfront=o(6)
      if(present(info))info=[7.0_wp,sfront,g0]
      if(sfront>0.0_wp)then
        istat=1626;return
      endif
      call t1_eig(ust(:,1),thl_,id_left,l1,rr,v1,gpx,gax,code)
      if(code==0)call t1_eig(ust(:,3),thr_,id_right,l3,rr,v3,gpy,gay,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      if(h7r_on.and.l1(1)<0.0_wp.and.l1(2)>sfront.and.l3(3)>0.0_wp.and.v3(6)<0.0_wp)then
        ! round 27.4: the bridge exists but the gas of the riser trace moves down -> H7R (liquid bridge aerated by
        ! reverse gas penetration); no other branch of H7 changes
        call t1s_h7r(x,y,thl_,thr_,q,sfront,ust,v3,flux,istat,spd,trace,info);return
      endif
      if(.not.(l1(1)<0.0_wp.and.l1(2)>sfront.and.seal_riser_ok(l3,v3).and.l3(3)>0.0_wp))then
        junction_seal_wave_last=[3.0_wp,sfront,l1,l3,v1(1),v1(6)]
        istat=1621;return
      endif
      if(this%cfg%junction_seal_curve_steps>0)then
        fstar=[o(4),o(5),o(7)];vstar=0;vstar(4)=o(8);code=0   ! U2*=0: (U3*, 0, U3*^2/U1*+p*)
      else
        call t1_flux(ust(:,2),thr_,id_right,fstar,vstar,code)   ! U2*=0: (U3*, 0, F3*)
      endif
      if(code/=0)then
        istat=1625;return
      endif
      flux=fstar;istat=0;junction_cfg_now=7
      junction_seal_front=[sfront,ust(:,1),ust(:,2),v1(4),vstar(4)]
      junction_seal_lax_last=[l1(2)-sfront,v1(1),v1(6)]
      if(present(trace))trace=[v1(4),flux(1),flux(2),0.0_wp,0.0_wp,vstar(4)]
      if(sjac_req)call t1s_ijac(7,0.0_wp,q,x,y,thl_,thr_,sjac,sjac_stat)
    end subroutine t1s_face
    subroutine liquid_absa(xl_,xr_,dm_,sp_)
      !! |A| of the single-phase liquid system (U1,U3) at the Roe average of two liquid states.
      real(wp),intent(in)::xl_(3),xr_(3)
      real(wp),intent(out)::dm_(3,3),sp_
      real(wp)::wl,wr,uh,ch,e1,e3
      wl=sqrt(xl_(1));wr=sqrt(xr_(1));uh=(wl*xl_(3)/xl_(1)+wr*xr_(3)/xr_(1))/(wl+wr)
      ch=sqrt(this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2))*this%cfg%nCl
      e1=uh-ch;e3=uh+ch
      dm_=0
      dm_(1,1)=(abs(e1)*e3-abs(e3)*e1)/(2*ch);dm_(1,3)=(abs(e3)-abs(e1))/(2*ch)
      dm_(3,1)=e1*e3*(abs(e1)-abs(e3))/(2*ch);dm_(3,3)=(e3*abs(e3)-e1*abs(e1))/(2*ch)
      sp_=max(abs(e1),abs(e3))
    end subroutine liquid_absa
    subroutine liq_wave1(w,ps,u,f,dd)
      !! Left-going acoustic wave of a single-phase liquid state w, linearized along r1(w) and
      !! parametrized by the pressure ps behind it: U = (rho_l(ps), 0, m + (u - c)(rho_l(ps) - rho)),
      !! F = (U3, 0, U3^2/U1 + pi_P ps). dd = d[U;F]/d[w1,w2,w3,ps] (analytic).
      real(wp),intent(in)::w(3),ps
      real(wp),intent(out)::u(3),f(3)
      real(wp),intent(out),optional::dd(6,4)
      real(wp)::pipl,c2,al,uu,rs,ms,drs(4),dms(4)
      pipl=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2);c2=this%cfg%nCl**2;al=sqrt(pipl)*this%cfg%nCl
      uu=w(3)/w(1)
      rs=this%cfg%nrho_l0+(ps-this%cfg%nP_l0)/c2
      ms=w(3)+(uu-al)*(rs-w(1))
      u=[rs,0.0_wp,ms];f=[ms,0.0_wp,ms**2/rs+pipl*ps]
      if(present(dd))then
        dd=0
        drs=[0.0_wp,0.0_wp,0.0_wp,1.0_wp/c2]
        dms=[-uu/w(1)*(rs-w(1))-(uu-al),0.0_wp,rs/w(1),(uu-al)/c2]
        dd(1,:)=drs;dd(3,:)=dms;dd(4,:)=dms
        dd(6,:)=2*(ms/rs)*dms-(ms/rs)**2*drs;dd(6,4)=dd(6,4)+pipl
      endif
    end subroutine liq_wave1
    subroutine t1s_liquid_left(x,y,thl_,thr_,flux,istat,spd,trace,info)
      !! Round 17: junction face with a single-phase LIQUID last pipe cell (the liquid front is
      !! tracked upstream in the pipe). Sealed configuration without a front in the fan:
      !!   U_L* = left-going liquid acoustic wave of U_L at p_L*;  U* = alpha=0 endpoint of the
      !!   riser kinematic curve from U_M(p_M) (same riser side as H7);  F1 and F3 continuous.
      !! Unknowns (p_L*, p_M). The gas flux is zero because both traces are liquid. Wave
      !! configuration: riser lambda2, lambda3 > 0 at U_M (as H7). Jacobian by the implicit function
      !! theorem (left map analytic, riser map with the stencils of t1s_ijac).
      real(wp),intent(in)::x(3),y(3),thl_,thr_
      real(wp),intent(out)::flux(3),spd
      integer,intent(out)::istat
      real(wp),intent(out),optional::trace(6),info(3)
      real(wp)::lamy(3),ry(3,3),vy(6),gpy(3),gay(3),q(2),o(12),ust(3,3),l3(3),rr(3,3),v3(6),g3(3),ga3(3)
      real(wp)::fstar(3),vstar(6),al,ux,ul_(3),fl_(3),dl(6,4),ur(3),fr_(3),dr(6,4),h,h1y,h2y
      real(wp)::ev(2,2),ew(2,6),det,dv(2,6),fw(3,6)
      integer::code,k,j
      istat=1625;flux=ieee_value(0.0_wp,ieee_quiet_nan);spd=0
      if(x(2)/=0.0_wp.or..not.(x(1)>0.0_wp))return
      al=sqrt(this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2))*this%cfg%nCl;ux=x(3)/x(1)
      call t1_eig(y,thr_,id_right,lamy,ry,vy,gpy,gay,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      spd=max(abs(ux)+al,maxval(abs(lamy)))
      q=[this%cfg%nP_l0+this%cfg%nCl**2*(x(1)-this%cfg%nrho_l0),vy(4)]
      call t1s_solve2(8,0.0_wp,x,y,thl_,thr_,q,o,ust,istat)
      if(istat/=0)return
      call t1_eig(ust(:,3),thr_,id_right,l3,rr,v3,g3,ga3,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      if(.not.(seal_riser_ok(l3,v3).and.l3(3)>0.0_wp))then
        junction_seal_wave_last=[4.0_wp,0.0_wp,ux-al,0.0_wp,ux+al,l3,0.0_wp,0.0_wp]
        istat=1621;return
      endif
      if(this%cfg%junction_seal_curve_steps>0)then
        fstar=[o(4),o(5),o(7)];vstar=0;vstar(4)=o(8);code=0
      else
        call t1_flux(ust(:,2),thr_,id_right,fstar,vstar,code)
      endif
      if(code/=0)then
        istat=1625;return
      endif
      flux=fstar;istat=0;junction_cfg_now=8
      if(present(info))info=[7.0_wp,0.0_wp,0.0_wp]
      junction_seal_front=[0.0_wp,ust(:,1),ust(:,2),q(1),vstar(4)]
      junction_seal_lax_last=[0.0_wp,0.0_wp,ux]
      if(present(trace))trace=[q(1),flux(1),flux(2),0.0_wp,0.0_wp,vstar(4)]
      if(.not.sjac_req)return
      sjac_stat=1625
      call liq_wave1(x,q(1),ul_,fl_,dl)
      call t1s_side(2,y,q(2),0.0_wp,thl_,thr_,ur,fr_,code);if(code/=0)return
      h1y=this%cfg%junction_seal_ijac_eps*min(abs(y(1)),abs(vy(4))/max(abs(gpy(1)),tiny(1.0_wp)))
      h2y=this%cfg%junction_seal_ijac_eps*abs(vy(4))/max(abs(gpy(2)),tiny(1.0_wp))
      nz_frozen=nz_last
      dr=0
      do k=1,4
        if(k<=3)then
          h=this%cfg%junction_seal_ijac_eps*max(abs(y(k)),merge(0.0_wp,merge(1e-3_wp,1e-2_wp,k==1),k==2))
          if(k==1)h=h1y
          if(k==2.and.trim(this%cfg%junction_seal_ijac_u2)=='PRESSURE')h=max(h,h2y)
        else
          h=this%cfg%junction_seal_ijac_eps*max(abs(q(2)),1.0_wp)
        endif
        if(.not.(h>0.0_wp))then
          nz_frozen=0;return
        endif
        call t1s_col(2,k,y,q(2),0.0_wp,h,[ur,fr_],thl_,thr_,dr(:,k),code)
        if(code/=0)then
          nz_frozen=0;return
        endif
      enddo
      nz_frozen=0
      ! E = [F1_L - F1_R, F3_L - F3_R] = 0, v = (p_L*, p_M); F* = F_R
      ew=0;fw=0
      do j=1,3
        ew(:,j)=[dl(4,j),dl(6,j)];ew(:,3+j)=-[dr(4,j),dr(6,j)];fw(:,3+j)=dr(4:6,j)
      enddo
      ev(:,1)=[dl(4,4),dl(6,4)];ev(:,2)=-[dr(4,4),dr(6,4)]
      det=ev(1,1)*ev(2,2)-ev(1,2)*ev(2,1)
      if(.not.ieee_is_finite(det).or.det==0.0_wp)then
        sjac_stat=1629;return
      endif
      dv(1,:)=-(ev(2,2)*ew(1,:)-ev(1,2)*ew(2,:))/det
      dv(2,:)=-(-ev(2,1)*ew(1,:)+ev(1,1)*ew(2,:))/det
      do j=1,6
        sjac(:,j)=fw(:,j)+dr(4:6,4)*dv(2,j)
      enddo
      sjac_stat=merge(0,1625,all(ieee_is_finite(sjac)))
    end subroutine t1s_liquid_left
    logical function seal_riser_ok(l3_,v3_) result(ok)
      !! Riser side of a SEALED face (gas flux zero, riser trace alpha = 0 connected to U_M by the kinematic wave).
      !! Legacy: lambda2(U_M) > 0. Round 27.3 (junction_gas_reversal): the wave 0 -> alpha_M of a relation whose gas
      !! flux alpha u_g is concave in alpha is a shock of speed f(alpha_M)/alpha_M = u_g(U_M); the sealed
      !! configuration is admissible while u_g(U_M) >= 0, and at u_g(U_M) = 0 it has the same flux (zero gas) as the
      !! reverse configuration. For a relation linear in alpha (lambda2 = u_g) the two tests coincide.
      real(wp),intent(in)::l3_(3),v3_(6)
      ok=l3_(2)>0.0_wp
      ! round 27.4: the shock argument needs f(alpha) = alpha u_g concave at fixed j. Sampled (r274_concavity.f90,
      ! 16.2 million points, 1-5.5 bar a): concave for the Bendiksen family with SHI_PROFILE, NOT concave for SHI2005
      ! (21.7 % of the points). For SHI2005 the legacy test is kept.
      if(.not.ok.and.jrev_on.and.drift_relation_id==0)then
        ok=v3_(6)>=0.0_wp
        if(ok)jrev_gap_seals=jrev_gap_seals+1
      endif
    end function seal_riser_ok
    subroutine t1s_reverse(x,y,thl_,thr_,flux,istat,spd,trace,info)
      !! Round 27.3 (junction_gas_reversal='MIRROR_SLUG'): gas transmitted from the riser INTO the pipe (mirror of H4).
      !! Entered when the standard configurations are not admissible. With the gas of the riser trace moving down,
      !! u_g(U_M) < 0, no kinematic wave leaves the junction on the riser side: the riser trace is U_M = 3-wave(U_R; p_M)
      !! and its gas flux Fg(U_M) < 0 enters the pipe. On the pipe side the 1-wave (acoustic) and the 2-wave (kinematic,
      !! now left-going) connect U_L to the trace U_L*:
      !!   F(U_L*(p_L*, z)) = F(U_M(p_M))      three conditions, unknowns (p_L*, z = sqrt(alpha_L*), p_M)
      !! solved as the inner (p_L*, p_M) system at fixed z (t1s_solve2, configuration 9) and a bracketed root of
      !! g(z) = Fg(U_L*) - Fg(U_M) (g(0) = -Fg(U_M) > 0). Pipe closure of the trace: the closure of the pipe state, or
      !! the mirrored Bendiksen relation when the pipe state is single-phase liquid (liquid part of the front cell).
      !! Wave configuration verified: lambda1, lambda2 <= 0 at U_L*, lambda3 > 0 at U_M, Fg < 0. Status as t1s_face;
      !! 1621 when the configuration does not apply. info = [9, 0, Fg*]. Jacobian (sjac) by central differences of
      !! the complete solve with respect to the two states.
      real(wp),intent(in)::x(3),y(3),thl_,thr_
      real(wp),intent(out)::flux(3),spd
      integer,intent(out)::istat
      real(wp),intent(out),optional::trace(6),info(3)
      real(wp)::q(2),q0(2),zs,z0,fst(3),o(12),ust(3,3),l1(3),l3(3),rr(3,3),v1(6),v3(6),g1(3),g2(3)
      real(wp)::lamy(3),ry(3,3),vy(6),gpy(3),gay(3),lamx(3),rx(3,3),vx(6),gpx(3),gax(3)
      real(wp)::xx(3),yy(3),h,qq(2),zq,fp(3),fm(3),f2(3),oo(12),uu(3,3)
      integer::code,k,cp,cm,c2
      logical::fwd
      istat=1625;flux=ieee_value(0.0_wp,ieee_quiet_nan);spd=0
      rev_lliq=id_left==CLOSURE_LIQUID
      rev_idl=id_left
      if(rev_lliq)rev_idl=BENDIKSEN_MIRROR
      if(rev_lliq.and.(x(2)/=0.0_wp.or..not.(x(1)>0.0_wp)))return
      call t1_eig(y,thr_,id_right,lamy,ry,vy,gpy,gay,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      if(rev_lliq)then
        q0=[this%cfg%nP_l0+this%cfg%nCl**2*(x(1)-this%cfg%nrho_l0),vy(4)]
        vx=0.0_wp;vx(4)=q0(1);gpx=[this%cfg%nCl**2,0.0_wp,0.0_wp]
      else
        call t1_eig(x,thl_,rev_idl,lamx,rx,vx,gpx,gax,code)
        if(code/=0)then
          istat=merge(1620,1625,code==-7);return
        endif
        q0=[vx(4),vy(4)]
      endif
      q=q0;z0=sqrt(max(vy(1),0.0_wp))
      call rev_solve(x,y,thl_,thr_,z0,q,zs,fst,o,ust,istat)
      if(istat/=0)return
      call t1_eig(ust(:,1),thl_,rev_idl,l1,rr,v1,g1,g2,code)
      if(code==0)call t1_eig(ust(:,3),thr_,id_right,l3,rr,v3,g1,g2,code)
      if(code/=0)then
        istat=merge(1620,1625,code==-7);return
      endif
      if(.not.(l1(1)<0.0_wp.and.l1(2)<=0.0_wp.and.l3(3)>0.0_wp.and.fst(2)<0.0_wp))then
        junction_seal_wave_last=[5.0_wp,0.0_wp,l1,l3,v1(1),v1(6)]
        istat=1621;return
      endif
      flux=fst;istat=0;junction_cfg_now=9
      spd=max(maxval(abs(l1)),maxval(abs(l3)),maxval(abs(lamy)))
      if(present(info))info=[9.0_wp,0.0_wp,fst(2)]
      if(present(trace))trace=[q(1),flux(1),flux(2),v1(1),v3(1),v3(4)]
      junction_rstar_last=v3(1)
      jrev_solves=jrev_solves+1
      if(.not.sjac_req)return
      ! dF*/d(U_L, U_R): differences of the complete solve, started at the converged (p_L*, p_M) and bracketed anew
      sjac_stat=1625;sjac=0.0_wp
      do k=1,6
        xx=x;yy=y;fwd=.false.
        if(k<=3)then
          ! the gas content of a liquid pipe state does not exist; with the left kinematic wave leaving the junction
          ! the flux does not depend on the void fraction upstream of it
          if(rev_lliq.and.k==2)cycle
          if(k==1)then
            h=this%cfg%junction_seal_ijac_eps*min(abs(x(1)),abs(vx(4))/max(abs(gpx(1)),tiny(1.0_wp)))
          else if(k==2)then
            h=this%cfg%junction_seal_ijac_eps*max(abs(x(2)),abs(vx(4))/max(abs(gpx(2)),tiny(1.0_wp)))
            fwd=x(2)<=h
          else
            h=this%cfg%junction_seal_ijac_eps*max(abs(x(3)),1e-2_wp)
          endif
        else
          if(k==4)then
            h=this%cfg%junction_seal_ijac_eps*min(abs(y(1)),abs(vy(4))/max(abs(gpy(1)),tiny(1.0_wp)))
          else if(k==5)then
            h=this%cfg%junction_seal_ijac_eps*max(abs(y(2)),abs(vy(4))/max(abs(gpy(2)),tiny(1.0_wp)))
            fwd=y(2)<=h
          else
            h=this%cfg%junction_seal_ijac_eps*max(abs(y(3)),1e-2_wp)
          endif
        endif
        if(.not.(h>0.0_wp))return
        ! round 27.5: central difference as before; where a sample has no admissible solve, the second-order one-sided
        ! stencil on the solvable side and the steps h/4, 4h (as t1s_col). Same values where the central stencil exists.
        call face_fd_col(9,k,x,y,thl_,thr_,[q(1),q(2),0.0_wp,0.0_wp,0.0_wp,0.0_wp],zs,fst,h,fwd,sjac(:,k),cp)
        if(cp/=0)return
      enddo
      sjac_stat=merge(0,1625,all(ieee_is_finite(sjac)))
    end subroutine t1s_reverse
    subroutine rev_solve(xx,yy,thl_,thr_,zstart,q,zs,fst,o,ust,istat)
      !! complete reverse-transmission solve for the states (xx, yy): inner start q (replaced by the solution),
      !! first trial of the root at zstart. fst = F(U_M), the flux of the face.
      real(wp),intent(in)::xx(3),yy(3),thl_,thr_,zstart
      real(wp),intent(inout)::q(2)
      real(wp),intent(out)::zs,fst(3),o(12),ust(3,3)
      integer,intent(out)::istat
      real(wp)::zlo,zhi,glo,ghi,zm,gm,qs(2),sclg,g0,qa(2)
      integer::k,side
      zs=0.0_wp;fst=ieee_value(0.0_wp,ieee_quiet_nan)
      qs=q
      call t1s_solve2(9,0.0_wp,xx,yy,thl_,thr_,qs,o,ust,istat)
      if(istat/=0)return
      g0=o(2)-o(5)
      if(.not.(g0>0.0_wp))then
        ! the gas of the riser trace does not move towards the pipe: this configuration does not apply
        istat=1621;return
      endif
      zlo=0.0_wp;glo=g0;qa=qs
      ! upper end of the bracket: void fraction of the riser trace, then towards 1
      zhi=min(max(zstart,1e-12_wp),0.95_wp);ghi=g0
      do k=1,12
        qs=qa
        call t1s_solve2(9,zhi,xx,yy,thl_,thr_,qs,o,ust,istat)
        if(istat/=0)return
        ghi=o(2)-o(5)
        if(ghi<=0.0_wp)exit
        zlo=zhi;glo=ghi;qa=qs
        if(zhi>=0.999_wp)then
          istat=1627;return
        endif
        zhi=min(max(2.0_wp*zhi,0.5_wp*(zhi+1.0_wp)),0.999_wp)
        if(zhi<0.5_wp)zhi=min(2.0_wp*zlo,0.999_wp)
      enddo
      if(ghi>0.0_wp)then
        istat=1627;return
      endif
      sclg=max(abs(o(5)),abs(o(1)))
      side=0;zm=zhi;gm=ghi
      do k=1,100
        if(abs(gm)<=1e-15_wp*sclg.or.zhi-zlo<=1e-14_wp*zhi)exit
        zm=(zlo*ghi-zhi*glo)/(ghi-glo)
        if(.not.(zm>zlo.and.zm<zhi))zm=0.5_wp*(zlo+zhi)
        qs=qa
        call t1s_solve2(9,zm,xx,yy,thl_,thr_,qs,o,ust,istat)
        if(istat/=0)return
        gm=o(2)-o(5)
        if(gm>0.0_wp)then
          zlo=zm;glo=gm;qa=qs
          if(side==-1)ghi=0.5_wp*ghi
          side=-1
        else
          zhi=zm;ghi=gm
          if(side==1)glo=0.5_wp*glo
          side=1
        endif
      enddo
      sclg=max(abs(o(5)),abs(o(1)))
      if(abs(gm)>this%cfg%junction_seal_face_tol*sclg)then
        istat=1624;return
      endif
      zs=zm;q=qs;fst=[o(4),o(5),o(7)];istat=0
    end subroutine rev_solve
    subroutine t1s_h7r(x,y,thl_,thr_,q7,s7,u7,v3m,flux,istat,spd,trace,info)
      !! Round 27.4 (junction_gas_reversal='MIRROR_H7R'): liquid bridge with REVERSE gas penetration (H7R).
      !! Entered from H7 when the bridge exists (front speed s <= 0, lambda1(U_L1) < 0, lambda2(U_L1) > s, lambda3(U_M) > 0)
      !! but the gas of the riser trace moves down, u_g(U_M) < 0: the sealed riser side (pure-liquid trace joined to U_M by
      !! a right-going kinematic wave) has no admissible solution, and the gas of the riser enters the bridge.
      !! Waves:  U_L --1-wave--> U_L1 (pipe closure) --front s--> U_A (aerated bridge, mirrored Bendiksen) | junction |
      !!         U_M <--3-wave-- U_R.  The kinematic wave of the riser does not exist (it would travel into the pipe).
      !! Six unknowns v = (p_L1, p_M, s, U_A), six conditions (all three phase/mixture balances):
      !!   front:     s (U_A - U_L1) = F(U_A) - F(U_L1)     (Rankine-Hugoniot of liquid, gas and mixture momentum)
      !!   junction:  F(U_A) = F(U_M)                         (stationary face, no geometric source of zero length)
      !! At Fg(U_M) -> 0 (u_g(U_M) -> 0-) U_A -> pure liquid and H7R reduces to the H7 equations with U* = U_A.
      !! Admissibility: s <= 0, lambda1(U_L1) < s < lambda2(U_L1), lambda1(U_A) < 0, lambda3(U_M) > 0, Fg(U_A) < 0,
      !! U1_A > 0, U2_A > 0. info = [10, s, Fg*]. Status as t1s_face (1621 configuration violated, 1623/1624 solve).
      real(wp),intent(in)::x(3),y(3),thl_,thr_,q7(2),s7,u7(3,3),v3m(6)
      real(wp),intent(out)::flux(3),spd
      integer,intent(out)::istat
      real(wp),intent(out),optional::trace(6),info(3)
      real(wp)::vv(6),fst(3),uls(3,3),la(3),l1(3),l3(3),rr(3,3),va(6),v1(6),v3(6),g1(3),g2(3),fm0(3),vm0(6)
      real(wp)::xx(3),yy(3),h,vq(6),fp(3),fm(3),f2(3),ua(3),ul1(3),um(3)
      real(wp)::lamx(3),rx(3,3),vx(6),gpx(3),gax(3),lamy(3),ry(3,3),vy(6),gpy(3),gay(3),aa,ug
      integer::code,k,cp,cm,c2
      logical::fwd
      istat=1625;flux=ieee_value(0.0_wp,ieee_quiet_nan);spd=0
      h7r_tries=h7r_tries+1
      ! start: the H7 solution, with the gas of the riser trace carried into the bridge at the riser gas velocity
      call t1_flux(u7(:,3),thr_,id_right,fm0,vm0,code)
      if(code/=0)return
      ug=min(v3m(6),-1e-6_wp)
      aa=min(max(fm0(2)/(ug*v3m(3)),1e-6_wp),0.9_wp)
      ua=[u7(1,2)*(1.0_wp-aa),aa*v3m(3),0.0_wp]
      ua(3)=ua(1)*u7(3,2)/u7(1,2)+ua(2)*ug
      vv=[q7(1),q7(2),s7,ua]
      call h7r_solve(x,y,thl_,thr_,vv,fst,uls,istat)
      if(istat/=0)then
        h7r_fail(1)=h7r_fail(1)+1;return
      endif
      ul1=uls(:,1);ua=uls(:,2);um=uls(:,3)
      call t1_eig(ul1,thl_,id_left,l1,rr,v1,g1,g2,code)
      if(code==0)call t1_eig(ua,thl_,BENDIKSEN_MIRROR,la,rr,va,g1,g2,code)
      if(code==0)call t1_eig(um,thr_,id_right,l3,rr,v3,g1,g2,code)
      if(code/=0)then
        h7r_fail(2)=h7r_fail(2)+1
        istat=merge(1620,1625,code==-7);return
      endif
      if(.not.(vv(3)<=0.0_wp.and.l1(1)<vv(3).and.l1(2)>vv(3).and.la(1)<0.0_wp.and.l3(3)>0.0_wp.and.fst(2)<0.0_wp &
               .and.ua(1)>0.0_wp.and.ua(2)>0.0_wp))then
        junction_seal_wave_last=[10.0_wp,vv(3),l1(1),l1(2),la(1),la(2),l3(3),fst(2),va(1),v3(6)]
        h7r_fail(3)=h7r_fail(3)+1
        istat=1621;return
      endif
      if(la(2)>0.0_wp)h7r_fail(4)=h7r_fail(4)+1   ! lambda2(U_A) > 0: bridge characteristics reach the junction (reported)
      flux=fst;istat=0;h7r_solves=h7r_solves+1;junction_cfg_now=10
      call t1_eig(x,thl_,id_left,lamx,rx,vx,gpx,gax,code)
      call t1_eig(y,thr_,id_right,lamy,ry,vy,gpy,gay,code)
      spd=max(maxval(abs(l1)),maxval(abs(la)),maxval(abs(l3)),maxval(abs(lamy)))
      if(present(info))info=[10.0_wp,vv(3),fst(2)]
      if(present(trace))trace=[vv(1),flux(1),flux(2),va(1),v3(1),v3(4)]
      junction_seal_front=[vv(3),ul1,ua,v1(4),va(4)]
      junction_seal_lax_last=[l1(2)-vv(3),v1(1),v1(6)]
      junction_rstar_last=va(1)
      if(.not.sjac_req)return
      ! dF*/d(U_L, U_R) by central differences of the complete solve (start: the converged unknowns)
      sjac_stat=1625;sjac=0.0_wp
      do k=1,6
        xx=x;yy=y;fwd=.false.
        if(k<=3)then
          if(k==1)then
            h=this%cfg%junction_seal_ijac_eps*min(abs(x(1)),abs(vx(4))/max(abs(gpx(1)),tiny(1.0_wp)))
          else if(k==2)then
            h=this%cfg%junction_seal_ijac_eps*max(abs(x(2)),abs(vx(4))/max(abs(gpx(2)),tiny(1.0_wp)))
            fwd=x(2)<=h
          else
            h=this%cfg%junction_seal_ijac_eps*max(abs(x(3)),1e-2_wp)
          endif
        else
          if(k==4)then
            h=this%cfg%junction_seal_ijac_eps*min(abs(y(1)),abs(vy(4))/max(abs(gpy(1)),tiny(1.0_wp)))
          else if(k==5)then
            h=this%cfg%junction_seal_ijac_eps*max(abs(y(2)),abs(vy(4))/max(abs(gpy(2)),tiny(1.0_wp)))
            fwd=y(2)<=h
          else
            h=this%cfg%junction_seal_ijac_eps*max(abs(y(3)),1e-2_wp)
          endif
        endif
        if(.not.(h>0.0_wp))return
        call face_fd_col(10,k,x,y,thl_,thr_,vv,0.0_wp,fst,h,fwd,sjac(:,k),cp)
        if(cp/=0)return
      enddo
      sjac_stat=merge(0,1625,all(ieee_is_finite(sjac)))
    end subroutine t1s_h7r
    subroutine h7r_res(xx,yy,thl_,thr_,vv,r,sc,fa,uls,code)
      !! H7R residual: r(1:3) = s (U_A - U_L1) - (F(U_A) - F(U_L1)), r(4:6) = F(U_A) - F(U_M); sc = component scales.
      real(wp),intent(in)::xx(3),yy(3),thl_,thr_,vv(6)
      real(wp),intent(out)::r(6),sc(6),fa(3),uls(3,3)
      integer,intent(out)::code
      real(wp)::ul1(3),um(3),ua(3),fl1(3),fm(3),v(6),pip
      r=huge(1.0_wp);sc=1;fa=0;uls=0
      code=-9
      if(.not.(vv(4)>0.0_wp.and.vv(5)>0.0_wp))return
      call t1s_curvep(xx,thl_,id_left,1,vv(1),ul1,code);if(code/=0)return
      call t1_flux(ul1,thl_,id_left,fl1,v,code);if(code/=0)return
      call t1s_curvep(yy,thr_,id_right,3,vv(2),um,code);if(code/=0)return
      call t1_flux(um,thr_,id_right,fm,v,code);if(code/=0)return
      ua=vv(4:6)
      call t1_flux(ua,thl_,BENDIKSEN_MIRROR,fa,v,code);if(code/=0)return
      r(1:3)=vv(3)*(ua-ul1)-(fa-fl1)
      r(4:6)=fa-fm
      pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
      sc(1)=max(abs(fm(1)),abs(fl1(1)),1e-8_wp);sc(2)=max(abs(fm(2)),abs(fl1(2)),1e-12_wp);sc(3)=pip*max(abs(vv(2)),1.0_wp)
      ! round 27.5 (h7r_gas_scale): the gas flux recovered by the closures carries round-off relative to the MIXTURE
      ! flux (velocities come from the mixture momentum) - the same scale as the H4 face test max(|Fg|, |F1|). With a
      ! nearly gas-free bridge (U2_A ~ 4e-7, BDF2 window T3C05) the gas-only scale demanded 1e-13 of a flux that is
      ! known only to ~1e-16 of the liquid flux: 1624 after 60 iterations at 3e-5.
      if(h7r_mix_scale)sc(2)=max(sc(2),sc(1))
      sc(4:6)=sc(1:3)
      uls(:,1)=ul1;uls(:,2)=ua;uls(:,3)=um
    end subroutine h7r_res
    subroutine h7r_solve(xx,yy,thl_,thr_,vv,fa,uls,istat)
      !! Damped Newton on the six H7R unknowns (difference Jacobian, partial pivoting). Converged when the scaled
      !! residual is below 1e-13, or stagnates below junction_seal_face_tol (round-off floor of the closures).
      real(wp),intent(in)::xx(3),yy(3),thl_,thr_
      real(wp),intent(inout)::vv(6)
      real(wp),intent(out)::fa(3),uls(3,3)
      integer,intent(out)::istat
      real(wp)::r(6),sc(6),rn(6),scn(6),fan(3),un(3,3),jm(6,6),b(6),vn(6),hh,lam,rnow,rprev,typ(6)
      integer::it,j,k,code
      logical::okg
      istat=1625
      call h7r_res(xx,yy,thl_,thr_,vv,r,sc,fa,uls,code)
      if(code/=0)return
      typ=[1.0_wp,1.0_wp,1e-3_wp,abs(vv(4)),abs(vv(5)),max(abs(vv(6)),1e-3_wp)]
      rprev=huge(1.0_wp)
      do it=1,60
        rnow=maxval(abs(r)/sc)
        if(rnow<1e-13_wp.or.(rnow<this%cfg%junction_seal_face_tol.and.rnow>0.5_wp*rprev))then
          istat=0;return
        endif
        do j=1,6
          vn=vv;hh=1e-7_wp*max(abs(vv(j)),typ(j));vn(j)=vv(j)+hh
          call h7r_res(xx,yy,thl_,thr_,vn,rn,scn,fan,un,code)
          if(code/=0)then
            vn(j)=vv(j)-hh
            call h7r_res(xx,yy,thl_,thr_,vn,rn,scn,fan,un,code)
            if(code/=0)then
              istat=1625;return
            endif
            jm(:,j)=(r-rn)/hh/sc
          else
            jm(:,j)=(rn-r)/hh/sc
          endif
        enddo
        b=-r/sc
        call small_gauss(6,jm,b,okg)
        if(.not.okg)then
          istat=1622;return
        endif
        lam=1.0_wp
        do k=1,40
          vn=vv+lam*b
          call h7r_res(xx,yy,thl_,thr_,vn,rn,scn,fan,un,code)
          if(code==0)then
            if(maxval(abs(rn)/scn)<rnow)exit
          endif
          lam=0.5_wp*lam
        enddo
        if(k>40)then
          if(rnow<this%cfg%junction_seal_face_tol)then
            istat=0;return
          endif
          istat=1623;return
        endif
        rprev=rnow;vv=vn;r=rn;sc=scn;fa=fan;uls=un
      enddo
      istat=1624
    end subroutine h7r_solve
    subroutine face_fd_col(mode,k,x,y,thl_,thr_,st,zst,fst,h0,fwd,d,c)
      !! Round 27.5: column k of dF*/d(U_L, U_R) of a reverse face (mode 9: H4R, mode 10: H7R) by differences of the
      !! complete solve. Order of stencils: central h0 (or, with fwd, forward one-sided), then the second-order
      !! one-sided stencil on the solvable side, then the same at h0/4 and 4 h0. A sample without an admissible solve
      !! is never replaced by an invented state.
      integer,intent(in)::mode,k
      real(wp),intent(in)::x(3),y(3),thl_,thr_,st(6),zst,fst(3),h0
      logical,intent(in)::fwd
      real(wp),intent(out)::d(3)
      integer,intent(out)::c
      real(wp)::fp(3),fm(3),f2(3),hh
      real(wp),parameter::fac(3)=[1.0_wp,0.25_wp,4.0_wp]
      integer::m,cp,cm,c2
      c=1;d=0
      if(.not.face_fd_fallback)then
        ! legacy stencils of R27.4 (same calls in the same order, so counters stay bit-identical): forward one-sided
        ! with fwd, otherwise central; any failed sample fails the column.
        call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,h0,fp,cp)
        if(cp/=0)return
        if(fwd)then
          call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,2*h0,f2,c2)
          if(c2/=0)return
          d=(-3*fst+4*fp-f2)/(2*h0)
        else
          call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,-h0,fm,cm)
          if(cm/=0)return
          d=(fp-fm)/(2*h0)
        endif
        c=0;return
      endif
      do m=1,3
        hh=h0*fac(m)
        call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,hh,fp,cp)
        cm=1
        if(.not.fwd)then
          call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,-hh,fm,cm)
          if(cp==0.and.cm==0)then
            d=(fp-fm)/(2*hh);c=0;return
          endif
        endif
        if(cp==0)then
          call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,2*hh,f2,c2)
          if(c2==0)then
            d=(-3*fst+4*fp-f2)/(2*hh);c=0;face_fd_onesided=face_fd_onesided+merge(0,1,fwd.and.m==1);return
          endif
        endif
        if(cm==0)then
          call face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,-2*hh,f2,c2)
          if(c2==0)then
            d=(3*fst-4*fm+f2)/(2*hh);c=0;face_fd_onesided=face_fd_onesided+1;return
          endif
        endif
      enddo
    end subroutine face_fd_col
    subroutine face_fd_ev(mode,k,x,y,thl_,thr_,st,zst,dh,f,c)
      integer,intent(in)::mode,k
      real(wp),intent(in)::x(3),y(3),thl_,thr_,st(6),zst,dh
      real(wp),intent(out)::f(3)
      integer,intent(out)::c
      real(wp)::xx(3),yy(3),qq(2),zq,oo(12),uu(3,3),vq(6)
      xx=x;yy=y
      if(k<=3)then
        xx(k)=x(k)+dh
      else
        yy(k-3)=y(k-3)+dh
      endif
      if(mode==9)then
        qq=st(1:2);call rev_solve(xx,yy,thl_,thr_,zst,qq,zq,f,oo,uu,c)
      else
        vq=st;call h7r_solve(xx,yy,thl_,thr_,vq,f,uu,c)
      endif
    end subroutine face_fd_ev
    subroutine small_gauss(n,a,b,ok)
      !! Round 27.4: dense solve a x = b (n <= 6), Gaussian elimination with partial pivoting; b is overwritten by x.
      integer,intent(in)::n
      real(wp),intent(inout)::a(n,n),b(n)
      logical,intent(out)::ok
      real(wp)::tmp(n),t,piv
      integer::k,m,i
      ok=.false.
      do k=1,n
        m=k-1+maxloc(abs(a(k:n,k)),1)
        if(.not.(abs(a(m,k))>0.0_wp))return
        if(m/=k)then
          tmp=a(k,:);a(k,:)=a(m,:);a(m,:)=tmp;t=b(k);b(k)=b(m);b(m)=t
        endif
        do i=k+1,n
          piv=a(i,k)/a(k,k);a(i,k:n)=a(i,k:n)-piv*a(k,k:n);b(i)=b(i)-piv*b(k)
        enddo
      enddo
      do k=n,1,-1
        b(k)=(b(k)-sum(a(k,k+1:n)*b(k+1:n)))/a(k,k)
      enddo
      ok=all(ieee_is_finite(b))
    end subroutine small_gauss
    subroutine h4_full_res(xx,yy,thl_,thr_,v,r,o,ust,code)
      !! Round 27.4: the complete H4 system in v = (p_L*, z, p_M): r = [F1_L*-F1_R*, F3_L*-F3_R*, Fg_L*-Fg_R*], scaled
      !! as in t1s_solve2 (liquid flux, pressure) and as the face tolerance (max(|Fg|,|F1|)).
      real(wp),intent(in)::xx(3),yy(3),thl_,thr_,v(3)
      real(wp),intent(out)::r(3),o(12),ust(3,3)
      integer,intent(out)::code
      real(wp)::rr(2),pip
      r=huge(1.0_wp)
      code=-9
      if(.not.(v(2)>0.0_wp.and.v(2)<1.0_wp))return
      call t1s_res(4,v(2),xx,yy,thl_,thr_,[v(1),v(3)],rr,o,ust,code)
      if(code/=0)return
      pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
      r=[rr(1)/max(abs(o(1)),1e-8_wp),rr(2)/(pip*v(1)),(o(2)-o(5))/max(abs(o(2)),abs(o(1)))]
    end subroutine h4_full_res
    subroutine h4_full_solve(xx,yy,thl_,thr_,v,zl,zh,o,ust,istat)
      !! Round 27.4: damped Newton on the complete H4 system (difference Jacobian) with z kept inside the bracket
      !! [zl, zh] of the Illinois search. Converged when max|r| < junction_seal_face_tol (the acceptance test of the
      !! face is applied again by the caller); zsol/qsol are set for the implicit face Jacobian.
      real(wp),intent(in)::xx(3),yy(3),thl_,thr_,zl,zh
      real(wp),intent(inout)::v(3)
      real(wp),intent(out)::o(12),ust(3,3)
      integer,intent(out)::istat
      real(wp)::r(3),rn(3),on(12),un(3,3),jm(3,3),b(3),vn(3),hh,lam,rnow
      integer::it,j,k,code
      logical::ok
      istat=1625
      call h4_full_res(xx,yy,thl_,thr_,v,r,o,ust,code)
      if(code/=0)return
      do it=1,40
        rnow=maxval(abs(r))
        if(rnow<this%cfg%junction_seal_face_tol)then
          zsol=v(2);qsol=[v(1),v(3)];istat=0;return
        endif
        do j=1,3
          vn=v;hh=1e-7_wp*max(abs(v(j)),merge(1e-3_wp,1.0_wp,j==2));vn(j)=v(j)+hh
          call h4_full_res(xx,yy,thl_,thr_,vn,rn,on,un,code)
          if(code/=0)then
            vn(j)=v(j)-hh
            call h4_full_res(xx,yy,thl_,thr_,vn,rn,on,un,code)
            if(code/=0)return
            jm(:,j)=(r-rn)/hh
          else
            jm(:,j)=(rn-r)/hh
          endif
        enddo
        b=-r
        call small_gauss(3,jm,b,ok)
        if(.not.ok)then
          istat=1622;return
        endif
        lam=1.0_wp
        do k=1,40
          vn=v+lam*b
          vn(2)=min(max(vn(2),zl),zh)
          call h4_full_res(xx,yy,thl_,thr_,vn,rn,on,un,code)
          if(code==0)then
            if(maxval(abs(rn))<rnow)exit
          endif
          lam=0.5_wp*lam
        enddo
        if(k>40)then
          istat=1623;return
        endif
        v=vn;r=rn;o=on;ust=un
      enddo
      istat=1624
    end subroutine h4_full_solve
    subroutine t1s_side(side,w,qv,z,thl_,thr_,u,f,code)
      !! Elementary explicit maps of the seal face (no iteration):
      !!  side 1: (U_L, p) -> U = 1-wave(U_L; p) [linearized], F = F_pipe(U)
      !!  side 2: (U_R, p_M, z) -> U = kinematic curve (3-wave(U_R; p_M), z), F = F_riser(U)
      integer,intent(in)::side
      real(wp),intent(in)::w(3),qv,z,thl_,thr_
      real(wp),intent(out)::u(3),f(3)
      integer,intent(out)::code
      real(wp)::um(3),v(6),pend
      f=0
      if(side==1)then
        call t1s_curvep(w,thl_,id_left,1,qv,u,code);if(code/=0)return
        call t1_flux(u,thl_,id_left,f,v,code)
      else
        call t1s_curvep(w,thr_,id_right,3,qv,um,code);if(code/=0)return
        call t1s_curvez(um,thr_,id_right,z,u,code,pend);if(code/=0)return
        call t1s_rflux(u,pend,thr_,f,code)
      endif
    end subroutine t1s_side
    subroutine t1s_ijac(cfgn,z,q,x,y,thl_,thr_,jac,istat)
      !! Jacobian dF*/d(U_L,U_R) of the converged seal face by the implicit function
      !! theorem. Unknowns v: H4 (p_L*, p_M, z), H7 (p_L1, p_M); equations E(v,W)=0:
      !!   H4: [F1_L-F1_R, F3_L-F3_R, Fg_L-Fg_R];  H7 (s = Fg(U_L1)/U2(U_L1)):
      !!   [s(U1*-U1_L1)-(F1*-F1_L1), s(U3*-U3_L1)-(F3*-F3_L1)];  F* = F_R(U_R*|U*).
      !!   dv/dW = -E_v^{-1} E_W (linear solve, partial pivoting), dF*/dW = F*_W + F*_v dv/dW.
      !! Only the two elementary maps (t1s_side) are differentiated numerically (central
      !! differences, curve steps frozen); E and the chain rule are exact. Status:
      !! 0 ok, 1629 singular E_v, 1625 evaluation failure.
      integer,intent(in)::cfgn
      real(wp),intent(in)::z,q(2),x(3),y(3),thl_,thr_
      real(wp),intent(out)::jac(3,6)
      integer,intent(out)::istat
      real(wp)::ul(3),fl(3),ur(3),fr(3),dl(6,4),dr(6,5),wp_(3),wm(3),up(3),fp_(3),um_(3),fm__(3)
      real(wp)::qp,qm,zp,zm_,h,ee(3,9),mm(3,3),rhs(3,6),fv(3,3),fw(3,6),s_,ds(9),piv,tmp(9)
      real(wp)::lam_(3),r_(3,3),vx_(6),vy_(6),gpx_(3),gpy_(3),ga_(3),h1x,h1y,h2x,h2y
      integer::k,code,nv,i,j,r,nr
      jac=ieee_value(0.0_wp,ieee_quiet_nan);istat=1625
      junction_face_ijac=junction_face_ijac+1
      call t1s_side(1,x,q(1),0.0_wp,thl_,thr_,ul,fl,code);if(code/=0)return
      call t1s_side(2,y,q(2),z,thl_,thr_,ur,fr,code);if(code/=0)return
      ! Step of U1 limited to a pressure change eps*p: in a nearly pure-liquid cell
      ! dp/dU1 = c_l^2/(1-alpha) (~2e4 nondimensional), so a relative step of U1 would
      ! be a ~kPa pressure jump (outside the acoustic linearization / switch).
      call t1_eig(x,thl_,id_left,lam_,r_,vx_,gpx_,ga_,code);if(code/=0)return
      call t1_eig(y,thr_,id_right,lam_,r_,vy_,gpy_,ga_,code);if(code/=0)return
      h1x=this%cfg%junction_seal_ijac_eps*min(abs(x(1)),abs(vx_(4))/max(abs(gpx_(1)),tiny(1.0_wp)))
      h1y=this%cfg%junction_seal_ijac_eps*min(abs(y(1)),abs(vy_(4))/max(abs(gpy_(1)),tiny(1.0_wp)))
      ! Round 12 (opt-in junction_seal_ijac_u2='PRESSURE'): the gas-mass step is at least the
      ! one that changes the cell pressure by eps*p. With U2 ~ 1e-22 the relative step is
      ! ~1e-28 and dp = (dp/dU2) h is far below ulp(p): the central difference returns zero
      ! although d(F*)/dU2 = (dF*/dp)(dp/dU2) is not small. The larger step makes U2 - h
      ! inadmissible, so t1s_col takes its existing second-order ONE-SIDED stencil (more gas).
      h2x=this%cfg%junction_seal_ijac_eps*abs(vx_(4))/max(abs(gpx_(2)),tiny(1.0_wp))
      h2y=this%cfg%junction_seal_ijac_eps*abs(vy_(4))/max(abs(gpy_(2)),tiny(1.0_wp))
      nz_frozen=nz_last
      ! left map derivatives: columns x1,x2,x3,p_L
      do k=1,4
        wp_=x;wm=x;qp=q(1);qm=q(1)
        if(k<=3)then
          h=this%cfg%junction_seal_ijac_eps*max(abs(x(k)),merge(0.0_wp,merge(1e-3_wp,1e-2_wp,k==1),k==2))
          if(k==1)h=h1x
          if(k==2.and.trim(this%cfg%junction_seal_ijac_u2)=='PRESSURE')h=max(h,h2x)
          if(.not.(h>0.0_wp))goto 900   ! U2 = 0: no gas state to differentiate
          wp_(k)=x(k)+h;wm(k)=x(k)-h
        else
          h=this%cfg%junction_seal_ijac_eps*max(abs(q(1)),1.0_wp);qp=q(1)+h;qm=q(1)-h
        endif
        call t1s_col(1,k,x,q(1),0.0_wp,h,[ul,fl],thl_,thr_,dl(:,k),code);if(code/=0)goto 900
      enddo
      ! right map derivatives: columns y1,y2,y3,p_M,z
      nr=merge(5,4,cfgn==4)
      dr=0
      do k=1,nr
        wp_=y;wm=y;qp=q(2);qm=q(2);zp=z;zm_=z
        if(k<=3)then
          h=this%cfg%junction_seal_ijac_eps*max(abs(y(k)),merge(0.0_wp,merge(1e-3_wp,1e-2_wp,k==1),k==2))
          if(k==1)h=h1y
          if(k==2.and.trim(this%cfg%junction_seal_ijac_u2)=='PRESSURE')h=max(h,h2y)
          if(.not.(h>0.0_wp))goto 900
          wp_(k)=y(k)+h;wm(k)=y(k)-h
        else if(k==4)then
          h=this%cfg%junction_seal_ijac_eps*max(abs(q(2)),1.0_wp);qp=q(2)+h;qm=q(2)-h
        else
          h=this%cfg%junction_seal_ijac_eps*z   ! relative: g_z and F_z are O(z) near z=0
          if(.not.(h>0.0_wp))goto 900
          zp=z+h;zm_=z-h
        endif
        call t1s_col(2,k,y,q(2),z,h,[ur,fr],thl_,thr_,dr(:,k),code);if(code/=0)goto 900
      enddo
      nz_frozen=0
      ! linearized equations: ee(eq, var) with var = [x1 x2 x3 y1 y2 y3 | v...]
      ee=0;fw=0;fv=0
      if(cfgn==4)then
        nv=3
        do j=1,3
          ee(:,j)=[dl(4,j),dl(6,j),dl(5,j)]            ! d(F1_L,F3_L,Fg_L)/dx
          ee(:,3+j)=-[dr(4,j),dr(6,j),dr(5,j)]         ! -d(F1_R,F3_R,Fg_R)/dy
          fw(:,3+j)=dr(4:6,j)
        enddo
        ee(:,7)=[dl(4,4),dl(6,4),dl(5,4)]              ! p_L*
        ee(:,8)=-[dr(4,4),dr(6,4),dr(5,4)]             ! p_M
        ee(:,9)=-[dr(4,5),dr(6,5),dr(5,5)]             ! z
        fv(:,2)=dr(4:6,4);fv(:,3)=dr(4:6,5)
      else
        nv=2
        s_=fl(2)/ul(2)
        ! ds/d(left vars) = dFg_L/ul2 - Fg_L dul2/ul2^2
        do j=1,4
          ds(j)=dl(5,j)/ul(2)-fl(2)*dl(2,j)/ul(2)**2
        enddo
        do j=1,4   ! left: x1..x3 -> col j, p_L1 -> col 7
          i=merge(j,7,j<=3)
          ee(1,i)=ds(j)*(ur(1)-ul(1))-s_*dl(1,j)+dl(4,j)
          ee(2,i)=ds(j)*(ur(3)-ul(3))-s_*dl(3,j)+dl(6,j)
        enddo
        do j=1,4   ! right: y1..y3 -> col 3+j, p_M -> col 8
          i=merge(3+j,8,j<=3)
          ee(1,i)=s_*dr(1,j)-dr(4,j)
          ee(2,i)=s_*dr(3,j)-dr(6,j)
          if(j<=3)fw(:,3+j)=dr(4:6,j)
        enddo
        fv(:,2)=dr(4:6,4)
      endif
      ! solve E_v X = -E_W (Gaussian elimination with partial pivoting, nv x nv, 6 rhs)
      mm(1:nv,1:nv)=ee(1:nv,7:6+nv);rhs(1:nv,:)=-ee(1:nv,1:6)
      do k=1,nv
        r=k-1+maxloc(abs(mm(k:nv,k)),1)
        piv=mm(r,k)
        if(.not.(abs(piv)>0.0_wp).or..not.ieee_is_finite(piv))then
          istat=1629;return
        endif
        if(r/=k)then
          tmp(1:nv)=mm(k,1:nv);mm(k,1:nv)=mm(r,1:nv);mm(r,1:nv)=tmp(1:nv)
          tmp(1:6)=rhs(k,:);rhs(k,:)=rhs(r,:);rhs(r,:)=tmp(1:6)
        endif
        do i=k+1,nv
          h=mm(i,k)/piv
          mm(i,k:nv)=mm(i,k:nv)-h*mm(k,k:nv)
          rhs(i,:)=rhs(i,:)-h*rhs(k,:)
        enddo
      enddo
      do k=nv,1,-1
        rhs(k,:)=(rhs(k,:)-matmul(mm(k,k+1:nv),rhs(k+1:nv,:)))/mm(k,k)
      enddo
      ! condition guard: a numerically singular E_v gives non-finite or huge sensitivities
      if(.not.all(ieee_is_finite(rhs(1:nv,:))))then
        istat=1629;return
      endif
      jac=fw+matmul(fv(:,1:nv),rhs(1:nv,:))
      istat=0
      if(.not.all(ieee_is_finite(jac)))istat=1625
      return
900   nz_frozen=0;istat=1625
    end subroutine t1s_ijac
    subroutine t1s_col(side,k,w0,qv0,z0,h0,base,thl_,thr_,d,code)
      !! derivative of the elementary map of one side w.r.t. variable k (1..3: the cell
      !! state component, 4: the pressure unknown, 5: z) at the base point. Stencils,
      !! in order, until every sample is admissible: central h0, h0/4, 4 h0; then the
      !! second-order one-sided stencil on the admissible side. A sample that the
      !! closures refuse is never replaced by an invented state.
      integer,intent(in)::side,k
      real(wp),intent(in)::w0(3),qv0,z0,h0,base(6),thl_,thr_
      real(wp),intent(out)::d(6)
      integer,intent(out)::code
      real(wp)::hh,s1(6),s2(6),s3(6),fac(3)
      real(wp),parameter::fx(6)=[0.0625_wp,16.0_wp,0.5_wp,2.0_wp,0.015625_wp,64.0_wp]
      integer::m,c1,c2,c3
      fac=[1.0_wp,0.25_wp,4.0_wp]
      code=1;d=0
      do m=1,3
        hh=h0*fac(m)
        call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,+hh,s1,c1);call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,-hh,s2,c2)
        if(c1==0.and.c2==0)then
          d=(s1-s2)/(2*hh);code=0;return
        endif
      enddo
      hh=h0
      call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,+hh,s1,c1)
      if(c1==0)then
        call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,+2*hh,s3,c3)
        if(c3==0)then
          d=(-3*base+4*s1-s3)/(2*hh);code=0;return
        endif
      endif
      call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,-hh,s2,c2)
      if(c2==0)then
        call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,-2*hh,s3,c3)
        if(c3==0)then
          d=(3*base-4*s2+s3)/(2*hh);code=0;return
        endif
      endif
      ! Round 20261122 (after T95_dt0.0625 failed at 68.51 s, status 73): near alpha ~ 1e-14
      ! the closure refuses ISOLATED samples (derivative consistency test of the riser
      ! closure), so every stencil above can be hit. Further step sizes are tried ONLY
      ! after all of the above failed (every previously successful path is unchanged):
      ! central, then one-sided second order, at h0*{1/16, 16, 1/2, 2, 1/64, 64}.
      do m=1,6
        hh=h0*fx(m)
        call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,+hh,s1,c1);call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,-hh,s2,c2)
        if(c1==0.and.c2==0)then
          d=(s1-s2)/(2*hh);code=0;return
        endif
        if(c1==0)then
          call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,+2*hh,s3,c3)
          if(c3==0)then
            d=(-3*base+4*s1-s3)/(2*hh);code=0;return
          endif
        endif
        if(c2==0)then
          call t1s_sample(side,k,w0,qv0,z0,thl_,thr_,-2*hh,s3,c3)
          if(c3==0)then
            d=(3*base-4*s2+s3)/(2*hh);code=0;return
          endif
        endif
      enddo
    end subroutine t1s_col
    subroutine t1s_sample(side,k,w0,qv0,z0,thl_,thr_,dh,o6,c)
      !! one sample of the elementary map of one side with variable k displaced by dh
      integer,intent(in)::side,k
      real(wp),intent(in)::w0(3),qv0,z0,thl_,thr_,dh
      real(wp),intent(out)::o6(6)
      integer,intent(out)::c
      real(wp)::ww(3),qq,zz,uu(3),ff(3)
      ww=w0;qq=qv0;zz=z0;o6=0
      select case(k)
      case(1:3);ww(k)=w0(k)+dh
      case(4);qq=qv0+dh
      case(5);zz=z0+dh
      end select
      if(k==2.and.ww(2)<=0.0_wp)then
        c=1;return
      endif
      call t1s_side(side,ww,qq,zz,thl_,thr_,uu,ff,c)
      o6=[uu,ff]
    end subroutine t1s_sample
    subroutine t1s_solve2r(z,qwarm,qg0,x,y,thl_,thr_,q,o,ust,istat)
      !! H4 inner solve at fixed z with deterministic restarts: warm start (last
      !! solved bracket end), then the cell pressures, then the G0 solution. A
      !! Newton stall at a local minimum of |res| is not taken as non-existence.
      real(wp),intent(in)::z,qwarm(2),qg0(2),x(3),y(3),thl_,thr_
      real(wp),intent(out)::q(2),o(12),ust(3,3)
      integer,intent(out)::istat
      real(wp)::v(6),f(3)
      integer::c
      q=qwarm
      call t1s_solve2(4,z,x,y,thl_,thr_,q,o,ust,istat)
      if(istat/=0)then
        call t1_flux(x,thl_,id_left,f,v,c);q(1)=v(4)
        call t1_flux(y,thr_,id_right,f,v,c);q(2)=v(4)
        call t1s_solve2(4,z,x,y,thl_,thr_,q,o,ust,istat)
      endif
      if(istat/=0)then
        q=qg0
        call t1s_solve2(4,z,x,y,thl_,thr_,q,o,ust,istat)
      endif
      if(istat==0)then
        zsol=z;qsol=q
      endif
    end subroutine t1s_solve2r
    subroutine t1s_solve2(cfgn,z,x,y,thl_,thr_,q,o,ust,istat)
      !! Inner Newton on q=(p_L*|p_L1, p_M) for the liquid-flux and momentum conditions
      !! (cfgn=4: F1,F3 continuous at fixed z; cfgn=7: Rankine-Hugoniot of the pipe
      !! accumulation front against U* = alpha=0 endpoint). o = [Fg_L1|L*, Fg(U_L), F1_L,
      !! ..] see t1s_res. Convergence: max|res|/scale < 1e-14, or stagnation (< 2x
      !! reduction) below junction_seal_face_tol.
      integer,intent(in)::cfgn
      real(wp),intent(in)::z,x(3),y(3),thl_,thr_
      real(wp),intent(inout)::q(2)
      real(wp),intent(out)::o(12),ust(3,3)
      integer,intent(out)::istat
      real(wp)::rr(2),rn(2),jm(2,2),det,ds(2),qn(2),h,lam,sc2(2),on(12),un(3,3),rnow,rprev
      real(wp)::sv(2)
      integer::it,j,k,code
      istat=1625
      sv=ieee_value(0.0_wp,ieee_quiet_nan);rnow=sv(1);it=0
      junction_seal_inner_last=[0.0_wp,rnow,sv,0.0_wp,z,q]
      call t1s_res(cfgn,z,x,y,thl_,thr_,q,rr,o,ust,code)
      if(code/=0)return
      sc2=[max(abs(o(1)),1e-8_wp),this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)*q(1)]
      if((cfgn==8.or.(cfgn==9.and.rev_lliq)).and.trim(this%cfg%junction_seal_flux_scale)=='ACOUSTIC')then
        ! Round 27 (opt-in, see module_config): liquid-left seal, r1 on the pressure-equivalent scale P/c_l of
        ! the liquid acoustic wave (c_l = sqrt(pi_P) nCl in these units), the round-off floor of F1 at reversal
        sc2(1)=max(sc2(1),sc2(2)/(sqrt(this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2))*this%cfg%nCl))
      endif
      rprev=huge(1.0_wp)
      do it=1,40
        rnow=maxval(abs(rr)/sc2)
        if(rnow<1e-14_wp.or.(rnow<this%cfg%junction_seal_face_tol.and.rnow>0.5_wp*rprev))then
          junction_seal_inner_last=[real(it,wp),rnow,sv,merge(1.0_wp,2.0_wp,rnow<1e-14_wp),z,q]
          istat=0;return
        endif
        do j=1,2
          qn=q;h=1e-7_wp*max(abs(q(j)),1.0_wp);qn(j)=q(j)+h
          call t1s_res(cfgn,z,x,y,thl_,thr_,qn,rn,on,un,code)
          if(code/=0)then
            qn(j)=q(j)-h
            call t1s_res(cfgn,z,x,y,thl_,thr_,qn,rn,on,un,code)
            if(code/=0)return
            jm(:,j)=(rr-rn)/h
          else
            jm(:,j)=(rn-rr)/h
          endif
        enddo
        det=jm(1,1)*jm(2,2)-jm(1,2)*jm(2,1)
        block
          real(wp)::ms(2,2),fro,dd
          ms(1,:)=jm(1,:)/sc2(1)*[max(abs(q(1)),1.0_wp),max(abs(q(2)),1.0_wp)]
          ms(2,:)=jm(2,:)/sc2(2)*[max(abs(q(1)),1.0_wp),max(abs(q(2)),1.0_wp)]
          fro=sum(ms**2);dd=abs(ms(1,1)*ms(2,2)-ms(1,2)*ms(2,1))
          sv(2)=sqrt(0.5_wp*(fro+sqrt(max(fro*fro-4*dd*dd,0.0_wp))))
          sv(1)=dd/max(sv(2),tiny(1.0_wp))
        end block
        if(.not.ieee_is_finite(det).or.det==0.0_wp)then
          istat=1622;return
        endif
        ds=-[jm(2,2)*rr(1)-jm(1,2)*rr(2),-jm(2,1)*rr(1)+jm(1,1)*rr(2)]/det
        lam=1.0_wp
        do k=1,30
          qn=q+lam*ds
          call t1s_res(cfgn,z,x,y,thl_,thr_,qn,rn,on,un,code)
          if(code==0)then
            if(maxval(abs(rn)/sc2)<maxval(abs(rr)/sc2))exit
          endif
          lam=0.5_wp*lam
        enddo
        if(k>30)then
          ! no decrease is possible: accepted only at the round-off floor of the
          ! closures (below junction_seal_face_tol), otherwise a failure
          if(rnow<this%cfg%junction_seal_face_tol)then
            junction_seal_inner_last=[real(it,wp),rnow,sv,3.0_wp,z,q]
            istat=0;return
          endif
          junction_seal_inner_last=[real(it,wp),rnow,sv,0.0_wp,z,q]
          istat=1623;return
        endif
        rprev=rnow
        q=qn;rr=rn;o=on;ust=un
      enddo
      istat=1624
    end subroutine t1s_solve2
    subroutine t1s_res(cfgn,z,x,y,thl_,thr_,q,res,o,ust,code)
      !! o(1)=F1 left, o(2)=Fg left, o(3)=F3 left, o(4)=F1 right, o(5)=Fg right, o(6)=s;
      !! ust = [U_L* | U_L1, U_R* | U*, U_M]
      integer,intent(in)::cfgn
      real(wp),intent(in)::z,x(3),y(3),thl_,thr_,q(2)
      real(wp),intent(out)::res(2),o(12),ust(3,3)
      integer,intent(out)::code
      real(wp)::ul1(3),um(3),urs(3),f1(3),f2(3),v(6),s_,pend
      res=huge(1.0_wp);o=0;ust=0
      junction_seal_res_calls=junction_seal_res_calls+1
      if(cfgn==9)then
        ! Round 27.3, reverse transmission at fixed strength z of the LEFT kinematic wave (alpha_L* = z**2):
        !  pipe:  U_L1 = 1-wave(U_L; p_L*), U_L* = kinematic curve of the pipe closure from U_L1 to alpha = z**2;
        !  riser: U_M = 3-wave(U_R; p_M), no kinematic wave (it would travel into the pipe).
        ! res = [F1(U_L*) - F1(U_M), F3(U_L*) - F3(U_M)]; o(2) = Fg(U_L*), o(5) = Fg(U_M). ust = [U_L*, U_M, U_M].
        if(rev_lliq)then
          call liq_wave1(x,q(1),ul1,f1);code=merge(0,-9,ul1(1)>0.0_wp)
        else
          call t1s_curvep(x,thl_,rev_idl,1,q(1),ul1,code)
        endif
        if(code/=0)then
          junction_seal_res_fail=[1.0_wp,real(code,wp),x(2)];return
        endif
        call t1s_curvez(ul1,thl_,rev_idl,z,urs,code,pend)
        if(code/=0)then
          junction_seal_res_fail=[3.0_wp,real(code,wp),ul1(2)];return
        endif
        call t1_flux(urs,thl_,rev_idl,f1,v,code)
        if(code/=0)then
          junction_seal_res_fail=[4.0_wp,real(code,wp),urs(2)];return
        endif
        call t1s_curvep(y,thr_,id_right,3,q(2),um,code)
        if(code/=0)then
          junction_seal_res_fail=[2.0_wp,real(code,wp),y(2)];return
        endif
        call t1_flux(um,thr_,id_right,f2,v,code)
        if(code/=0)then
          junction_seal_res_fail=[5.0_wp,real(code,wp),um(2)];return
        endif
        res=[f1(1)-f2(1),f1(3)-f2(3)]
        o(1:3)=[f1(1),f1(2),f1(3)];o(4:5)=[f2(1),f2(2)];o(6)=0.0_wp;o(7)=f2(3);o(8)=v(4)
        ust(:,1)=urs;ust(:,2)=um;ust(:,3)=um
        return
      endif
      if(cfgn==8)then
        call liq_wave1(x,q(1),ul1,f1);code=merge(0,-9,ul1(1)>0.0_wp)
      else
        call t1s_curvep(x,thl_,id_left,1,q(1),ul1,code)
      endif
      if(code/=0)then
        junction_seal_res_fail=[1.0_wp,real(code,wp),x(2)];return
      endif
      call t1s_curvep(y,thr_,id_right,3,q(2),um,code)
      if(code/=0)then
        junction_seal_res_fail=[2.0_wp,real(code,wp),y(2)];return
      endif
      call t1s_curvez(um,thr_,id_right,z,urs,code,pend)
      if(code/=0)then
        junction_seal_res_fail=[3.0_wp,real(code,wp),um(2)];return
      endif
      if(cfgn/=8)call t1_flux(ul1,thl_,id_left,f1,v,code)
      if(code/=0)then
        junction_seal_res_fail=[4.0_wp,real(code,wp),ul1(2)];return
      endif
      call t1s_rflux(urs,pend,thr_,f2,code)
      if(code/=0)then
        junction_seal_res_fail=[5.0_wp,real(code,wp),urs(2)];return
      endif
      if(cfgn==4.or.cfgn==8)then
        s_=0
        res=[f1(1)-f2(1),f1(3)-f2(3)]
      else
        s_=f1(2)/ul1(2)
        res=[s_*(urs(1)-ul1(1))-(f2(1)-f1(1)),s_*(urs(3)-ul1(3))-(f2(3)-f1(3))]
      endif
      o(1:3)=[f1(1),f1(2),f1(3)];o(4:5)=[f2(1),f2(2)];o(6)=s_;o(7)=f2(3);o(8)=pend
      ust(:,1)=ul1;ust(:,2)=urs;ust(:,3)=um
    end subroutine t1s_res
    subroutine t1s_rflux(u,pz,th,f,code)
      !! Riser-trace flux. With fixed curve steps (well-conditioned mode) a PURE-LIQUID
      !! trace (U2 = 0, alpha = 0 endpoint) uses the curve pressure pz directly:
      !! F = (U3, 0, U3^2/U1 + p) -- the same physical flux as point_state, without
      !! recomputing p from U1 through the liquid EOS (dp/dU1 = c_l^2/(1-alpha) would
      !! turn the round-off of U1 into a pressure quantum of ~5e-12, i.e. ~1e-12 of F3).
      real(wp),intent(in)::u(3),pz,th
      real(wp),intent(out)::f(3)
      integer,intent(out)::code
      real(wp)::v(6)
      if(this%cfg%junction_seal_curve_steps>0.and.u(2)==0.0_wp.and.ieee_is_finite(pz))then
        code=0
        f=[u(3),0.0_wp,u(3)**2/u(1)+this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)*pz]
        if(.not.(u(1)>0.0_wp.and.all(ieee_is_finite(f))))code=-9
        return
      endif
      call t1_flux(u,th,id_right,f,v,code)
    end subroutine t1s_rflux
    subroutine t1s_curvep(u0,th,cid,fam,p1,u1,code)
      !! Round 11 (P1.1): with PIECEWISE and junction_t1_acoustic_substeps = M > 1 the path
      !! p0 -> p1 is split into M equal pressure intervals, each one the PIECEWISE map of
      !! t1s_curvep1 from the state reached so far (Euler on du/dp = r/(grad p . r) with
      !! event location). M -> infinity is the integral curve of the acoustic field: a
      !! reference for the single linearization (M = 1, the PIECEWISE default).
      real(wp),intent(in)::u0(3),th,p1
      integer,intent(in)::cid,fam
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      real(wp)::v(6),f(3),ua(3),p0,dp_,r1(3),r2(3),r3(3),r4(3)
      integer::m,ns
      ns=this%cfg%junction_t1_acoustic_substeps
      if(trim(this%cfg%junction_t1_acoustic_curve)=='INTEGRAL'.and.cid==1)then
        call t1s_curve_int(u0,th,cid,fam,p1,u1,code);return
      endif
      if(ns==1.or.trim(this%cfg%junction_t1_acoustic_curve)/='PIECEWISE')then
        call t1s_curvep1(u0,th,cid,fam,p1,u1,code);return
      endif
      if(ns<0)then
        ! Round 12 (P1.1 cross-check, diagnostic): classical RK4 on du/dp = r/(grad p . r) with
        ! |ns| equal pressure steps and NO event location. A different quadrature of the same
        ! field: fourth order on smooth segments, second order through a C0 switch.
        u1=u0
        call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
        p0=v(4)
        if(p1==p0)return
        dp_=(p1-p0)/real(-ns,wp);ua=u0
        do m=1,-ns
          call t1s_fieldp(ua,th,cid,fam,r1,code);if(code/=0)return
          call t1s_fieldp(ua+0.5_wp*dp_*r1,th,cid,fam,r2,code);if(code/=0)return
          call t1s_fieldp(ua+0.5_wp*dp_*r2,th,cid,fam,r3,code);if(code/=0)return
          call t1s_fieldp(ua+dp_*r3,th,cid,fam,r4,code);if(code/=0)return
          ua=ua+dp_*(r1+2*r2+2*r3+r4)/6.0_wp
        enddo
        u1=ua;return
      endif
      u1=u0
      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
      p0=v(4)
      if(p1==p0)return
      ua=u0
      do m=1,ns
        call t1s_curvep1(ua,th,cid,fam,p0+(p1-p0)*real(m,wp)/real(ns,wp),u1,code);if(code/=0)return
        ua=u1
      enddo
    end subroutine t1s_curvep
    subroutine t1s_curve_int(u0,th,cid,fam,p1,u1,code)
      !! Round 27.5 (junction_t1_acoustic_curve='INTEGRAL', stratified pipe closure): INTEGRAL CURVE of the acoustic field
      !! du/dp = r_fam/(grad p . r_fam) from u0 (pressure p0) to p1, classical RK4 in M equal pressure steps
      !! (M = junction_t1_acoustic_substeps if > 1, else 2; fixed, so the map p1 -> u1 is continuous; RK4 error at the
      !! T3C11 state against 4000 steps: 3.8e-4 (M=1), 2.5e-6 (4), 1.7e-7 (8); the PIECEWISE linearization: 1.6e-2).
      !! The closure is only C0 at its Reynolds switches (Re_g = 2000/2300, Re_l = 2000/2200/2300; t1s_regime), so the
      !! field jumps there. Event location: a sub-step whose end state (or half-step state) lies across a switch is split
      !! at the first crossing (bisection of the RK4 step fraction on the regime indicators); each part uses the field of
      !! its own side. Replaces the single linearization along r(u0) of PIECEWISE, which (i) is not accurate when the
      !! wave is not weak and the closure is strongly nonlinear, and (ii) is discontinuous in p1 when the linear path
      !! crosses a switch an EVEN number of times (|u_g| through zero: Re_g has a V; the start/end sign test misses it),
      !! T3C11 at t = 102.165 s (R27.5, T3C11_102165_ROOT_CAUSE.md). Same closure, same field: no constitutive change.
      real(wp),intent(in)::u0(3),th,p1
      integer,intent(in)::cid,fam
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      real(wp)::v(6),f(3),p0,h,ua(3),ub(3),uh(3),ea(5),eb(5),em(5),es(5),slo,shi,smid,sleft
      real(wp)::elo(5),ehi(5),gl,gh,best,wlo,whi
      integer::m,ns,it,npart,kc,k5,side
      logical::cross
      if(trim(this%cfg%junction_t1_curve_events)=='FROZEN')then
        call t1s_curve_int_frozen(u0,th,cid,fam,p1,u1,code);return
      endif
      u1=u0
      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
      p0=v(4)
      if(p1==p0)return
      ns=this%cfg%junction_t1_acoustic_substeps
      if(ns<=1)ns=2
      h=(p1-p0)/real(ns,wp)
      ua=u0
      curve_int_calls=curve_int_calls+1
      call t1s_regime(ua,th,cid,ea,code);if(code/=0)return
      do m=1,ns
        sleft=1.0_wp
        do npart=1,8
          call t1s_rk4p(ua,sleft*h,th,cid,fam,ub,code,uh);if(code/=0)return
          call t1s_regime(ub,th,cid,eb,code);if(code/=0)return
          cross=any(ea*eb<0.0_wp)
          shi=1.0_wp
          if(.not.cross)then
            ! double crossing inside the sub-step (V of |u| through zero): screened at the Euler half-step state of the
            ! RK4 stage (no extra field evaluation); only then the RK4 half step is computed and tested
            call t1s_regime(uh,th,cid,em,code);if(code/=0)return
            if(any(ea*em<0.0_wp))then
              call t1s_rk4p(ua,0.5_wp*sleft*h,th,cid,fam,uh,code);if(code/=0)return
              call t1s_regime(uh,th,cid,em,code);if(code/=0)return
              if(any(ea*em<0.0_wp))then
                cross=.true.;shi=0.5_wp
              endif
            endif
          endif
          if(.not.cross)exit
          curve_int_events=curve_int_events+1
          ! first crossing in (0, shi]: Illinois (regula falsi) on the indicator of the component that crosses first,
          ! with the bracket kept on the predicate "some indicator has changed sign" (the bracket always holds the
          ! first crossing; the component is re-chosen at every iteration).
          slo=0.0_wp;elo=ea
          if(shi<1.0_wp)then
            ehi=em
          else
            ehi=eb
          endif
          side=0;wlo=1.0_wp;whi=1.0_wp
          do it=1,80
            kc=0;best=2.0_wp
            do k5=1,5
              if(elo(k5)*ehi(k5)<0.0_wp)then
                smid=slo+(shi-slo)*elo(k5)/(elo(k5)-ehi(k5))
                if(smid<best)then
                  best=smid;kc=k5
                endif
              endif
            enddo
            if(kc==0)exit
            gl=elo(kc)*wlo;gh=ehi(kc)*whi
            smid=slo+(shi-slo)*gl/(gl-gh)
            if(.not.(smid>slo.and.smid<shi))smid=0.5_wp*(slo+shi)
            call t1s_rk4p(ua,smid*sleft*h,th,cid,fam,uh,code);if(code/=0)return
            call t1s_regime(uh,th,cid,es,code);if(code/=0)return
            if(any(ea*es<0.0_wp))then
              shi=smid;ehi=es;whi=1.0_wp
              if(side==1)wlo=0.5_wp*wlo   ! the same end replaced twice: Illinois weight on the retained end
              side=1
            else
              slo=smid;elo=es;wlo=1.0_wp
              if(side==-1)whi=0.5_wp*whi
              side=-1
            endif
            if(shi-slo<=8*epsilon(1.0_wp)*shi)exit
          enddo
          ! to just beyond the first crossing with the field of the side left; the rest of the sub-step continues
          call t1s_rk4p(ua,shi*sleft*h,th,cid,fam,uh,code);if(code/=0)return
          ua=uh;sleft=(1.0_wp-shi)*sleft;ub=ua
          call t1s_regime(ua,th,cid,ea,code);if(code/=0)return
          eb=ea
          if(.not.(sleft>0.0_wp))exit
        enddo
        ua=ub;ea=eb
      enddo
      u1=ua
    end subroutine t1s_curve_int
    subroutine t1s_curve_int_frozen(u0,th,cid,fam,p1,u1,code)
      !! R27.8 (junction_t1_curve_events='FROZEN'): integral curve of the acoustic field du/dp of family fam from u0 to
      !! p1 with EXPLICIT location of the closure events. In each RK4 sub-step the Reynolds pieces of the sub-step start
      !! are frozen (strat_piece_freeze): the four stages and the regime indicators use the smooth extension of that
      !! branch, so the sub-step end state and the indicators are smooth functions of the step fraction. The first
      !! indicator zero is bracketed (end-state sign change, or the half-step screen for a double crossing of the smooth
      !! extension) and located by Illinois on that smooth map; the integration stops just beyond it and restarts with
      !! the pieces of the new side. Sub-step ends are at p0 + m (p1 - p0)/M (M = substeps if > 1, else 2). At an event
      !! the closure is C0, so both pieces give the same state up to round-off; the indicators of that state evaluated
      !! with the two pieces can then differ in sign by ~1e-10 (velocity recovery). The pieces and the reference signs
      !! are therefore EVENT-DRIVEN: after an event they are taken from the bracket end beyond the crossing (ehi), never
      !! re-read from the ambiguous state.
      !! Direction test at each single-switch event (rates of the switched indicator e_k along the two one-sided fields,
      !! the SAME smooth indicator extension for both, so that only the field differs): the field du/dp is
      !! discontinuous across a C0 switch (it depends on closure derivatives). If the field of the new side points away
      !! from the switch, the crossing is transversal (new side). If both fields point at it, the curve is the Filippov
      !! sliding solution along e_k = 0, du/dp = fa + lam (fb - fa), lam = ra/(ra - rb) in [0,1] (de_k/dp = 0); it is
      !! the limit of every smoothing of the switch of vanishing width, and the event loop would otherwise alternate
      !! without end (K8_T3C11 at 572.15 s, M = 4, Re_g = 2300). Sliding ends where lam leaves [0,1] (one field turns
      !! away; located by bisection of the sliding fraction) and continues on that side. If both fields point back to
      !! the old side (grazing), the old side continues. Codes: -11 more than 16 events in a sub-step; -12 another
      !! switch crossed while sliding or degenerate rates (reported, never hidden).
      !! Evaluability of the frozen extension: the piece extensions are defined only near their Reynolds ranges; when the
      !! full sub-step is not evaluable the step fraction is contracted dyadically and the event is located on the same
      !! map (see the contraction block; counters acoustic_curve_step_contractions_and_parts).
      !! Round-off band of a switch the curve starts on: after an event the state lies ON the switch, and the indicator
      !! of that component there is pure recovery noise (measured ~5e-11 in Re units at K8_T3C11, 572.15 s). Its sign is
      !! therefore taken from the direction decision, and a new crossing of THAT component counts only once the indicator
      !! leaves the band |e| <= tau = 1e-9 x 2300 (Re units; ~4e4 x the measured noise; location error <= tau/|de/dp|,
      !! ~3e-12 in p there). Without it, a sub-step that also crosses the V of Re (u_g through zero) brackets a spurious
      !! zero at s ~ 1e-14 and repeats it up to code -11 (59 463 of 124 880 events of the FE2 reproducer).
      real(wp),intent(in)::u0(3),th,p1
      integer,intent(in)::cid,fam
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      real(wp)::v(6),f(3),p0,pa,pe,dp,ua(3),ub(3),uh(3),ea(5),eb(5),em(5),es(5),elo(5),ehi(5)
      real(wp)::slo,shi,smid,best,gl,gh,wlo,whi,dl,ra,rb,sb,lmn,lmx,lend,fs(3),sfr
      integer::m,ns,npart,it,kc,k5,side,kcs,nk,pza(3),pzb(3),code0
      logical::cross,slide,adapt,refine,locc
      integer::kon,nev,nlim,code1,it2
      real(wp)::son,tau,hcur,sc
      u1=u0
      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
      p0=v(4)
      if(p1==p0)return
      ns=this%cfg%junction_t1_acoustic_substeps
      if(ns<=1)ns=2
      refine=trim(this%cfg%junction_t1_curve_step)=='REFINE'
      locc=trim(this%cfg%junction_t1_event_locate)=='CONTRACT'
      if(refine)ns=ns*curve_m_mult
      curve_int_calls=curve_int_calls+1
      ! junction_t1_curve_step='ADAPTIVE': inside each sub-step the RK4 steps are error controlled (t1s_adapt_h); the
      ! limit of 16 events per sub-step (-11) is then counted on events, and -13 bounds the number of steps
      adapt=trim(this%cfg%junction_t1_curve_step)=='ADAPTIVE'
      nlim=merge(200000,17,adapt);nev=0;hcur=(p1-p0)/real(ns,wp)
      ! forward-difference step of the indicator rates, in the integration direction
      dl=sign(1e-6_wp*abs(p1-p0)/real(ns,wp),p1-p0)
      slide=.false.;kcs=0;pza=-1;pzb=-1;sb=1.0_wp
      kon=0;son=1.0_wp;tau=1e-9_wp*2300.0_wp
      ua=u0;pa=p0
      strat_piece_freeze=-1
      call t1s_regime(ua,th,cid,ea,code);if(code/=0)return
      do m=1,ns
        pe=p0+real(m,wp)*(p1-p0)/real(ns,wp)
        if(m==ns)pe=p1
        do npart=1,nlim
          if(npart==nlim)then
            strat_piece_freeze=-1;code=merge(-13,-11,adapt);return
          endif
          dp=pe-pa
          if(dp==0.0_wp)exit
          if(slide)then
            ! Filippov sliding along e_kcs = 0 to the sub-step end
            call t1s_rk4s(ua,dp,th,cid,fam,pza,pzb,kcs,dl,ub,lmn,lmx,code)
            if(code==0)call t1s_frz_sfield(ub,th,cid,fam,pza,pzb,kcs,dl,fs,lend,code)
            if(code==0)then
              strat_piece_freeze=pza;call t1s_regime(ub,th,cid,eb,code)
            endif
            if(code/=0)then
              strat_piece_freeze=-1;return
            endif
            do k5=1,5
              if(k5/=kcs.and.xcr(ea,eb,k5,kon,tau))then
                strat_piece_freeze=-1;code=-12;return
              endif
            enddo
            if(min(lmn,lend)>=0.0_wp.and.max(lmx,lend)<=1.0_wp)then
              curve_int_slide_steps=curve_int_slide_steps+1
              eb(kcs)=ea(kcs);kon=kcs;son=sign(1.0_wp,ea(kcs));strat_piece_freeze=-1;ua=ub;pa=pe;ea=eb;exit
            endif
            ! one field turns away inside the sub-step: largest sliding fraction with lambda in [0,1]
            slo=0.0_wp;shi=1.0_wp
            do it=1,60
              smid=0.5_wp*(slo+shi)
              call t1s_rk4s(ua,smid*dp,th,cid,fam,pza,pzb,kcs,dl,uh,lmn,lmx,code)
              if(code==0)call t1s_frz_sfield(uh,th,cid,fam,pza,pzb,kcs,dl,fs,lend,code)
              if(code/=0)then
                strat_piece_freeze=-1;return
              endif
              if(min(lmn,lend)>=0.0_wp.and.max(lmx,lend)<=1.0_wp)then
                slo=smid
              else
                shi=smid
              endif
              if(shi-slo<=8*epsilon(1.0_wp)*shi)exit
            enddo
            call t1s_rk4s(ua,shi*dp,th,cid,fam,pza,pzb,kcs,dl,uh,lmn,lmx,code)
            if(code==0)call t1s_frz_sfield(uh,th,cid,fam,pza,pzb,kcs,dl,fs,lend,code)
            if(code/=0)then
              strat_piece_freeze=-1;return
            endif
            ! lam < 0: the old-side field turned away (old side); lam > 1: the new-side field turned away (new side)
            strat_piece_freeze=merge(pza,pzb,lend<0.5_wp)
            call t1s_regime(uh,th,cid,ea,code)
            strat_piece_freeze=-1
            if(code/=0)return
            son=merge(-sb,sb,lend<0.5_wp);kon=kcs;ea(kcs)=son*max(abs(ea(kcs)),tau)
            curve_int_slide_exits=curve_int_slide_exits+1
            slide=.false.;ua=uh;pa=pa+shi*dp
            cycle
          endif
          ! pieces from the reference signs ea (initial state, or the bracket end beyond the last event)
          strat_piece_freeze=[merge(0,merge(2,1,ea(5)>0.0_wp),ea(3)<0.0_wp), &
                              merge(0,merge(2,1,ea(2)>0.0_wp),ea(1)<0.0_wp), &
                              merge(0,merge(2,1,ea(4)>=0.0_wp),ea(3)<=0.0_wp)]
          if(adapt)then
            ! error-controlled step dp (|dp| <= |pe - pa|) of the frozen field; the event logic below runs on its map
            ! (ub, uh = RK4(ua, dp) and its stage-2 point, already computed there)
            call t1s_adapt_h(ua,pe-pa,hcur,th,cid,fam,dp,ub,uh,code)
            if(code/=0)then
              strat_piece_freeze=-1;return
            endif
          else
            call t1s_rk4p(ua,dp,th,cid,fam,ub,code,uh)
          endif
          if(code==0)call t1s_regime(ub,th,cid,eb,code)
          sfr=1.0_wp
          if(code/=0)then
            ! R27.8 (KE_T3C11, 47.136 s): the frozen piece is not evaluable at a stage of the full step. The turbulent
            ! and interpolated wall-friction formulas have no meaning far below their Reynolds range (the interpolation
            ! turns negative below Re ~ 1.3e3, the explicit turbulent law fails at small Re), which a long step reaches
            ! when Re_g runs down its V towards u_g = 0, beyond the switch it has crossed. The step fraction is
            ! contracted dyadically to the largest evaluable one, and the crossing is bracketed and located on the SAME
            ! map s -> RK4(ua, s dp): the event and the state at it are those of the full step. Unchanged (bitwise)
            ! whenever the full step is evaluable; only a former failure takes this branch. The contraction is used
            ! ONLY to bracket an event: without a crossing before the evaluable fraction the original failure is
            ! returned (as before), so the partition of the integration never depends on where evaluability ends.
            code0=code
            do it=1,40
              sfr=0.5_wp*sfr
              call t1s_rk4p(ua,sfr*dp,th,cid,fam,ub,code,uh)
              if(code==0)call t1s_regime(ub,th,cid,eb,code)
              if(code==0)exit
            enddo
            if(code/=0)then
              strat_piece_freeze=-1;code=code0;call t1s_refine_raise();return
            endif
            curve_int_contractions=curve_int_contractions+1
          endif
          cross=any([(xcr(ea,eb,k5,kon,tau),k5=1,5)])
          shi=sfr;ehi=eb
          if(.not.cross)then
            call t1s_regime(uh,th,cid,em,code)
            if(code==0.and.any([(xcr(ea,em,k5,kon,tau),k5=1,5)]))then
              call t1s_rk4p(ua,0.5_wp*sfr*dp,th,cid,fam,uh,code)
              if(code==0)call t1s_regime(uh,th,cid,em,code)
              if(code==0.and.any([(xcr(ea,em,k5,kon,tau),k5=1,5)]))then
                cross=.true.;shi=0.5_wp*sfr;ehi=em
              endif
            endif
            if(code/=0)then
              if(sfr<1.0_wp)then
                code=code0;call t1s_refine_raise()
              endif
              strat_piece_freeze=-1;return
            endif
          endif
          if(.not.cross)then
            if(kon>0)then
              if(abs(eb(kon))>tau)then
                kon=0
              else
                eb(kon)=son*tau
              endif
            endif
            if(sfr<1.0_wp)then
              ! no crossing before the evaluable fraction: the full step stays a failure (unchanged behaviour)
              curve_int_contract_parts=curve_int_contract_parts+1
              strat_piece_freeze=-1;code=code0;call t1s_refine_raise();return
            endif
            if(adapt.and.dp/=pe-pa)then
              ! an error-controlled step short of the sub-step end: the next step starts here
              strat_piece_freeze=-1;ua=ub;pa=pa+dp;ea=eb;cycle
            endif
            strat_piece_freeze=-1;ua=ub;pa=pe;ea=eb;exit
          endif
          curve_int_events=curve_int_events+1
          nev=nev+1
          if(adapt.and.nev>16)then
            strat_piece_freeze=-1;code=-11;return
          endif
          slo=0.0_wp;elo=ea;side=0;wlo=1.0_wp;whi=1.0_wp
          do it=1,80
            kc=0;best=2.0_wp
            do k5=1,5
              if(xcr(elo,ehi,k5,kon,tau))then
                smid=slo+(shi-slo)*elo(k5)/(elo(k5)-ehi(k5))
                if(smid<best)then
                  best=smid;kc=k5
                endif
              endif
            enddo
            if(kc==0)exit
            gl=elo(kc)*wlo;gh=ehi(kc)*whi
            smid=slo+(shi-slo)*gl/(gl-gh)
            if(.not.(smid>slo.and.smid<shi))smid=0.5_wp*(slo+shi)
            call t1s_rk4p(ua,smid*dp,th,cid,fam,uh,code)
            if(code==0)call t1s_regime(uh,th,cid,es,code)
            if(code/=0.and.locc)then
              ! R27.8 (junction_t1_event_locate='CONTRACT', KR_T4C07_N51_DT4 at 674.10 s): the full step is evaluable
              ! and brackets a crossing, but a trial fraction is not: its RK4 stage 4 takes the frozen turbulent pieces
              ! down the V of Re_g towards u_g = 0, far below their Reynolds range (code 14 of the root search). As in
              ! the step contraction above, the fraction is contracted dyadically towards slo to the largest evaluable
              ! one on the SAME map s -> RK4(ua, s dp); the location continues there ONLY if the crossing is bracketed
              ! before it. Otherwise the original failure is returned, so the event never depends on where
              ! evaluability ends. Unchanged (bitwise) whenever every trial fraction is evaluable.
              code1=code;sc=smid
              do it2=1,40
                sc=slo+0.5_wp*(sc-slo)
                call t1s_rk4p(ua,sc*dp,th,cid,fam,uh,code)
                if(code==0)call t1s_regime(uh,th,cid,es,code)
                if(code==0)exit
              enddo
              if(code==0.and.any([(xcr(ea,es,k5,kon,tau),k5=1,5)]))then
                smid=sc;curve_loc_contractions=curve_loc_contractions+1
              else
                code=code1;curve_loc_failures=curve_loc_failures+1
              endif
            endif
            if(code/=0)then
              strat_piece_freeze=-1;return
            endif
            if(any([(xcr(ea,es,k5,kon,tau),k5=1,5)]))then
              shi=smid;ehi=es;whi=1.0_wp
              if(side==1)wlo=0.5_wp*wlo
              side=1
            else
              slo=smid;elo=es;wlo=1.0_wp
              if(side==-1)whi=0.5_wp*whi
              side=-1
            endif
            if(shi-slo<=8*epsilon(1.0_wp)*shi)exit
          enddo
          ! just beyond the first event with the frozen (pre-event) branch; the closure is C0 there
          call t1s_rk4p(ua,shi*dp,th,cid,fam,uh,code)
          if(code/=0)then
            strat_piece_freeze=-1;return
          endif
          ! direction test at a single-switch event: rates of e_kcs along the old-side (pza) and new-side (pzb) fields,
          ! both with the old-side indicator extension
          pza=strat_piece_freeze;pzb=frz_pieces(ehi)
          nk=0;kcs=0
          do k5=1,5
            if(xcr(ea,ehi,k5,kon,tau))then
              nk=nk+1;kcs=k5
            endif
          enddo
          if(nk==1.and.any(pza/=pzb))then
            sb=sign(1.0_wp,ehi(kcs))
            call t1s_frz_rate(uh,th,cid,fam,pza,pza,kcs,dl,fs,ra,code)
            if(code==0)call t1s_frz_rate(uh,th,cid,fam,pzb,pza,kcs,dl,fs,rb,code)
            if(code/=0)then
              strat_piece_freeze=-1;return
            endif
            if(rb*sb>0.0_wp)then
              ! transversal: new side
              curve_int_transversal=curve_int_transversal+1
              curve_int_trans_rmin=min(curve_int_trans_rmin,abs(ra)*abs(pe-pa))
            else if(ra*sb>0.0_wp)then
              slide=.true.;curve_int_slides=curve_int_slides+1   ! both fields point at the switch
            else
              ! grazing: both fields point back to the old side
              ehi(kcs)=-ehi(kcs);curve_int_grazes=curve_int_grazes+1
              curve_int_graze_ramax=max(curve_int_graze_ramax,abs(ra)*abs(pe-pa))
              curve_int_graze_rmax=max(curve_int_graze_rmax,min(abs(ra),abs(rb))/max(abs(ra),abs(rb),tiny(1.0_wp)))
            endif
          endif
          ! the component switched becomes the one the next part starts on (sign from the decision)
          if(nk==1)then
            kon=kcs;son=sign(1.0_wp,ehi(kcs));ehi(kcs)=son*max(abs(ehi(kcs)),tau)
          else
            kon=0
          endif
          strat_piece_freeze=-1
          ua=uh;pa=pa+shi*dp;ea=ehi
        enddo
      enddo
      strat_piece_freeze=-1
      u1=ua
    end subroutine t1s_curve_int_frozen
    pure function frz_pieces(e) result(pz)
      !! Reynolds pieces [liquid shear, gas shear, u_i] (0 laminar, 1 interpolation, 2 turbulent) from the indicators
      real(wp),intent(in)::e(5)
      integer::pz(3)
      pz=[merge(0,merge(2,1,e(5)>0.0_wp),e(3)<0.0_wp), merge(0,merge(2,1,e(2)>0.0_wp),e(1)<0.0_wp), &
          merge(0,merge(2,1,e(4)>=0.0_wp),e(3)<=0.0_wp)]
    end function frz_pieces
    pure logical function xcr(ref,val,k,kon,tau) result(c)
      !! sign change of indicator k between the reference ref and val; for the component kon the current part of the
      !! FROZEN curve starts on, only outside its round-off band tau (see t1s_curve_int_frozen)
      real(wp),intent(in)::ref(5),val(5),tau
      integer,intent(in)::k,kon
      c=ref(k)*val(k)<0.0_wp
      if(c.and.k==kon)c=abs(val(k))>tau
    end function xcr
    subroutine t1s_frz_rate(u,th,cid,fam,pzf,pze,kc,dl,du,r,code)
      !! field du/dp of family fam with the pieces pzf, and the rate de_kc/ds along it in the integration direction
      !! (forward difference over |dl| of the indicator extension pze, the same at both points)
      real(wp),intent(in)::u(3),th,dl
      integer,intent(in)::cid,fam,pzf(3),pze(3),kc
      real(wp),intent(out)::du(3),r
      integer,intent(out)::code
      real(wp)::e0(5),e1(5)
      r=0.0_wp
      strat_piece_freeze=pzf
      call t1s_fieldp(u,th,cid,fam,du,code);if(code/=0)return
      strat_piece_freeze=pze
      call t1s_regime(u,th,cid,e0,code);if(code/=0)return
      call t1s_regime(u+dl*du,th,cid,e1,code);if(code/=0)return
      r=(e1(kc)-e0(kc))/abs(dl)
    end subroutine t1s_frz_rate
    subroutine t1s_frz_sfield(u,th,cid,fam,pza,pzb,kc,dl,fs,lam,code)
      !! Filippov sliding field on e_kc = 0: fs = fa + lam (fb - fa), lam = ra/(ra - rb)
      real(wp),intent(in)::u(3),th,dl
      integer,intent(in)::cid,fam,pza(3),pzb(3),kc
      real(wp),intent(out)::fs(3),lam
      integer,intent(out)::code
      real(wp)::fa(3),fb(3),ra,rb
      lam=0.0_wp;fs=0.0_wp
      call t1s_frz_rate(u,th,cid,fam,pza,pza,kc,dl,fa,ra,code);if(code/=0)return
      call t1s_frz_rate(u,th,cid,fam,pzb,pza,kc,dl,fb,rb,code);if(code/=0)return
      if(.not.(abs(ra-rb)>0.0_wp))then
        code=-12;return
      endif
      lam=ra/(ra-rb)
      fs=fa+lam*(fb-fa)
    end subroutine t1s_frz_sfield
    subroutine t1s_rk4s(uu,dp,th,cid,fam,pza,pzb,kc,dl,un,lmn,lmx,c)
      !! one classical RK4 step of the Filippov sliding field; lmn/lmx = extreme lam of the four stages
      real(wp),intent(in)::uu(3),dp,th,dl
      integer,intent(in)::cid,fam,pza(3),pzb(3),kc
      real(wp),intent(out)::un(3),lmn,lmx
      integer,intent(out)::c
      real(wp)::k1(3),k2(3),k3(3),k4(3),l
      un=uu;lmn=0.0_wp;lmx=0.0_wp
      call t1s_frz_sfield(uu,th,cid,fam,pza,pzb,kc,dl,k1,l,c);if(c/=0)return
      lmn=l;lmx=l
      call t1s_frz_sfield(uu+0.5_wp*dp*k1,th,cid,fam,pza,pzb,kc,dl,k2,l,c);if(c/=0)return
      lmn=min(lmn,l);lmx=max(lmx,l)
      call t1s_frz_sfield(uu+0.5_wp*dp*k2,th,cid,fam,pza,pzb,kc,dl,k3,l,c);if(c/=0)return
      lmn=min(lmn,l);lmx=max(lmx,l)
      call t1s_frz_sfield(uu+dp*k3,th,cid,fam,pza,pzb,kc,dl,k4,l,c);if(c/=0)return
      lmn=min(lmn,l);lmx=max(lmx,l)
      un=uu+dp*(k1+2*k2+2*k3+k4)/6.0_wp
    end subroutine t1s_rk4s
    subroutine t1s_rk4p(uu,dp,th,cid,fam,un,c,umid)
      !! one classical RK4 step of the acoustic field du/dp of family fam; umid = Euler half-step state (stage 2 point)
        real(wp),intent(in)::uu(3),dp,th
        integer,intent(in)::cid,fam
        real(wp),intent(out)::un(3)
        integer,intent(out)::c
        real(wp),intent(out),optional::umid(3)
        real(wp)::k1(3),k2(3),k3(3),k4(3)
        un=uu
        if(present(umid))umid=uu
        call t1s_fieldp(uu,th,cid,fam,k1,c);if(c/=0)return
        if(present(umid))umid=uu+0.5_wp*dp*k1
        call t1s_fieldp(uu+0.5_wp*dp*k1,th,cid,fam,k2,c);if(c/=0)return
        call t1s_fieldp(uu+0.5_wp*dp*k2,th,cid,fam,k3,c);if(c/=0)return
        call t1s_fieldp(uu+dp*k3,th,cid,fam,k4,c);if(c/=0)return
        un=uu+dp*(k1+2*k2+2*k3+k4)/6.0_wp
      end subroutine t1s_rk4p
    subroutine t1s_adapt_h(ua,rem,hcur,th,cid,fam,h,y1,ym,code)
      !! R27.8 (junction_t1_curve_step='ADAPTIVE', FROZEN pieces already set by the caller): accepted step h of the
      !! acoustic field from ua, same sign as rem and |h| <= |rem|, and y1 = RK4(ua,h), ym = its stage-2 point (the
      !! values the caller uses, so that the event map s -> RK4(ua, s h) is the one whose end point was accepted).
      !! Classical step doubling of RK4: the local error of y1 is estimated by (16/15)|y1 - RK4(RK4(ua,h/2),h/2)| per
      !! component, relative to max(|ua|,|y1|, 1e-8 max|ua|), and the step is accepted when it is <= rtol
      !! (junction_t1_curve_rtol). A step with a stage outside the domain of definition of the closure is rejected and
      !! halved, as in any explicit integrator whose right-hand side cannot be evaluated at a trial stage (KG_T3C11,
      !! 97.10 s: a 6 % pipe-side rarefaction; with M = 2 equal RK4 sub-steps a stage leaves the closure domain while
      !! the curve itself stays inside it, and the curve error is ~1e-3). hcur = proposal for the next step (growth
      !! factor in [1, 4], new step factor 0.9 err^(-1/5), at least 0.1). code -13: no acceptable step in 80 trials.
      real(wp),intent(in)::ua(3),rem,th
      real(wp),intent(inout)::hcur
      integer,intent(in)::cid,fam
      real(wp),intent(out)::h,y1(3),ym(3)
      integer,intent(out)::code
      real(wp)::yq(3),y2(3),err,fac,rtol
      integer::it
      logical::lim
      rtol=this%cfg%junction_t1_curve_rtol
      lim=abs(hcur)>=abs(rem)
      h=rem
      if(.not.lim)h=sign(abs(hcur),rem)
      do it=1,80
        call t1s_rk4p(ua,h,th,cid,fam,y1,code,ym)
        if(code==0)call t1s_rk4p(ua,0.5_wp*h,th,cid,fam,yq,code)
        if(code==0)call t1s_rk4p(yq,0.5_wp*h,th,cid,fam,y2,code)
        if(code/=0)then
          curve_int_adapt_halvings=curve_int_adapt_halvings+1
          h=0.5_wp*h;lim=.false.;cycle
        endif
        err=(16.0_wp/15.0_wp)*maxval(abs(y2-y1)/max(abs(ua),abs(y1),1e-8_wp*maxval(abs(ua))))/rtol
        if(err<=1.0_wp)then
          curve_int_adapt_steps=curve_int_adapt_steps+1
          fac=4.0_wp
          if(err>0.0_wp)fac=min(4.0_wp,max(1.0_wp,0.9_wp*err**(-0.2_wp)))
          if(lim)then
            ! the step was limited by the sub-step end only: the proposal is never reduced by it
            hcur=sign(max(abs(hcur),fac*abs(h)),rem)
          else
            hcur=sign(fac*abs(h),rem)
          endif
          code=0;return
        endif
        curve_int_adapt_rejects=curve_int_adapt_rejects+1
        h=h*max(0.1_wp,0.9_wp*err**(-0.2_wp));lim=.false.
      enddo
      code=-13
    end subroutine t1s_adapt_h
    subroutine t1s_refine_raise()
      !! R27.8 (junction_t1_curve_step='REFINE'): a sub-step of the frozen field was not evaluable and no event was
      !! bracketed before the evaluable fraction (the FIXED failure, returned unchanged). M is doubled (multiplier <= 32)
      !! for the rest of the time step; the caller of the junction face re-solves the face with the new M, so the
      !! accepted face never mixes two maps. No effect with FIXED/ADAPTIVE.
      if(trim(this%cfg%junction_t1_curve_step)/='REFINE')return
      if(curve_m_mult>=32)return
      curve_m_mult=2*curve_m_mult;curve_m_raised=.true.
      curve_refine_raises=curve_refine_raises+1;curve_m_mult_max=max(curve_m_mult_max,curve_m_mult)
    end subroutine t1s_refine_raise
    subroutine t1s_curvep1(u0,th,cid,fam,p1,u1,code)
      !! Acoustic family fam LINEARIZED along r_fam(u0), parametrized by p (as T1).
      !! The acoustic waves are weak (dp/p <= ~3e-3): second-order error, and the map
      !! p1 -> u1 is smooth. An integral curve with a fixed number of RK stages is NOT
      !! used: the stratified closure is only C0 at the Fanning laminar/turbulent
      !! switch (gas Re = 2000), so stage fields jump there and the discrete curve
      !! becomes discontinuous in p1 (observed: inner Newton stall, P1.2 scan).
      real(wp),intent(in)::u0(3),th,p1
      integer,intent(in)::cid,fam
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      real(wp)::v(6),f(3),k1(3),k2(3),e0(5),e1(5),es(5),slo,shi,smid,se,sf,ue(3),p0
      integer::k,it,ie
      logical::found
      u1=u0
      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
      if(p1==v(4))return
      call t1s_fieldp(u0,th,cid,fam,k1,code);if(code/=0)return
      u1=u0+(p1-v(4))*k1
      if(present(u1_lo_pair))then
        ! exact low-order word of U1 of the curve end state (two-sum), so that the pressure
        ! of this derived near-liquid state is not re-quantized by c_l^2 ulp(U1)
        block
          real(wp)::t_,b_,l0_
          l0_=lo_of(u0)
          t_=(p1-v(4))*k1(1);u1(1)=u0(1)+t_;b_=u1(1)-u0(1)
          aux_lo=((u0(1)-(u1(1)-b_))+(t_-b_))+l0_
          aux_u=u1;aux_set=.true.
        end block
      endif
      ! Round 20261124 (opt-in junction_t1_acoustic_curve='PIECEWISE'): on the stratified pipe
      ! side the closure is only C0 at its regime switches (Fanning Re = 2000/2300 of either
      ! phase, interfacial factor Re_l = 2000/2200), so the field r_fam/(grad p . r_fam) jumps
      ! there. A single linearization at u0 then makes the face flux jump when u0 crosses a
      ! switch. Here the first switch crossed along the linearized path is located (bisection
      ! in the path parameter) and the remaining part of the path uses the field of the side it
      ! enters (evaluated just inside it). Without a crossing the result is unchanged.
      if(trim(this%cfg%junction_t1_acoustic_curve)/='PIECEWISE'.or.cid/=1)return
      p0=v(4)
      call t1s_regime(u0,th,cid,e0,code)
      if(code/=0)then
        if(piecewise_log_on)write(piecewise_log_unit,'(i0,",",i0,6(",",es24.16))')piecewise_log_tag,-1000-code, &
          0.0_wp,0.0_wp,0.0_wp,p0,p1,th
        return
      endif
      call t1s_regime(u1,th,cid,e1,code)
      if(code/=0)then
        if(piecewise_log_on)write(piecewise_log_unit,'(i0,",",i0,6(",",es24.16))')piecewise_log_tag,-2000-code, &
          1.0_wp,e0(1),0.0_wp,p0,p1,th
        return
      endif
      found=.false.;se=2.0_wp
      if(piecewise_log_on.and.piecewise_log_all)write(piecewise_log_unit,'(i0,",",i0,6(",",es24.16))') &
        piecewise_log_tag,0,minval(abs(e0)),e0(2),e1(2),p0,p1,th
      do k=1,5
        if(e0(k)==0.0_wp.and.e1(k)/=0.0_wp)then
          se=0.0_wp;ie=k;found=.true.;cycle      ! start exactly on the switch: field of the entered side
        endif
        if(e0(k)==0.0_wp.or.e0(k)*e1(k)>=0.0_wp)cycle
        slo=0.0_wp;shi=1.0_wp
        do it=1,80
          smid=0.5_wp*(slo+shi)
          call t1s_regime(u0+smid*(p1-p0)*k1,th,cid,es,code);if(code/=0)return
          if(es(k)*e0(k)>0.0_wp)then
            slo=smid
          else
            shi=smid
          endif
          if(shi-slo<=4*epsilon(1.0_wp))exit
        enddo
        if(shi<se)then
          se=shi;ie=k;found=.true.
        endif
      enddo
      if(.not.found)return
      if(piecewise_log_on)write(piecewise_log_unit,'(i0,",",i0,6(",",es24.16))')piecewise_log_tag,ie,se, &
        e0(ie),e1(ie),p0,p1,th
      ue=u0+se*(p1-p0)*k1
      sf=min(se+1e-6_wp*(1.0_wp-se)+4*epsilon(1.0_wp),1.0_wp)
      call t1s_fieldp(u0+sf*(p1-p0)*k1,th,cid,fam,k2,code);if(code/=0)return
      u1=ue+(1.0_wp-se)*(p1-p0)*k2
    end subroutine t1s_curvep1
    subroutine t1s_regime(u,th,cid,e,code)
      !! Regime indicators of the stratified closure at u (signed distances to its switches):
      !! [Re_g-2000, Re_g-2300, Re_l-2000, Re_l-2200, Re_l-2300], with the closure's own
      !! hydraulic diameters (stratified_derivatives_si / shear_derivatives_si).
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid
      real(wp),intent(out)::e(5)
      integer,intent(out)::code
      real(wp)::v(6),f(3),gam,gi,dg,dl,reg,rel
      e=0.0_wp
      call t1_flux(u,th,cid,f,v,code);if(code/=0)return
      gam=alpha2gamma(v(1),1e-13_wp,code);if(code/=0)return
      gi=sin(acos(-1.0_wp)*gam)/acos(-1.0_wp)
      dg=v(1)*this%cfg%D_H/(1.0_wp-gam+gi);dl=(1.0_wp-v(1))*this%cfg%D_H/gam
      reg=v(3)*this%cfg%omega_rho*abs(v(6))*this%cfg%omega_u*dg/this%cfg%mu_g
      rel=v(2)*this%cfg%omega_rho*abs(v(5))*this%cfg%omega_u*dl/this%cfg%mu_l
      e=[reg-2000.0_wp,reg-2300.0_wp,rel-2000.0_wp,rel-ui_re_upper(),rel-2300.0_wp]
    end subroutine t1s_regime
    subroutine t1s_fieldp(u,th,cid,fam,du,code)
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid,fam
      real(wp),intent(out)::du(3)
      integer,intent(out)::code
      real(wp)::lam(3),r(3,3),v(6),gp(3),ga(3),dq
      call t1_eig(u,th,cid,lam,r,v,gp,ga,code)
      if(code/=0)return
      dq=dot_product(gp,r(:,fam))
      if(.not.(abs(dq)>0.0_wp))then
        code=-8;return
      endif
      du=r(:,fam)/dq
    end subroutine t1s_fieldp
    function t1s_onz(w,z) result(u)
      !! state on the kinematic curve from (U1,U3) and alpha=z**2 (exact EOS identity)
      real(wp),intent(in)::w(2),z
      real(wp)::u(3),pp,a
      a=z*z
      pp=this%cfg%nP_l0+this%cfg%nCl**2*(w(1)/(1-a)-this%cfg%nrho_l0)
      u=[w(1),a*pp/this%cfg%nCg**2,w(2)]
    end function t1s_onz
    subroutine t1s_fieldz(w,z,th,cid,dw,code,wellc)
      !! d(U1,U3)/dz = 2z r2/(grad(alpha).r2); exactly 0 at z=0 (no closure call).
      !! wellc: w = (p, U3) and d(p,U3)/dz = 2z (grad(p).r2, r2_3)/(grad(alpha).r2).
      real(wp),intent(in)::w(2),z,th
      integer,intent(in)::cid
      real(wp),intent(out)::dw(2)
      integer,intent(out)::code
      logical,intent(in)::wellc
      real(wp)::lam(3),r(3,3),v(6),gp(3),ga(3),dq,ze
      dw=0;code=0
      if(z==0.0_wp)return
      ! Round 20261124 (opt-in ASYMPTOTIC): below alpha* the field phi = dw/dz / (2z) is
      ! evaluated at (w, alpha*) -- its regular limit, see module_config. 2z stays exact.
      ze=z
      if(wellc.and.trim(this%cfg%junction_seal_alpha0)=='ASYMPTOTIC')then
        if(z*z<this%cfg%junction_seal_alpha0_threshold)ze=sqrt(this%cfg%junction_seal_alpha0_threshold)
      endif
      if(wellc)then
        call t1_eig(t1s_onzp(w,ze),th,cid,lam,r,v,gp,ga,code)
      else
        call t1_eig(t1s_onz(w,z),th,cid,lam,r,v,gp,ga,code)
      endif
      if(code/=0)return
      dq=dot_product(ga,r(:,2))
      if(.not.(abs(dq)>0.0_wp))then
        code=-8;return
      endif
      if(wellc)then
        dw=2*z*[dot_product(gp,r(:,2)),r(3,2)]/dq
      else
        dw=2*z*r([1,3],2)/dq
      endif
    end subroutine t1s_fieldz
    function t1s_onzp(w,z) result(u)
      !! state on the kinematic curve from (p, U3) and alpha=z**2 (exact EOS identities)
      real(wp),intent(in)::w(2),z
      real(wp)::u(3),a
      a=z*z
      u=[(1-a)*(this%cfg%nrho_l0+(w(1)-this%cfg%nP_l0)/this%cfg%nCl**2),a*w(1)/this%cfg%nCg**2,w(2)]
    end function t1s_onzp
    subroutine t1s_curvez(u0,th,cid,z1,u1,code,pend)
      !! RK4 of the kinematic integral curve from u0 to alpha=z1**2. Steps
      !! proportional to the relative length: nz = ceiling(32 |z1-z0|/max(z0,z1)),
      !! 16 <= nz <= 32, i.e. the relative step of the full curve to alpha=0 (32 steps,
      !! convergence study in the report) is kept, with at least 16 steps (short
      !! curve near the root: Gg* error 2.7e-3 with 4 steps, 1.7e-4 with 8, 1e-5 with 16).
      real(wp),intent(in)::u0(3),th,z1
      integer,intent(in)::cid
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      real(wp),intent(out),optional::pend
      integer::nz
      real(wp)::v(6),f(3),k1(2),k2(2),k3(2),k4(2),h,z,w(2)
      integer::i
      logical::wellc
      u1=u0
      if(present(pend))pend=ieee_value(0.0_wp,ieee_quiet_nan)
      call t1_flux(u0,th,cid,f,v,code);if(code/=0)return
      ! Fixed-steps mode: the curve is integrated in (p, U3) and the state is rebuilt
      ! as U1=(1-alpha) rho_l(p), U2=alpha p/Cg^2 (division by c_l^2: well conditioned).
      ! Legacy mode integrates (U1, U3) and rebuilds p from rho_l = U1/(1-alpha)
      ! (multiplication by c_l^2: a pressure quantum of ~5e-12 per stage).
      wellc=this%cfg%junction_seal_curve_steps>0
      z=sqrt(v(1));w=u0([1,3])
      if(wellc)w=[v(4),u0(3)]
      if(present(pend))pend=v(4)
      if(nz_frozen>0)then
        nz=nz_frozen            ! differentiation of the explicit map: same discrete curve
      else if(this%cfg%junction_seal_curve_steps>0)then
        nz=this%cfg%junction_seal_curve_steps   ! fixed: the endpoint is smooth in (u0,z1)
      else
        nz=max(16,min(32,ceiling(32*abs(z1-z)/max(z,z1,tiny(1.0_wp)))))   ! legacy rule
      endif
      nz_last=nz
      h=(z1-z)/nz
      if(h==0.0_wp)return
      do i=1,nz
        call t1s_fieldz(w,z,th,cid,k1,code,wellc);if(code/=0)return
        call t1s_fieldz(w+h/2*k1,z+h/2,th,cid,k2,code,wellc);if(code/=0)return
        call t1s_fieldz(w+h/2*k2,z+h/2,th,cid,k3,code,wellc);if(code/=0)return
        call t1s_fieldz(w+h*k3,z+h,th,cid,k4,code,wellc);if(code/=0)return
        w=w+h*(k1+2*k2+2*k3+k4)/6;z=z+h
      enddo
      if(wellc)then
        u1=t1s_onzp(w,z1)
        if(present(pend))pend=w(1)
      else
        u1=t1s_onz(w,z1)
      endif
    end subroutine t1s_curvez
    subroutine t1_res(x,y,thl_,thr_,rx1,dqx,ry3,dqy,px,py,s,res,ust,code)
      !! residual F_L(U_L*) - F_R(U_R*) of the T1 solver; ust = [U_L*, U_R*, U_M]
      real(wp),intent(in)::x(3),y(3),thl_,thr_,rx1(3),dqx,ry3(3),dqy,px,py,s(3)
      real(wp),intent(out)::res(3),ust(3,3)
      integer,intent(out)::code
      real(wp)::uls(3),um(3),urs(3),f1(3),f2(3),v(6)
      res=huge(1.0_wp)
      uls=x+(s(1)-px)*rx1/dqx
      um=y+(s(3)-py)*ry3/dqy
      call t1_curve2(um,thr_,id_right,s(2),urs,code)
      if(code/=0)return
      call t1_flux(uls,thl_,id_left,f1,v,code)
      if(code/=0)return
      call t1_flux(urs,thr_,id_right,f2,v,code)
      if(code/=0)return
      res=f1-f2
      ust(:,1)=uls;ust(:,2)=urs;ust(:,3)=um
    end subroutine t1_res
    subroutine t1_flux(u,th,cid,f,v,code)
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid
      real(wp),intent(out)::f(3),v(6)
      integer,intent(out)::code
      real(wp)::q(3),a1(3,3),d1(3,3)
      call this%point_state(u,th,v,f,q,a1,d1,code,need_jac=.false.,closure_id=cid,u1_lo=lo_of(u))
      if(code==14)call t1_frz_retry(u,th,cid,.false.,v,f,q,a1,d1,code)
    end subroutine t1_flux
    subroutine t1_frz_retry(u,th,cid,nj,v,f,q,a1,d1,code)
      !! R27.8 (junction_t1_frozen_recovery='NATURAL', FROZEN pieces set): the primitive recovery with the frozen pieces
      !! failed in its root search (code 14 = 10 + PRIMITIVE_ROOT_SEARCH_FAILURE). The frozen extension of a wall-shear
      !! law is undefined far below its Reynolds range (KG_T4C18 start-up: Re_g = 2460, frozen turbulent pieces), which
      !! the root search reaches at TRIAL iterates although the state sought lies inside the branch. The recovery is
      !! repeated with the natural pieces and the result is accepted ONLY if the natural pieces of the recovered state
      !! are the frozen ones: the state then solves the equations of the frozen branch (same formulas, same branch).
      !! Otherwise the original failure is kept. Bitwise unchanged whenever the frozen recovery succeeds or the option
      !! is OFF.
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid
      logical,intent(in)::nj
      real(wp),intent(inout)::v(6),f(3),q(3),a1(3,3),d1(3,3)
      integer,intent(inout)::code
      integer::pz(3),c2
      real(wp)::e(5),gam,gi,dg,dl,reg,rel
      if(trim(this%cfg%junction_t1_frozen_recovery)/='NATURAL')return
      if(all(strat_piece_freeze<0))return
      frz_rec_retries=frz_rec_retries+1
      pz=strat_piece_freeze
      strat_piece_freeze=-1
      call this%point_state(u,th,v,f,q,a1,d1,c2,need_jac=nj,closure_id=cid,u1_lo=lo_of(u))
      strat_piece_freeze=pz
      if(c2==0)then
        gam=alpha2gamma(v(1),1e-13_wp,c2)
        if(c2==0)then
          gi=sin(acos(-1.0_wp)*gam)/acos(-1.0_wp)
          dg=v(1)*this%cfg%D_H/(1.0_wp-gam+gi);dl=(1.0_wp-v(1))*this%cfg%D_H/gam
          reg=v(3)*this%cfg%omega_rho*abs(v(6))*this%cfg%omega_u*dg/this%cfg%mu_g
          rel=v(2)*this%cfg%omega_rho*abs(v(5))*this%cfg%omega_u*dl/this%cfg%mu_l
          e=[reg-2000.0_wp,reg-2300.0_wp,rel-2000.0_wp,rel-ui_re_upper(),rel-2300.0_wp]
          if(all(frz_pieces(e)==pz))then
            frz_rec_accepts=frz_rec_accepts+1;code=0;return
          endif
        endif
      endif
      frz_rec_refusals=frz_rec_refusals+1
    end subroutine t1_frz_retry
    subroutine t1_eig(u,th,cid,lam,r,v,gp,ga,code)
      !! real eigenpairs of A=dF/dU sorted by speed; gradients of p and alpha wrt U
      use module_lapack_small,only:dgeev_3x3
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid
      real(wp),intent(out)::lam(3),r(3,3),v(6),gp(3),ga(3)
      integer,intent(out)::code
      real(wp)::f(3),q(3),a1(3,3),d1(3,3),wr(3),wi(3),vr(3,3),den
      integer::idx(3),i,j,tmp
      lam=0;r=0;gp=0;ga=0
      call this%point_state(u,th,v,f,q,a1,d1,code,need_jac=.true.,closure_id=cid,u1_lo=lo_of(u))
      if(code==14)call t1_frz_retry(u,th,cid,.true.,v,f,q,a1,d1,code)
      if(code/=0)return
      call dgeev_3x3(a1,wr,wi,vr,code)
      if(code/=0)return
      if(any(wi/=0.0_wp))then
        if(skh_on)call skh_record(this%cfg,cid,th,v)
        code=-7;return
      endif
      idx=[1,2,3]
      do i=1,2
        do j=i+1,3
          if(wr(idx(j))<wr(idx(i)))then
            tmp=idx(i);idx(i)=idx(j);idx(j)=tmp
          endif
        enddo
      enddo
      lam=wr(idx);r=vr(:,idx)
      den=v(2)*v(1)/this%cfg%nCg**2+v(3)*(1-v(1))/this%cfg%nCl**2
      ga=[-v(1)/this%cfg%nCg**2,(1-v(1))/this%cfg%nCl**2,0.0_wp]/den
      gp=[v(3),v(2),0.0_wp]/den
    end subroutine t1_eig
    subroutine t1_field(u,th,cid,du,code)
      !! dU/d(ln alpha) along the 2-family integral curve
      real(wp),intent(in)::u(3),th
      integer,intent(in)::cid
      real(wp),intent(out)::du(3)
      integer,intent(out)::code
      real(wp)::lam(3),r(3,3),v(6),gp(3),ga(3),dq
      call t1_eig(u,th,cid,lam,r,v,gp,ga,code)
      if(code/=0)return
      dq=dot_product(ga,r(:,2))/v(1)
      if(.not.(abs(dq)>0.0_wp))then
        code=-8;return
      endif
      du=r(:,2)/dq
    end subroutine t1_field
    subroutine t1_curve2(u0,th,cid,q1,u1,code)
      !! RK4 integral curve of the 2-family from u0 to ln(alpha) = q1 (8 steps)
      real(wp),intent(in)::u0(3),th,q1
      integer,intent(in)::cid
      real(wp),intent(out)::u1(3)
      integer,intent(out)::code
      integer::nst
      real(wp)::v(6),f(3),k1(3),k2(3),k3(3),k4(3),hq
      integer::i
      nst=this%cfg%junction_t1_curve_steps   ! 8 = original operator A
      u1=u0
      call t1_flux(u0,th,cid,f,v,code)
      if(code/=0)return
      hq=(q1-log(v(1)))/nst
      if(hq==0.0_wp)return
      do i=1,nst
        call t1_field(u1,th,cid,k1,code);if(code/=0)return
        call t1_field(u1+hq/2*k1,th,cid,k2,code);if(code/=0)return
        call t1_field(u1+hq/2*k2,th,cid,k3,code);if(code/=0)return
        call t1_field(u1+hq*k3,th,cid,k4,code);if(code/=0)return
        u1=u1+hq*(k1+2*k2+2*k3+k4)/6
      enddo
    end subroutine t1_curve2

    subroutine momentum_trace(gl,gg,rl,rg,alpha,pressure,momentum,istat)
      real(wp),intent(in)::gl,gg,rl,rg,alpha,pressure
      real(wp),intent(out)::momentum
      integer,intent(out)::istat
      momentum=ieee_value(0.0_wp,ieee_quiet_nan);istat=1
      if(.not.all(ieee_is_finite([gl,gg,rl,rg,alpha,pressure])))return
      if(min(rl,rg)<=0.or.alpha<0.or.alpha>1)return
      momentum=pressure
      if(gl/=0.0_wp)then
        if(alpha==1.0_wp)return
        momentum=momentum+gl*gl/((1-alpha)*rl)
      endif
      if(gg/=0.0_wp)then
        if(alpha==0.0_wp)return
        momentum=momentum+gg*gg/(alpha*rg)
      endif
      if(.not.ieee_is_finite(momentum))return
      istat=0
    end subroutine momentum_trace
    pure real(wp) function lo_of(u)
      !! Low-order word of U1 for a state that IS one of the two cell states (bitwise);
      !! zero for any derived, perturbed or star state (those are plain doubles).
      real(wp),intent(in)::u(3)
      lo_of=0.0_wp
      if(.not.present(u1_lo_pair))return
      if(all(u==UL))then
        lo_of=u1_lo_pair(1)
      else if(all(u==UR))then
        lo_of=u1_lo_pair(2)
      else if(aux_set)then
        if(all(u==aux_u))lo_of=aux_lo
      endif
    end function lo_of
    subroutine basic(x0,y0,fm_,fp_,istat,amat,bmat,dmat,sp,was_blocked,trace,sinfo)
      real(wp),intent(in)::x0(3),y0(3)
      real(wp)::x(3),y(3),thl,thr
      real(wp),intent(out)::fm_(3),fp_(3),amat(3,3),bmat(3,3),dmat(3,3),sp
      integer,intent(out)::istat
      logical,intent(out),optional::was_blocked
      real(wp),intent(out),optional::trace(6),sinfo(3)
      real(wp)::mapped(3),vm(6),fs(3),ss(3),scratch(3,3),a0(3,3),pstar,rls,rgs,astl,astr
      real(wp)::pip,kin,jsl,jsg,ax(3,3),raw_gas_flux,path_theta,path_theta_right,probe,aprobe,dulo(3)
      integer::ic,q,ic2
      logical::active
      active=.false.
      if(present(was_blocked))was_blocked=.false.
      if(present(trace))trace=ieee_value(0.0_wp,ieee_quiet_nan)
      x=x0;y=y0;thl=thetaL;thr=thetaR
      if(match.and.trim(this%cfg%junction_trace)=='STEADY')then
        ! Opt-in well-balanced junction: replace each centre state by its
        ! steady trace at the shared face (own section/closure, same ODE).
        ! The equilibrium pressure difference between the two centres is
        ! then not read as an acoustic jump by the Roe dissipation.
        call steady_junction_trace(x0,thetaL,this%cfg,.true.,x,thl,istat)
        if(istat/=0)then
          istat=1400+istat;return
        endif
        call steady_junction_trace(y0,thetaR,this%cfg,.false.,y,thr,istat)
        if(istat/=0)then
          istat=1400+istat;return
        endif
      endif
      call this%point_state(x,thl,vl,fl,sl,amat,scratch,istat,closure_id=id_left,u1_lo=lo_of(x))
      if(istat/=0)return
      call this%point_state(y,thr,vr,fr,sr,bmat,scratch,istat,closure_id=id_right,u1_lo=lo_of(y))
      if(istat/=0)return
      if(match.and.t1)then
        ! T1 (EXPERIMENTAL, junction_transmission='T1'): linearized-wave
        ! Riemann solver with a zero-length stationary layer AT the face that
        ! transmits Gl, Gg and F3 (Burr eqs.72-75, no singular source):
        !   U_L* = U_L + a1 r1(A_L)          (left-going wave, pipe closure)
        !   U_R* = U_R + b2 r2(A_R) + b3 r3(A_R) (right-going waves, riser closure)
        !   F_L(U_L*) = F_R(U_R*)            (three conditions, chord Newton)
        ! Wave configuration of the independent reference (H4): one negative
        ! eigenvalue on the pipe side, two positive on the riser side, real
        ! spectra; anything else is refused explicitly (no fallback to T2).
        block
          real(wp)::c0_,c1_
          call cpu_time(c0_)
          junction_cfg_now=0
          if(trim(this%cfg%junction_seal)/='OFF')then
            curve_m_raised=.false.
            call t1s_face(x,y,thl,thr,fm_,istat,sp,trace,sinfo)
            ! R27.8 REFINE: M was raised during this face solve -> the face is solved again from the start with the new M
            ! (each raise doubles M, at most 5 raises), so the accepted solution uses one smooth curve map
            do while(curve_m_raised)
              curve_m_raised=.false.;curve_refine_resolves=curve_refine_resolves+1
              call t1s_face(x,y,thl,thr,fm_,istat,sp,trace,sinfo)
            enddo
            if(istat/=0.and.istat/=1620.and.jrev_on)then
              ! round 27.3: the standard configurations are not admissible; reverse transmission is tried where
              ! the pipe state can receive gas (two-phase state, or the liquid part of the cell that holds the front)
              block
                real(wp)::frev(3),sprev
                integer::irev
                logical::can
                can=id_left/=CLOSURE_LIQUID
                if(.not.can.and.present(left_cell))can=left_cell==front_cell
                if(can)then
                  call t1s_reverse(x,y,thl,thr,frev,irev,sprev,trace,sinfo)
                  if(irev==0)then
                    fm_=frev;sp=sprev;istat=0
                  endif
                endif
              end block
            endif
          else
            call t1_face(x,y,thl,thr,fm_,istat,sp,trace)
          endif
          call cpu_time(c1_)
          junction_face_solves=junction_face_solves+1;junction_face_cpu=junction_face_cpu+(c1_-c0_)
          if(istat/=0)junction_cfg_now=0
          jface_cpu(junction_cfg_now)=jface_cpu(junction_cfg_now)+(c1_-c0_);jface_cnt(junction_cfg_now)=jface_cnt(junction_cfg_now)+1
        end block
        if(istat/=0)return
        fp_=fm_
        dmat=0
        do q=1,3
          dmat(q,q)=sp
        enddo
        if(present(dissipation_matrix))sp=override_speed
        return
      else if(match)then
        ! Map the right trace to the pipe closure with the SAME p and phase fluxes.
        astl=solve_alpha_from_superficials(fr(1)/vr(2),fr(2)/vr(3),vr(2),vr(3),thetaL, &
          this%cfg%D_H,this%cfg%AREA,this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma, &
          this%cfg%omega_u,this%cfg%omega_rho,this%cfg%tol,status=ic,closure_id=pipe_trace_cid,alpha_hint=vl(1))
        if(ic/=0)then
          istat=800+ic;return
        endif
        mapped=[(1-astl)*vr(2),astl*vr(3),fr(1)+fr(2)]
        call this%point_state(mapped,thetaL,vm,fs,ss,bmat,scratch,istat,closure_id=id_left)
        if(istat/=0)return
        a0=0.5_wp*(amat+bmat)
      else
        mapped=y;fs=fr;a0=0.5_wp*(amat+bmat)
      endif
      if(present(dissipation_matrix))then
        dmat=dissipation_matrix;sp=override_speed
      else
        if(id_left==CLOSURE_LIQUID.and.id_right==CLOSURE_LIQUID)then
          ! Round 17: single-phase liquid on both sides: exact Roe matrix of the 2x2 system
          ! (U1,U3), p = p(U1) linear; the gas row and column are zero, so the gas flux is zero.
          call liquid_absa(x,mapped,dmat,sp)
          goto 1110
        endif
        if(match.or.id_left==id_right)then
          path_theta=thetaL;path_theta_right=thetaR
          if(match)path_theta_right=thetaL
          ! Interpolate geometry along the conservative path on one closure.
          ! MATCHED already maps both traces to the same pipe inclination.
          ! This integral of F_U is a dissipative approximation: endpoint
          ! physical fluxes retain their angles; no exact A*dU secant is claimed.
          ! An override skips this work entirely: lagged viscosity is built
          ! once at the old state, then shared by residual and Jacobian.
          a0=calculate_roe_matrix(x,mapped,this%cfg%nCl,this%cfg%nCg,path_theta, &
             this%cfg%nrho_l0,this%cfg%nP_l0,this%cfg%D_H,this%cfg%AREA,this%cfg%eps,this%cfg%G, &
             this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%njl,this%cfg%omega_u, &
             this%cfg%omega_rho,this%cfg%omega_P,this%cfg%tol,this%cfg%tola,this%cfg%quad_points, &
             ul_prev=vl(5),ug_prev=vl(6),status=ic,closure_id=id_left,theta_right=path_theta_right, &
             split_stratified=trim(this%cfg%roe_path_quadrature)=='SPLIT')
          if(ic/=0)then
            istat=1200+ic;return
          endif
        endif
        call roe_absA_from_A(a0,dmat,sp,istat)
        roe_last_a0=a0;roe_last_dmat=dmat;roe_last_sp=sp   ! write-only (round 11 P0.3 audit)
        roe_last_ends(:,1)=x;roe_last_ends(:,2)=mapped;roe_last_ends(:,3)=fl;roe_last_ends(:,4)=fs
        if(istat/=0)return
        if(trim(this%cfg%flux_scheme)=='RUSANOV')then
          dmat=0
          do q=1,3
            dmat(q,q)=sp
          enddo
        endif
      endif
1110  continue
      if(present(u1_lo_pair).and..not.match)then
        ! dU1 = (hi_R - hi_L) + (lo_R - lo_L): the hi difference is exact, the lo difference
        ! restores the increment below ulp(U1) (|A|_31 ~ pi_P c_l^2 multiplies it)
        dulo=mapped-x;dulo(1)=dulo(1)+(lo_of(y)-lo_of(x))
        fm_=0.5_wp*(fl+fs)-0.5_wp*matmul(dmat,dulo)
        du_last=dulo
      else
        fm_=0.5_wp*(fl+fs)-0.5_wp*matmul(dmat,mapped-x)
        du_last=mapped-x
      endif
      if(gaspos_mode>0.and..not.match.and..not.(id_left==CLOSURE_LIQUID.and.id_right==CLOSURE_LIQUID))then
        ! Round 18: donor-cell bound of the gas flux. With F2 = c_L U2_L - c_R U2_R, 0 <= c <= beta,
        ! backward Euler keeps U2 >= 0 for any time step. The upwind flux
        ! max(F2(U_L),0) + min(F2(U_R),0) is inside the bound; the Roe flux is kept whenever it is
        ! inside too (psi = 1), otherwise the largest admissible Roe weight is used. Conservative:
        ! one flux per face.
        block
          real(wp)::fpp,beta,bnd,psi
          fpp=max(fl(2),0.0_wp)+min(fs(2),0.0_wp)
          beta=max(sp,abs(vl(6)),abs(vr(6)))
          ! Round 24 (opt-in gas_flux_bound_speed='GAS'): bound speed = largest GAS velocity of the two states. It
          ! still contains the upwind flux (|F2(U_L)| <= |u_g,L| U2_L), so positivity is kept, but an active bound
          ! never transports gas faster than the gas: with the wave speed sp (~ c_l) an evanescent gas tail is
          ! drained by a factor 1 + sp dt/dx per step (numerical), which the FLUX residual resolves to underflow.
          if(bound_gas_speed)beta=max(abs(vl(6)),abs(vr(6)))
          psi=1.0_wp;bnd=0.0_wp
          if(fm_(2)>beta*x(2))then
            bnd=beta*x(2);psi=(bnd-fpp)/(fm_(2)-fpp)
          else if(fm_(2)<-beta*mapped(2))then
            bnd=-beta*mapped(2);psi=(bnd-fpp)/(fm_(2)-fpp)
          endif
          ! Round 20 (LIMITED_UP, mode 3): outside the bound the upwind flux itself, not the bound
          if(gaspos_mode==3.and.psi<1.0_wp)psi=0.0_wp
          ! round 23: branch of the bound (6: +1 upper, -1 lower), argument of beta (7: 0 sp, 1 u_g,L, 2 u_g,R),
          ! gas masses and gas velocities of the two face states (8-10 and the sign below)
          gp_last=0.0_wp
          gp_last(1:5)=[psi,fm_(2),fpp,bnd,beta]
          if(psi<1.0_wp)then
            gp_last(6)=merge(1.0_wp,-1.0_wp,fm_(2)>beta*x(2))
            if(sp>=abs(vl(6)).and.sp>=abs(vr(6)).and..not.bound_gas_speed)then
              gp_last(7)=0.0_wp
            else if(abs(vl(6))>=abs(vr(6)))then
              gp_last(7)=1.0_wp
            else
              gp_last(7)=2.0_wp
            endif
            gp_last(8)=x(2);gp_last(9)=mapped(2)
          endif
          if(gaspos_mode>=2.and.psi<1.0_wp)fm_(2)=fpp+psi*(fm_(2)-fpp)
        end block
      endif
      if(liqpos_on.and..not.match.and..not.(id_left==CLOSURE_LIQUID.and.id_right==CLOSURE_LIQUID))then
        ! Round 27.2 (opt-in liquid_flux_positivity='LIMITED'): the round-18 donor-cell bound applied to the LIQUID flux.
        ! With a gas limit of the drift relation a riser cell may empty of liquid; the Roe liquid flux need not vanish
        ! with the liquid mass of its donor cell. With F1 = c_L U1_L - c_R U1_R, 0 <= c <= beta, backward Euler keeps
        ! U1 >= 0 for any step; the upwind flux max(F1(U_L),0) + min(F1(U_R),0) is inside the bound, the Roe flux is
        ! kept whenever it is inside too, otherwise the largest admissible Roe weight. Conservative: one flux per face.
        block
          real(wp)::fpl,betal,bndl,psil
          fpl=max(fl(1),0.0_wp)+min(fs(1),0.0_wp)
          betal=max(sp,abs(vl(5)),abs(vr(5)))
          psil=1.0_wp
          if(fm_(1)>betal*x(1))then
            bndl=betal*x(1);psil=(bndl-fpl)/(fm_(1)-fpl)
          else if(fm_(1)<-betal*mapped(1))then
            bndl=-betal*mapped(1);psil=(bndl-fpl)/(fm_(1)-fpl)
          endif
          lp_last=[1.0_wp,0.0_wp,betal]
          if(liqpos_jac.and.present(u1_donor))then
            ! Round 27.3: on a face with RECONSTRUCTED states (MUSCL) the donor-cell bound uses the CELL AVERAGES. The
            ! positivity of backward Euler needs the flux that leaves cell i to be <= beta * (mean liquid mass of cell i);
            ! a bound written with the face value U1_i + slope does not give it (window T4C06: the top cell could not
            ! empty, the liquid residual had its root at U1 < 0). Same single flux per face (conservative).
            psil=1.0_wp
            if(fm_(1)>betal*u1_donor(1))then
              fm_(1)=betal*u1_donor(1);lp_last(1)=0.0_wp;lp_last(2)=1.0_wp
              liqpos_faces=liqpos_faces+1
            else if(fm_(1)<-betal*u1_donor(2))then
              fm_(1)=-betal*u1_donor(2);lp_last(1)=0.0_wp;lp_last(2)=-1.0_wp
              liqpos_faces=liqpos_faces+1
            endif
          endif
          if(psil<1.0_wp)then
            ! round 27.3: branch of the active bound (+1: beta U1_L, -1: -beta U1_R) for its exact derivative
            lp_last(1)=psil;lp_last(2)=merge(1.0_wp,-1.0_wp,fm_(1)>betal*x(1))
            fm_(1)=fpl+psil*(fm_(1)-fpl)
            liqpos_faces=liqpos_faces+1
          endif
        end block
      endif
      fp_=fm_
      if(match)then
        pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
        if(trim(this%cfg%junction_flux)=='PHASE_UPWIND')then
          ! EXPERIMENTAL E1 (opt-in): the whole junction vector (Gl*,Gg*,p*) is
          ! replaced; momentum traces still follow from (p*,G*,alpha*) below.
          call junction_phase_upwind(this%cfg,vl,x,vm,mapped,fm_(1),fm_(2),pstar,istat)
          if(istat/=0)then
            istat=1500+istat;return
          endif
          fp_=fm_
        else
          kin=0.5_wp*(fl(3)-pip*vl(4)+fs(3)-pip*vm(4))
          pstar=(fm_(3)-kin)/pip
        endif
        rls=this%cfg%nrho_l0+(pstar-this%cfg%nP_l0)/this%cfg%nCl**2
        rgs=pstar/this%cfg%nCg**2
        if(min(pstar,rls,rgs)<=0)then
          istat=89;return
        endif
        jsl=fm_(1)/rls;jsg=fm_(2)/rgs
        raw_gas_flux=fm_(2)
        astr=solve_alpha_from_superficials(jsl,jsg,rls,rgs,0.0_wp,this%cfg%D_H,this%cfg%AREA, &
          this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
          this%cfg%omega_rho,this%cfg%tol,status=ic,closure_id=this%cfg%closure_riser)
        if(ic==STEADY_NO_ROOT.and.trim(this%cfg%junction_riser_limit)=='ALPHA0'.and. &
           fm_(2)==0.0_wp.and.fm_(1)>=0.0_wp)then
          ! EXPERIMENTAL E2 (opt-in): exact riser-trace limit at zero gas flux.
          ! For the drift closures j_g=alpha*u_g with u_g -> C0(0) j_l+Vgj(0)>0
          ! as alpha->0, so Gg*=0 with Gl*>=0 admits only alpha*_riser=0 (the
          ! Bhagwat inversion excludes the endpoint; Bendiksen already returns
          ! it). The regular branch is CHECKED, not assumed: a strictly
          ! positive probe flux must give one root that vanishes with it.
          ! No flux, state, sign or pressure is altered; Gg*<0 stays refused.
          probe=1e-12_wp*max(jsl,1e-12_wp)
          aprobe=solve_alpha_from_superficials(jsl,probe,rls,rgs,0.0_wp,this%cfg%D_H,this%cfg%AREA, &
            this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
            this%cfg%omega_rho,this%cfg%tol,status=ic2,closure_id=this%cfg%closure_riser)
          if(ic2==0)then
            if(aprobe>0.0_wp.and.aprobe<=1e-6_wp)then
              astr=0.0_wp;ic=0
            endif
          endif
        endif
        if(ic/=0)then
          ! EXPERIMENTAL unilateral gas-barrier model, opt-in only. The
          ! projection keeps the Roe pressure and liquid mass flux, and sets
          ! one COMMON gas flux to zero only when the upward liquid trace has
          ! no admissible drift state for the proposed reverse gas flux.
          ! This preserves phase balances and is continuous at activation; it
          ! is NOT a characteristic Riemann solution or the reference model's
          ! moving liquid-front equation. Admissible counterflow is retained.
          if(blocking_mode.and.ic==21.and.fm_(1)>0.0_wp.and.fm_(2)<0.0_wp.and. &
             (this%cfg%closure_riser==2.or.this%cfg%closure_riser==4))then
            fm_(2)=0.0_wp;fp_(2)=0.0_wp;jsg=0.0_wp;astr=0.0_wp
            active=.true.
          else
            istat=1000+ic;return
          endif
        endif
        astl=solve_alpha_from_superficials(jsl,jsg,rls,rgs,thetaL,this%cfg%D_H,this%cfg%AREA, &
          this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
          this%cfg%omega_rho,this%cfg%tol,status=ic,closure_id=pipe_trace_cid,alpha_hint=vl(1))
        if(ic/=0)then
          istat=900+ic;return
        endif
        call momentum_trace(fm_(1),fm_(2),rls,rgs,astl,pip*pstar,fm_(3),ic)
        if(ic/=0)then
          istat=1100+ic;return
        endif
        call momentum_trace(fm_(1),fm_(2),rls,rgs,astr,pip*pstar,fp_(3),ic)
        if(ic/=0)then
          istat=1100+ic;return
        endif
        if(present(was_blocked))was_blocked=active
        ! P*, Gl*, Gg*, alpha_pipe*, alpha_riser*, unprojected Roe Gg*.
        if(present(trace))trace=[pstar,fm_(1),fm_(2),astl,astr,raw_gas_flux]
      endif
      istat=0
    end subroutine
  end subroutine

  subroutine junction_phase_upwind(cfg,va,ua,vb,ub,gl,gg,pstar,istat)
    !! E1 (EXPERIMENTAL, opt-in junction_flux='PHASE_UPWIND'): phase-upwind
    !! junction vector between two traces on ONE closure (left pipe trace and
    !! the right trace mapped to the pipe closure with the same p and phase
    !! fluxes). v=[alpha,rho_l,rho_g,p,u_l,u_g], U=[U1,U2,U3], nondimensional.
    !! Acoustic linearized Riemann problem of the mixture, Wood impedance
    !! Z=rho_m c_m (arithmetic mean of both sides), momentum units P=pip*p:
    !!   P* = (Pa+Pb)/2 - Z (jb-ja)/2,   j* = (ja+jb)/2 - (Pb-Pa)/(2Z).
    !! Each phase velocity receives the common acoustic shift dj=j*-(ja+jb)/2
    !! and the phase mass flux is split as a material wave (flux-vector
    !! splitting, supersonic limit of AUSM-type mass fluxes):
    !!   G_k = U_k,a max(u_k,a+dj,0) + U_k,b min(u_k,b+dj,0).
    !! Co-directional phase velocities give the upstream trace flux plus the
    !! acoustic correction U_k,up dj; diverging velocities give zero; the flux
    !! is continuous through zero velocity. Nothing is clipped: no mass,
    !! velocity or sign is altered. For ua=ub the vector is (U1 ul, U2 ug, p).
    type(sim_config_t),intent(in)::cfg
    real(wp),intent(in)::va(6),ua(3),vb(6),ub(3)
    real(wp),intent(out)::gl,gg,pstar
    integer,intent(out)::istat
    real(wp)::pip,za,zb,z,pa,pb,ja,jb,jst,dj
    istat=1
    gl=ieee_value(0.0_wp,ieee_quiet_nan);gg=gl;pstar=gl
    pip=cfg%omega_P/(cfg%omega_rho*cfg%omega_u**2)
    za=impedance(va,ua);zb=impedance(vb,ub)
    if(.not.(za>0.and.zb>0))return
    z=0.5_wp*(za+zb)
    pa=pip*va(4);pb=pip*vb(4)
    ja=(1-va(1))*va(5)+va(1)*va(6);jb=(1-vb(1))*vb(5)+vb(1)*vb(6)
    pstar=(0.5_wp*(pa+pb)-0.5_wp*z*(jb-ja))/pip
    jst=0.5_wp*(ja+jb)-(pb-pa)/(2*z)
    dj=jst-0.5_wp*(ja+jb)
    gl=ua(1)*max(va(5)+dj,0.0_wp)+ub(1)*min(vb(5)+dj,0.0_wp)
    gg=ua(2)*max(va(6)+dj,0.0_wp)+ub(2)*min(vb(6)+dj,0.0_wp)
    istat=2
    if(.not.all(ieee_is_finite([gl,gg,pstar])))return
    istat=0
  contains
    real(wp) function impedance(v,u) result(zz)
      real(wp),intent(in)::v(6),u(3)
      real(wp)::compl
      compl=v(1)/(v(3)*pip*cfg%nCg**2)+(1-v(1))/(v(2)*pip*cfg%nCl**2)
      zz=sqrt((u(1)+u(2))/compl)
    end function
  end subroutine junction_phase_upwind

  subroutine admissibility_margin(this,U,kind,index,margin,status)
    !! A margin is diagnostic; status zero here never accepts a physical state.
    class(pipeline_riser_simulator_t), intent(in) :: this
    real(wp), intent(in) :: U(:,:)
    integer, intent(in) :: kind,index
    real(wp), intent(out) :: margin
    integer, intent(out) :: status
    real(wp) :: fm(3),fp(3),p,rl,rg,alpha,ug,cd,ud
    integer :: physical_status
    margin=ieee_value(0.0_wp,ieee_quiet_nan)
    status=-100
    if(size(U,2)/=3)return
    if(index<1.or.index>size(U,1))return
    if(kind==1)then
      if(index>=size(U,1))return
      if(.not.allocated(this%lagged_dissipation))return
      call this%face_pair(U(index,:),U(index+1,:),this%cfg%thetav(index),this%cfg%thetav(index+1), &
        fm,fp,physical_status,dissipation_matrix=this%lagged_dissipation(:,:,index),left_cell=index)
      ! 1012 is the Bhagwat riser trace refusal AFTER raw flux was computed.
      ! Other failures do not establish that fm(2) is defined.
      if(physical_status/=0.and.physical_status/=1012)return
      margin=fm(2)
    else if(kind==2)then
      if(.not.all(ieee_is_finite(U(index,:))))return
      if(minval(U(index,:))<=0.0_wp)return
      if(this%cfg%thetav(index)<0.0_wp.or.this%cfg%thetav(index)>acos(-1.0_wp)/2)return
      p=pressure_fun_uj(U(index,1),U(index,2),this%cfg%nCg,this%cfg%nCl,this%cfg%nrho_l0,this%cfg%nP_l0)
      if(.not.ieee_is_finite(p))return
      if(p<=0.0_wp)return
      rl=this%cfg%nrho_l0+(p-this%cfg%nP_l0)/this%cfg%nCl**2
      rg=p/this%cfg%nCg**2
      if(.not.all(ieee_is_finite([rl,rg])))return
      if(rg<=0.0_wp.or.rl<=rg)return
      alpha=U(index,2)/rg
      if(.not.ieee_is_finite(alpha))return
      if(alpha<=0.0_wp.or.alpha>=1.0_wp)return
      ug=U(index,3)/U(index,2)
      call CdUd_bhagwat(alpha,rl,rg,0.0_wp,ug,this%cfg%thetav(index),this%cfg%D_H,this%cfg%AREA, &
        this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma,this%cfg%omega_u, &
        this%cfg%omega_rho,this%cfg%tol,cd,ud,physical_status)
      if(physical_status/=0)return
      ! CdUd_bhagwat returns Ud in SI, despite its normalized input velocities.
      margin=(ug-cd*alpha*ug)*this%cfg%omega_u-ud
    else
      return
    endif
    if(.not.ieee_is_finite(margin))return
    status=0
  end subroutine admissibility_margin

  subroutine constrained_direction(this,U,Uold,a,b,c,direction,active,status,kind,index,margin,predicted,minimax,solve_count)
    class(pipeline_riser_simulator_t), intent(in) :: this
    real(wp), intent(in) :: U(:,:),Uold(:,:),a(:,:,:),b(:,:,:),c(:,:,:)
    real(wp), intent(inout) :: direction(:,:)
    logical, intent(out) :: active
    integer, intent(out) :: status,kind,index
    logical, intent(in), optional :: minimax
    integer, intent(out), optional :: solve_count
    real(wp), intent(out) :: margin,predicted
    real(wp) :: work(size(U,1),3),gradient(3,size(direction,2)),scale(3,size(direction,2))
    real(wp) :: gtrial,h,values(4),coarse,fine
    integer :: lo,hi,ib,i,j,k,q,attempt,code,last_cell
    integer, parameter :: offsets(4)=[-2,-1,1,2]
    if(present(solve_count))solve_count=0
    active=.false.
    status=0
    kind=0
    index=0
    margin=ieee_value(0.0_wp,ieee_quiet_nan)
    predicted=margin
    if(this%cfg%closure_riser/=3.or.trim(this%cfg%junction_model)/='MATCHED')return
    if(this%cfg%closure_pipe/=1.or..not.allocated(this%lagged_dissipation))return
    lo=first_physical_cell(this%cfg)
    hi=last_physical_cell(this%cfg)
    ib=lo+this%cfg%N_pipe-1
    if(ib<lo.or.ib>=hi)return
    work=U
    do i=lo,hi
      work(i,:)=U(i,:)+direction(:,i-lo+1)
    enddo
    call this%admissibility_margin(work,1,ib,gtrial,code)
    if(code==0)then
      if(gtrial<0.0_wp)then
        kind=1
        index=ib
      endif
    endif
    if(kind==0)then
      do i=ib+1,hi
        call this%admissibility_margin(work,2,i,gtrial,code)
        if(code/=0)cycle
        if(gtrial<0.0_wp)then
          kind=2
          index=i
          exit
        endif
      enddo
    endif
    if(kind==0)return
    call this%admissibility_margin(U,kind,index,margin,status)
    if(status/=0)return
    if(margin<0.0_wp)then
      status=-103
      return
    endif
    gradient=0.0_wp
    last_cell=index
    if(kind==1)last_cell=index+1
    do i=index,last_cell
      do k=1,3
        h=1e-5_wp*max(abs(U(i,k)),merge(1e-5_wp,1e-2_wp,k==2))
        ! A derivative is used only after two fourth-order stencils agree.
        do attempt=1,8
          do q=1,4
            work=U
            work(i,k)=U(i,k)+offsets(q)*h
            call this%admissibility_margin(work,kind,index,values(q),code)
            if(code/=0)exit
          enddo
          if(code==0)then
            coarse=(values(1)-8*values(2)+8*values(3)-values(4))/(12*h)
            do q=1,4
              work=U
              work(i,k)=U(i,k)+offsets(q)*h/2
              call this%admissibility_margin(work,kind,index,values(q),code)
              if(code/=0)exit
            enddo
            if(code==0)then
              fine=(values(1)-8*values(2)+8*values(3)-values(4))/(6*h)
              if(abs(coarse-fine)<=1e-5_wp*max(abs(coarse),abs(fine),1e-8_wp))exit
            endif
          endif
          h=h/2
        enddo
        if(attempt>8.or.code/=0)then
          status=-104
          return
        endif
        gradient(k,i-lo+1)=fine
      enddo
    enddo
    do i=lo,hi
      j=i-lo+1
      scale(:,j)=this%cfg%tol_res*[max(Uold(i,1),1e-3_wp),max(Uold(i,2),1e-7_wp),max(abs(Uold(i,3)),1.0_wp)]
    enddo
    predicted=margin+sum(gradient*direction)
    call active_set_direction(a,b,c,scale,gradient,margin,direction,active,status,minimax,solve_count)
  end subroutine constrained_direction

  subroutine process_cell(this,i,U,delta_s,thetav,CFL,flux,source_avg,dt,dflux_dUL,dflux_dUR,dSrc_dU,status)
    class(pipeline_riser_simulator_t),intent(inout)::this
    integer(i4),intent(in)::i
    real(wp),intent(in)::U(:,:),delta_s(:),thetav(:),CFL
    real(wp),intent(out)::flux(3),source_avg(3),dt
    real(wp),intent(out),optional::dflux_dUL(3,3),dflux_dUR(3,3),dSrc_dU(3,3)
    integer,intent(out),optional::status
    real(wp)::fp(3),v(6),f(3),a(3,3),ds(3,3),jl(3,3),jr(3,3),sp
    integer::code
    call this%face_pair(U(i,:),U(i+1,:),thetav(i),thetav(i+1),flux,fp,code,jl,jr,speed=sp,left_cell=i)
    if(code==0)then
      call this%point_state(U(i,:),thetav(i),v,f,source_avg,a,ds,code,closure_id=cell_closure(this,thetav(i),i))
      dt=CFL*delta_s(i)/max(sp,tiny(1.0_wp))
      if(present(dflux_dUL))dflux_dUL=jl
      if(present(dflux_dUR))dflux_dUR=jr
      if(present(dSrc_dU))dSrc_dU=ds
    else
      dt=0
    endif
    if(present(status))status=code
  end subroutine

  subroutine assemble(this,U,Uold,dt,R,A,B,C,norm,fin,fout,status,with_jac,base_mass_flux,failure_index,failure_stage,boundary_one_sided_count, &
      u1_lo,u1_lo_old,bdf_hist,A2,C2)
    class(pipeline_riser_simulator_t),intent(in)::this
    real(wp),intent(in)::U(:,:),Uold(:,:),dt
    real(wp),intent(out)::R(:,:),A(:,:,:),B(:,:,:),C(:,:,:),norm,fin(3),fout(3)
    integer,intent(out)::status
    logical,intent(in)::with_jac
    ! Phase fluxes actually inserted in the residual: column 1 leaves the
    ! pipe, column 2 enters the riser. Keep both; never impose equality here.
    real(wp),intent(out),optional::base_mass_flux(2,2)
    integer,intent(out),optional::failure_index
    character(len=*),intent(out),optional::failure_stage
    integer,intent(out),optional::boundary_one_sided_count
    ! Round 12 (u1_storage='DELTA'): low-order words of U(:,1) and Uold(:,1) (all cells).
    ! Unallocated actual arguments count as absent, so the standard path is untouched.
    real(wp),intent(in),optional::u1_lo(:),u1_lo_old(:)
    ! Round 13 (time_scheme='BDF2'): history increment gamma (U^n - U^{n-1}) of every cell,
    ! gamma = r^2/(1+2r); dt is then the effective step dt (1+r)/(1+2r). With these two the
    ! variable-step BDF2 residual is  U - U^n - bdf_hist + dt_eff L(U) = 0  (same form as BE).
    real(wp),intent(in),optional::bdf_hist(:,:)
    ! Round 21 (MUSCL): blocks dR_l/dU_{l-2} and dR_l/dU_{l+2} (absent with first-order faces)
    real(wp),intent(inout),optional::A2(:,:,:),C2(:,:,:)
    real(wp),allocatable::msig(:,:),mds(:,:,:),minl(:,:),minr(:,:)
    logical,allocatable::mok(:)
    integer,allocatable::mside(:)
    logical::mface
    integer::off,cidl,cidr
    real(wp)::ha,hb,Pa(3,3,-1:2),Pb(3,3,-1:2),GL(3,3),GR(3,3),cLw,cRw,s2,e2
    real(wp),allocatable::lo1,lopair(:),udon(:)
    real(wp)::lpbeta
    integer::lpact
    integer::lo,hi,n,i,k,l,q,code,cp,cm,pure_phase,fd_attempt,c2bc,pure_one_sided
    real(wp)::pure_base(2,2)
    real(wp)::v(6),f(3),s(3),fj(3,3),sj(3,3),fm(3),fp(3),jl(3,3),jr(3,3),kl(3,3),kr(3,3)
    real(wp)::up(3),um(3),plus(3),minus(3),h,jb(3,3),scale(3),ds
    real(wp),allocatable::gthru(:)
    logical::flux_scale
    ! Round 17 (tracked front): face states, reconstruction of the front cell and its derivatives
    real(wp)::ua(3),ub(3),fus(3),ful(3),fphi,fsfr,fdus(3,3),fdul(3,3)
    real(wp)::d2p(3,3,3),dlq(3,3,3)
    integer,allocatable::fid(:)
    integer::tk,tkl,tkr
    lo=first_physical_cell(this%cfg);hi=last_physical_cell(this%cfg);n=hi-lo+1
    gaspos_count=0;gaspos_face=0;gaspos_min_psi=1.0_wp;gaspos_info=0.0_wp;gaspos_dflux=0.0_wp
    ! round 24: lumped equipment use the effective step and the history of THIS residual
    if(sep_dyn_on.or.feed_dyn_on)call equipment_set_attempt(dt*this%cfg%omega_t,present(bdf_hist))
    R=0;A=0;B=0;C=0;status=0;norm=huge(1.0_wp)
    if(present(failure_index))failure_index=0
    if(present(failure_stage))failure_stage='NONE'
    if(present(boundary_one_sided_count))boundary_one_sided_count=0
    if(present(base_mass_flux))base_mass_flux=ieee_value(0.0_wp,ieee_quiet_nan)
    fin=ieee_value(0._wp,ieee_quiet_nan);fout=fin
    flux_scale=trim(this%cfg%gas_residual_scale)=='FLUX'.or.trim(this%cfg%gas_residual_scale)=='FLUX_FROZEN'
    if(flux_scale)then
      allocate(gthru(n));gthru=0.0_wp
    endif
    pure_phase=global_single_phase(U,this%cfg)
    if(trim(this%cfg%single_phase_mode)=='REDUCED')then
      if(.not.all(ieee_is_finite(U(lo:hi,:))) .or. .not.all(ieee_is_finite(Uold(lo:hi,:))))then
        call failure(PHASE_INVALID,lo,'CELL');return
      endif
      if(any(U(lo:hi,:2)<0))then
        call failure(PHASE_INVALID,lo,'CELL');return
      endif
      block
        integer::accepted_phase
        accepted_phase=global_single_phase(Uold,this%cfg)
        if(pure_phase/=accepted_phase.and.(pure_phase>0.or.accepted_phase>0))then
          call failure(PHASE_TRANSITION_REQUIRED,0,'PHASE_TRANSITION');return
        endif
      end block
    endif
    if(pure_phase>0)then
      call single_phase_assemble(U,Uold,dt,this%cfg,pure_phase,R,A,B,C,norm,fin,fout,status,with_jac,pure_base, &
        one_sided_count=pure_one_sided)
      if(present(boundary_one_sided_count).and.status==0)boundary_one_sided_count=pure_one_sided
      if(present(base_mass_flux))base_mass_flux=pure_base
      if(status/=0)call failure(status,lo,'PHASE_REDUCED')
      return
    endif
    do i=lo,hi
      l=i-lo+1;ds=this%cfg%cell_width(i)
      if(present(u1_lo))lo1=u1_lo(i)
      tk=0
      if(i==front_cell)tk=1
      if(i==head_cell)tk=3
      if(tk==1)then
        ! cell that holds the front: source of the two parts; fluxes use US / UL (face loop)
        call front_cell_eval(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fus,ful,fphi,fsfr,s,code,lo1,front_two_phase_closure())
        if(code==0.and.with_jac)call front_cell_jac(this,U(i,:),this%cfg%thetav(i),front_alpha_s,fdus,fdul,sj,code,lo1, &
          front_two_phase_closure())
        if(code/=0)code=600+abs(code)
        if(with_jac)then
          d2p(:,:,1)=fdus;dlq(:,:,1)=fdul
        endif
      else if(tk>1)then
        ! round 18: riser cell that holds the gas penetration front
        call front_cell_eval(this,U(i,:),this%cfg%thetav(i),head_alpha,fus,ful,fphi,fsfr,s,code,lo1,this%cfg%closure_riser,head_pref)
        if(code==0.and.with_jac)call front_cell_jac(this,U(i,:),this%cfg%thetav(i),head_alpha, &
          d2p(:,:,tk),dlq(:,:,tk),sj,code,lo1,this%cfg%closure_riser,head_pref)
        if(code/=0)code=600+abs(code)
      else
        call this%point_state(U(i,:),this%cfg%thetav(i),v,f,s,fj,sj,code,with_jac,cell_closure(this,this%cfg%thetav(i),i),u1_lo=lo1)
      endif
      if(code/=0)then
        call failure(1000+code,i,'CELL');return
      endif
      R(:,l)=U(i,:)-Uold(i,:)-dt*s
      if(present(u1_lo).and.present(u1_lo_old))R(1,l)=R(1,l)+(u1_lo(i)-u1_lo_old(i))
      if(present(bdf_hist))R(:,l)=R(:,l)-bdf_hist(i,:)
      if(with_jac)then
        B(:,:,l)=-dt*sj
        do k=1,3
          B(k,k,l)=B(k,k,l)+1
        enddo
      endif
    enddo
    if(.not.muscl_on)then
    do i=lo,hi-1
      l=i-lo+1
      if(present(u1_lo))lopair=[u1_lo(i),u1_lo(i+1)]
      call front_face_states(this,U,i,ua,ub,fid,code,u1_lo,tkl,tkr)
      if(code/=0)then
        call failure(2631,i,'FACE');return
      endif
      if(allocated(lopair))then
        ! reconstructed states are plain doubles
        if(tkr/=0)lopair(2)=0.0_wp
        if(tkl/=0)lopair(1)=0.0_wp
      endif
      if(with_jac.and.allocated(this%lagged_dissipation))then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,jl,jr,kl,kr, &
            dissipation_matrix=this%lagged_dissipation(:,:,i),left_cell=i,u1_lo_pair=lopair,force_ids=fid)
      else if(with_jac)then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,jl,jr,kl,kr,left_cell=i,u1_lo_pair=lopair,force_ids=fid)
      else if(allocated(this%lagged_dissipation))then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code, &
            dissipation_matrix=this%lagged_dissipation(:,:,i),left_cell=i,u1_lo_pair=lopair,force_ids=fid)
      else
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,left_cell=i,u1_lo_pair=lopair,force_ids=fid)
      endif
      if(code/=0)then
        call failure(2000+code,i,'FACE');return
      endif
      if(with_jac)then
        ! chain rule through the reconstruction of the tracked cells
        if(tkr/=0)then
          jr=matmul(jr,d2p(:,:,tkr));kr=matmul(kr,d2p(:,:,tkr))
        endif
        if(tkl/=0)then
          jl=matmul(jl,dlq(:,:,tkl));kl=matmul(kl,dlq(:,:,tkl))
        endif
      endif
      if(present(base_mass_flux))then
        if(i==lo+this%cfg%N_pipe-1)then
          base_mass_flux(:,1)=fm(:2);base_mass_flux(:,2)=fp(:2)
        endif
      endif
      if(i==lo+this%cfg%N_pipe-1)asm_junction_f3=[fm(3),fp(3)]
      R(:,l)=R(:,l)+dt*fm/this%cfg%cell_width(i)
      R(:,l+1)=R(:,l+1)-dt*fp/this%cfg%cell_width(i+1)
      if(flux_scale)then
        gthru(l)=gthru(l)+dt*abs(fm(2))/this%cfg%cell_width(i);gthru(l+1)=gthru(l+1)+dt*abs(fp(2))/this%cfg%cell_width(i+1)
      endif
      if(with_jac)then
        B(:,:,l)=B(:,:,l)+dt*jl/this%cfg%cell_width(i)
        C(:,:,l)=dt*jr/this%cfg%cell_width(i)
        A(:,:,l+1)=-dt*kl/this%cfg%cell_width(i+1)
        B(:,:,l+1)=B(:,:,l+1)-dt*kr/this%cfg%cell_width(i+1)
      endif
    enddo
    else
    ! ---------------- Round 21: MUSCL faces (spatial_reconstruction='MUSCL') ----------------
    if(present(A2))A2=0.0_wp
    if(present(C2))C2=0.0_wp
    allocate(msig(3,size(U,1)),mds(3,3,size(U,1)),mok(size(U,1)),minl(3,size(U,1)),minr(3,size(U,1)),mside(size(U,1)))
    mside=0
    msig=0.0_wp;mds=0.0_wp;mok=.false.;muscl_faces_last=0;muscl_flat_cells=0;minl=0.0_wp;minr=0.0_wp
    do i=lo,hi
      call muscl_slope(this,U,i,msig(:,i),mds(:,:,i),mok(i),u1_lo,minl(:,i),minr(:,i),mside(i))
      if(mside(i)==0)muscl_flat_cells=muscl_flat_cells+1
    enddo
    do i=lo,hi-1
      l=i-lo+1
      if(present(u1_lo))lopair=[u1_lo(i),u1_lo(i+1)]
      call front_face_states(this,U,i,ua,ub,fid,code,u1_lo,tkl,tkr)
      if(code/=0)then
        call failure(2631,i,'FACE');return
      endif
      if(allocated(lopair))then
        if(tkr/=0)lopair(2)=0.0_wp
        if(tkl/=0)lopair(1)=0.0_wp
      endif
      mface=tkl==0.and.tkr==0.and..not.allocated(fid).and.i/=lo+this%cfg%N_pipe-1
      if(mface)then
        cidl=cell_closure(this,this%cfg%thetav(i),i);cidr=cell_closure(this,this%cfg%thetav(i+1),i+1)
        mface=cidl==cidr.and.cidl/=CLOSURE_LIQUID
      endif
      ha=0.5_wp*this%cfg%cell_width(i);hb=0.5_wp*this%cfg%cell_width(i+1)
      if(mface.and.(mside(i)>=2.or.mside(i+1)==1.or.mside(i+1)==3))then
        muscl_faces_last=muscl_faces_last+1
        if(mside(i)>=2)then
          ua=U(i,:)+minr(:,i)
          if(allocated(lopair))then
            ! two-sum: the reconstructed U1 keeps the DELTA low word
            e2=lopair(1)+minr(1,i);s2=U(i,1)+e2;lopair(1)=e2-(s2-U(i,1));ua(1)=s2
          endif
        endif
        if(mside(i+1)==1.or.mside(i+1)==3)then
          ub=U(i+1,:)-minl(:,i+1)
          if(allocated(lopair))then
            e2=lopair(2)-minl(1,i+1);s2=U(i+1,1)+e2;lopair(2)=e2-(s2-U(i+1,1));ub(1)=s2
          endif
        endif
      endif
      ! round 27.3: reconstructed face -> the liquid bound of the face uses the two cell averages
      if(allocated(udon))deallocate(udon)
      if(liqpos_jac.and.mface.and.(mside(i)>=2.or.mside(i+1)==1.or.mside(i+1)==3))then
        allocate(udon(2));udon=[U(i,1),U(i+1,1)]
      endif
      lpact=0
      if(with_jac.and.allocated(this%lagged_dissipation))then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,jl,jr,kl,kr, &
            dissipation_matrix=this%lagged_dissipation(:,:,i),left_cell=i,u1_lo_pair=lopair,force_ids=fid,u1_donor=udon)
      else if(with_jac)then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,jl,jr,kl,kr,left_cell=i,u1_lo_pair=lopair,force_ids=fid,u1_donor=udon)
      else if(allocated(this%lagged_dissipation))then
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code, &
            dissipation_matrix=this%lagged_dissipation(:,:,i),left_cell=i,u1_lo_pair=lopair,force_ids=fid,u1_donor=udon)
      else
        call this%face_pair(ua,ub,this%cfg%thetav(i),this%cfg%thetav(i+1),fm,fp,code,left_cell=i,u1_lo_pair=lopair,force_ids=fid,u1_donor=udon)
      endif
      if(code/=0)then
        call failure(2000+code,i,'FACE');return
      endif
      if(with_jac.and.allocated(udon))then
        lpact=liqpos_act_out;lpbeta=liqpos_beta_out
      endif
      if(present(base_mass_flux))then
        if(i==lo+this%cfg%N_pipe-1)then
          base_mass_flux(:,1)=fm(:2);base_mass_flux(:,2)=fp(:2)
        endif
      endif
      if(i==lo+this%cfg%N_pipe-1)asm_junction_f3=[fm(3),fp(3)]
      R(:,l)=R(:,l)+dt*fm/this%cfg%cell_width(i)
      R(:,l+1)=R(:,l+1)-dt*fp/this%cfg%cell_width(i+1)
      if(flux_scale)then
        gthru(l)=gthru(l)+dt*abs(fm(2))/this%cfg%cell_width(i);gthru(l+1)=gthru(l+1)+dt*abs(fp(2))/this%cfg%cell_width(i+1)
      endif
      if(with_jac)then
        ! d(ua)/dU_{i+off} and d(ub)/dU_{i+off}, off = -1..2: identity (or the derivative of the tracked
        ! reconstruction) plus the derivative of the limited slope (diagonal per component)
        Pa=0.0_wp;Pb=0.0_wp
        do k=1,3
          Pa(k,k,0)=1.0_wp;Pb(k,k,1)=1.0_wp
        enddo
        if(tkl/=0)Pa(:,:,0)=dlq(:,:,tkl)
        if(tkr/=0)Pb(:,:,1)=d2p(:,:,tkr)
        if(mface.and.mside(i)>=2)then
          do k=1,3
            Pa(k,k,-1)=Pa(k,k,-1)+ha*mds(k,1,i);Pa(k,k,0)=Pa(k,k,0)+ha*mds(k,2,i);Pa(k,k,1)=Pa(k,k,1)+ha*mds(k,3,i)
          enddo
        endif
        if(mface.and.(mside(i+1)==1.or.mside(i+1)==3))then
          do k=1,3
            Pb(k,k,0)=Pb(k,k,0)-hb*mds(k,1,i+1);Pb(k,k,1)=Pb(k,k,1)-hb*mds(k,2,i+1);Pb(k,k,2)=Pb(k,k,2)-hb*mds(k,3,i+1)
          enddo
        endif
        cLw=dt/this%cfg%cell_width(i);cRw=dt/this%cfg%cell_width(i+1)
        do off=-1,2
          GL=matmul(jl,Pa(:,:,off))+matmul(jr,Pb(:,:,off))
          GR=matmul(kl,Pa(:,:,off))+matmul(kr,Pb(:,:,off))
          if(lpact/=0)then
            ! active bound on the cell average: dF1/dU1 of the donor cell = +-beta, nothing through the reconstruction
            GL(1,:)=0.0_wp;GR(1,:)=0.0_wp
            if(lpact>0.and.off==0)then
              GL(1,1)=lpbeta;GR(1,1)=lpbeta
            else if(lpact<0.and.off==1)then
              GL(1,1)=-lpbeta;GR(1,1)=-lpbeta
            endif
          endif
          if(all(GL==0.0_wp).and.all(GR==0.0_wp))cycle
          select case(off)
          case(-1)
            if(l>1)A(:,:,l)=A(:,:,l)+cLw*GL
            if(present(A2).and.l+1>2)A2(:,:,l+1)=A2(:,:,l+1)-cRw*GR
          case(0)
            B(:,:,l)=B(:,:,l)+cLw*GL
            A(:,:,l+1)=A(:,:,l+1)-cRw*GR
          case(1)
            C(:,:,l)=C(:,:,l)+cLw*GL
            B(:,:,l+1)=B(:,:,l+1)-cRw*GR
          case(2)
            if(present(C2).and.l+2<=n)C2(:,:,l)=C2(:,:,l)+cLw*GL
            if(l+2<=n)C(:,:,l+1)=C(:,:,l+1)-cRw*GR
          end select
        enddo
      endif
    enddo
    muscl_faces_total=muscl_faces_total+muscl_faces_last
    endif
    do q=1,2
      i=lo;l=1
      if(q==2)then
        i=hi;l=n
      endif
      call bflux(U(i,:),q,f,code)
      if(code/=0)then
        call failure(3000+code,i,'BOUNDARY');return
      endif
      if(sep_dyn_on.or.feed_dyn_on)call equipment_snapshot(q)
      if(q==1)then
        fin=f
      else
        fout=f
      endif
      ds=this%cfg%cell_width(i)
      if(flux_scale)gthru(l)=gthru(l)+dt*abs(f(2))/ds
      if(q==1)ds=-ds
      R(:,l)=R(:,l)+dt*f/ds
      if(with_jac)then
        do k=1,3
          h=this%cfg%jac_dissipation_fd_eps*max(abs(U(i,k)),merge(1e-5_wp,1e-2_wp,k==2))
          if(k==2.and.U(i,2)<1e-12_wp.and.trim(this%cfg%boundary_jacobian_u2)=='FORWARD')then
            ! round 18: evanescent gas at the boundary cell. The centred step (<= 0.2 U2) is below
            ! round-off; the derivative is taken on the admissible side, towards more gas.
            up=U(i,:);up(2)=U(i,2)+h
            call bflux(up,q,plus,cp)
            up(2)=U(i,2)+2*h
            call bflux(up,q,fp,c2bc)
            if(cp/=0.or.c2bc/=0)then
              call failure(3090,i,'BOUNDARY_JAC');return
            endif
            jb(:,k)=(-3*f+4*plus-fp)/(2*h)
            if(present(boundary_one_sided_count))boundary_one_sided_count=boundary_one_sided_count+1
            boundary_forward_total=boundary_forward_total+1
            cycle
          endif
          if(k==1.and.U(i,1)<1e-12_wp.and.drift_extension_active().and.iand(evanescent_liquid_ablation,1)==0)then
            ! round 27.2: evanescent LIQUID at a boundary cell, reachable only with a gas limit of the drift relation
            ! (the analogue of the round-18 rule for evanescent gas): the centred step (<= 0.2 U1) is below round-off;
            ! the derivative is taken on the admissible side, towards more liquid
            up=U(i,:);up(1)=U(i,1)+h
            call bflux(up,q,plus,cp)
            up(1)=U(i,1)+2*h
            call bflux(up,q,fp,c2bc)
            if(cp/=0.or.c2bc/=0)then
              call failure(3090,i,'BOUNDARY_JAC');return
            endif
            jb(:,k)=(-3*f+4*plus-fp)/(2*h)
            if(present(boundary_one_sided_count))boundary_one_sided_count=boundary_one_sided_count+1
            boundary_forward_total=boundary_forward_total+1
            cycle
          endif
          if(k<=2)h=min(h,0.2_wp*U(i,k))
          ! Differentiate the physical boundary operator on its admissible
          ! side. A reversed material mode requires new reservoir data; never
          ! evaluate an invented extension to get a centered derivative.
          do fd_attempt=1,10
            if(h<=32*epsilon(1._wp)*max(abs(U(i,k)),1e-8_wp))exit
            up=U(i,:);um=up;up(k)=up(k)+h;um(k)=um(k)-h
            call bflux(up,q,plus,cp)
            call bflux(um,q,minus,cm)
            if(cp==0.and.cm==0)then
              jb(:,k)=(plus-minus)/(2*h);exit
            else if(cp==0)then
              up(k)=U(i,k)+2*h
              call bflux(up,q,fp,c2bc)
              if(c2bc==0)then
                jb(:,k)=(-3*f+4*plus-fp)/(2*h)
                if(present(boundary_one_sided_count))boundary_one_sided_count=boundary_one_sided_count+1
                exit
              endif
            else if(cm==0)then
              um(k)=U(i,k)-2*h
              call bflux(um,q,fp,c2bc)
              if(c2bc==0)then
                jb(:,k)=(3*f-4*minus+fp)/(2*h)
                if(present(boundary_one_sided_count))boundary_one_sided_count=boundary_one_sided_count+1
                exit
              endif
            endif
            h=h/2
          enddo
          if(fd_attempt>10.or.h<=32*epsilon(1._wp)*max(abs(U(i,k)),1e-8_wp))then
            call failure(3090,i,'BOUNDARY_JAC');return
          endif
        enddo
        B(:,:,l)=B(:,:,l)+dt*jb/ds
      endif
    enddo
    norm=0;norm_frz_last=0
    if(gscale_frz_on.and.with_jac)then
      if(allocated(gscale_frz))then
        if(size(gscale_frz)/=n)deallocate(gscale_frz)
      endif
      if(.not.allocated(gscale_frz))allocate(gscale_frz(n))
    endif
    do i=lo,hi
      l=i-lo+1
      scale=[max(Uold(i,1),1e-3_wp),max(Uold(i,2),1e-7_wp),max(abs(Uold(i,3)),1.0_wp)]
      if(gscale_frz_on.and.allocated(gscale_frz))then
        ! round 23: norm with the gas scale of the base iterate (descent test of the line search)
        if(with_jac)gscale_frz(l)=max(abs(Uold(i,2)),abs(U(i,2)),gthru(l))
        if(gscale_frz(l)>0.0_wp)then
          norm_frz_last=max(norm_frz_last,abs(R(1,l))/scale(1),abs(R(2,l))/gscale_frz(l),abs(R(3,l))/scale(3))
        else
          if(R(2,l)/=0.0_wp)norm_frz_last=huge(1.0_wp)
          norm_frz_last=max(norm_frz_last,abs(R(1,l))/scale(1),abs(R(3,l))/scale(3))
        endif
      endif
      if(flux_scale)then
        ! Round 20: gas content and gas throughput of the cell itself; a cell without gas and
        ! without gas flux has an identically zero gas balance (no division, no floor)
        scale(2)=max(abs(Uold(i,2)),abs(U(i,2)),gthru(l))
        if(.not.(scale(2)>0.0_wp))then
          if(R(2,l)/=0.0_wp)norm=huge(1.0_wp)
          norm=max(norm,abs(R(1,l))/scale(1),abs(R(3,l))/scale(3));cycle
        endif
      endif
      norm=max(norm,maxval(abs(R(:,l))/scale))
    enddo
    if(.not.ieee_is_finite(norm))call failure(4000,0,'RESIDUAL')
  contains
    subroutine bflux(uc,q_,f_,code_)
      !! Round 24 (separator_model='DYNAMIC'): the outlet pressure is the root of the gas balance of the separator
      !! for the outlet face flux of that same pressure (secant iteration on p starting at the accepted pressure;
      !! deterministic for given uc). The returned flux is the flux of the root; the finite-difference boundary
      !! Jacobian, which calls this routine, therefore contains d(p_s)/dU. Otherwise: bflux_raw unchanged.
      real(wp),intent(in)::uc(3)
      integer,intent(in)::q_
      real(wp),intent(out)::f_(3)
      integer,intent(out)::code_
      real(wp)::pa,pb,pc,ga,gb,sa,sb
      integer::it_
      if(.not.(q_==2.and.sep_dyn_on))then
        call bflux_raw(uc,q_,f_,code_);return
      endif
      sep_solve_total=sep_solve_total+1
      pa=sep_p/this%cfg%omega_P;sep_p_try=pa
      call bflux_raw(uc,2,f_,code_)
      if(code_/=0)return
      call separator_residual(pa,f_,ga,sa,code_)
      if(code_/=0)return
      sep_last_iters=1
      if(abs(ga)<=4*epsilon(1.0_wp)*sa)return
      pb=pa*(1.0_wp+1e-6_wp)
      do it_=1,40
        sep_p_try=pb
        call bflux_raw(uc,2,f_,code_)
        if(code_/=0)return
        call separator_residual(pb,f_,gb,sb,code_)
        if(code_/=0)return
        sep_last_iters=it_+1;sep_iter_total=sep_iter_total+1
        ! converged at round-off of the balance, or the secant step no longer changes p
        if(abs(gb)<=4*epsilon(1.0_wp)*sb.or.gb==ga)exit
        pc=pb-gb*(pb-pa)/(gb-ga)
        if(.not.(pc>0.0_wp))then
          code_=EQ_SEP_NOROOT;return
        endif
        if(abs(pc-pb)<=2*epsilon(1.0_wp)*abs(pb))exit
        pa=pb;ga=gb;pb=pc
      enddo
      if(it_>40)code_=EQ_SEP_NOROOT
      ! a stalled secant far from the root is a failure, never an accepted flux
      if(code_==0.and.abs(gb)>64*epsilon(1.0_wp)*sb)code_=EQ_SEP_NOROOT
    end subroutine
    subroutine bflux_raw(uc,q_,f_,code_)
      !! boundary flux of the residual. Round 20 (riser_head_outlet='TRACE'): while the gas head is
      !! tracked in the last riser cell the outlet sees the state next to it, the liquid part of the
      !! reconstruction (as every interior face of a tracked cell does), through the single-phase
      !! liquid outlet with the same prescribed pressure. Default: the cell average, unchanged.
      real(wp),intent(in)::uc(3)
      integer,intent(in)::q_
      real(wp),intent(out)::f_(3)
      integer,intent(out)::code_
      real(wp),allocatable::ut(:,:)
      real(wp)::p2(3),lq(3),fr_,sf_
      if(q_==2.and.head_cell==hi.and.outlet_trace_on)then
        ut=U;ut(hi,:)=uc
        call tracked_split(this,ut,hi,3,p2,lq,fr_,sf_,code_,u1_lo)
        if(code_/=0)then
          code_=600+abs(code_);return
        endif
        ut(hi,:)=lq
        call single_phase_boundary(ut,this%cfg,1,.false.,f_,code_)
        outlet_trace_count=outlet_trace_count+1
      else
        call boundary_flux(uc,this%cfg%thetav(hi*(q_-1)+lo*(2-q_)),this%cfg,q_==1,f_,code_)
      endif
    end subroutine
    subroutine failure(code_at_site,location,stage)
      integer,intent(in)::code_at_site,location
      character(len=*),intent(in)::stage
      character(len=512)::diag_path
      integer::diag_unit,diag_ist
      status=code_at_site
      if(present(failure_index))failure_index=location
      if(present(failure_stage))failure_stage=stage
      call get_environment_variable('PRIMS_ASSEMBLY_FAIL_OUT',diag_path,status=diag_ist)
      if(diag_ist==0.and.len_trim(diag_path)>0)then
        open(newunit=diag_unit,file=trim(diag_path),position='append',action='write')
        write(diag_unit,'(i0,",",i0,",",a,6(",",i0),",",l1)')code_at_site,location,trim(stage),face_diff_last,with_jac
        close(diag_unit)
      endif
      call get_environment_variable('PRIMS_SEAL_WAVE_OUT',diag_path,status=diag_ist)
      if(diag_ist==0.and.len_trim(diag_path)>0.and.stage=='FACE')then
        open(newunit=diag_unit,file=trim(diag_path),position='append',action='write')
        write(diag_unit,'(i0,",",i0,10(",",es24.16),6(",",es24.16))')code_at_site,location,junction_seal_wave_last, &
          U(location,:),U(min(location+1,size(U,1)),:)
        close(diag_unit)
      endif
    end subroutine failure
  end subroutine

  subroutine simulate(this,U,vns,thetav,T,max_iter,it_target,use_it_target,it_p,dt_fac_min,dt_fac_max, &
       dt_growth,dt_shrink,newton_fast,newton_slow,status)
    class(pipeline_riser_simulator_t),intent(inout)::this
    real(wp),intent(inout)::U(:,:)
    real(wp),intent(in)::vns(:),thetav(:),T
    integer(i4),intent(in),optional::max_iter,it_target,newton_fast,newton_slow
    logical,intent(in),optional::use_it_target
    real(wp),intent(in),optional::it_p,dt_fac_min,dt_fac_max,dt_growth,dt_shrink
    integer,intent(out),optional::status
    real(wp),allocatable::old(:,:),trial(:,:),work(:,:),r(:,:),rt(:,:),a(:,:,:),b(:,:,:),c(:,:,:),dx(:,:)
    ! Round 12 (u1_storage='DELTA'): low-order words of U(:,1) for U, old, trial and work
    ! (allocated only with the option; unallocated = absent in assemble).
    real(wp),allocatable::ulo(:),ulo_old(:),ulo_trial(:),ulo_work(:),lag_keep(:,:,:)
    real(wp),allocatable::dprev(:,:,:)
    real(wp)::norm_before_update
    ! Round 13 (time_scheme='BDF2'): previous accepted state, its DELTA low word, history
    ! increment, effective step, step ratio data, ledger increments and configuration memory.
    real(wp),allocatable::old2(:,:),ulo_old2(:),hist(:,:)
    ! round 23 (bdf2_remap_history): remap increments of the accepted step, and counters
    real(wp),allocatable::rmp(:,:),rmp_lo(:)
    ! round 23: tabulated boundary data (time s, value) and the conversion to non-dimensional units
    real(wp),allocatable::tabg(:,:),tabp(:,:)
    integer::tab_code
    logical::rmp_shift,rmp_restart,rmp_event
    integer::diag_rmp_shifts,diag_rmp_restarts
    real(wp),allocatable::a2(:,:,:),c2(:,:,:)
    real(wp)::dte,dt_prev,gam_h,rat,inc_in(2),inc_out(2),inc_base(2,2),cfg_now,cfg_prev
    logical::bdf2_on,have_hist,use_hist,have_cfg,retry_be,ext_ok,hist_adm
    integer::unithist
    integer::ext_code,unitbdf
    character(len=12)::bdf_reason
    ! round 27.2: .true. after a restart with restart_closure_change='REPLAY' and a different riser closure
    logical::closure_replay
    real(wp)::nt_full,fi_f(3),fo_f(3)
    integer::code_full,it_picard
    real(wp),allocatable::az(:,:,:),bz(:,:,:),cz(:,:,:),original_direction(:,:)
    real(wp)::tcur,dt,norm,nt,lambda,fin(3),fout(3),fi2(3),fo2(3),inventory0(2),inventory(2),in_sum(2),out_sum(2)
    real(wp)::next_output,next_field,last_print,wall0,wall1,remaining,dt_next
    integer::lo,hi,n,step,it,code,ls,info,maxsteps,rej,unitmon,unitfield,unitstat,i,k,lastcode,finstatus,unitt1
    logical::accepted,converged,requested_full_jac,diagnose_burr15
    logical::dynamic_on,regime_hold
    ! Round 27.7: junction trace regime (BURR_TD)
    logical::jtr_on,jt_retry_done
    integer::jt_want,unitjtr,jt_cid0
    real(wp)::dga(3),dgb(3)
    integer,allocatable::dgf(:)
    integer::unitgaspos,gaspos_steps
    ! Round 19: run-status diagnostics, written for every time integrator
    integer(int64)::diag_gaspos_faces,diag_exp_updates
    integer::diag_remaps,unithg,diag_head_fallbacks
    real(wp)::diag_gaspos_mass,diag_rh_max(3),diag_remap_max(3),diag_remap_sum(3),diag_mass_max(2),diag_mom_max
    real(wp)::diag_last_seal,diag_last_period,head_alpha_last
    real(wp)::diag_gas_relres,diag_gas_absres_max,diag_gas_absres_sum,diag_gas_min
    real(wp)::diag_mompre_max(2),diag_mompre_summax,diag_bin_rel(8),diag_bin_abs(8),diag_remap_defect(3)
    integer::diag_bin_n(8)
    logical::gas_exp,riser_on,liq_exp,liq_zero
    integer::diag_liq_exp_updates,diag_liq_zero_holds
    integer::unitriser,head_event,riser_counts(4)
    real(wp)::hg_fm(3),hg_fp(3),hg_cand(6),hg_keep(2)
    integer::hg_k
    real(wp)::head_offset,riser_diag(4)
    real(wp)::gaspos_run_min
    integer::dgc
    integer::unitfront,front_event,front_formed,front_cross_up,front_cross_down,front_vanished,front_lax_bad,front_steps
    real(wp)::frus(3),frul(3),frphi,frsf,front_offset,front_remap(3),front_lax,frpos,front_rh(3),front_xmax
    integer::unitregime,regime_updates_step,nchg,first_drift,unitrfr
    integer,allocatable::regime_new(:)
    real(wp),allocatable::regime_margin(:)
    real(wp)::regime_maxm
    integer::unitburr15,unitsteps,unitmass,unittrials,unitbc,ib,initial_flux_status,unitmom
    real(wp)::next_checkpoint_s
    logical::restarted
    ! Round 20 (global_balance): independent balance of the accepted step
    integer::unitgb,gb_code
    ! round 24: lumped equipment, balance of the coupled system (pipe-riser + separator + feed volume) per phase:
    ! increments of supply / discharge with the recursion of the time scheme (liquid supply, gas supply, liquid
    ! discharge, gas discharge), their sums, initial inventory, balance and its maximum
    integer::uniteq,unitcr
    logical::equip_on,eq_restored
    real(wp)::eqb_inc(4),eqb_cum(4),eqb_S0(2),eqb_bal(2),eqb_max(2),eqb_S(2),eqb_x(4)
    ! Round 20: dissolved heads; fixed-point start of the head (roots found, selections without a root)
    integer::diag_head_dissolved,diag_head_roots,diag_head_noroot,unithr
    ! round 22: outlet remap of the riser head
    integer::unithx,diag_head_exits
    real(wp)::diag_head_exit_sum(3),diag_head_exit_max(3)
    logical::head_exit_on,head_nojump,head_dissolve_pending
    ! round 22: correction of the outlet mass integral of the step by the exit remap (kg; zero otherwise) and
    ! its event flag: the remap changes the inventory of the domain discontinuously, so the BDF2 history
    ! (which would carry the jump into the next steps as if it were a rate) restarts with backward Euler
    real(wp)::exit_out_corr(2)
    logical::exit_remap_event
    integer::diag_head_nojump
    character(len=512)::jac_audit_path,jac_audit_base,ntrace_path
    logical::ntrace_on
    integer::jac_audit_stat
    logical::jac_audit_done
    ! Round 21 (diagnostic): audits at given physical times (PRIMS_JAC_AUDIT_TIMES)
    real(wp)::jac_audit_times(16)
    integer::jac_audit_ntimes,jac_audit_next
    real(wp)::gb_inv0(3),gb_inv1(3),gb_inv2(3),gb_src(3),gb_grav,gb_jump(3),gb_res(3),gb_cum(3),gb_fin(3),gb_fout(3),gb_dt
    integer::last_trial_status,last_trial_index,last_backtrack
    real(wp)::last_lambda,proposal_norm
    logical::linearized_fd
    character(len=32)::termination_reason
    ! round 27 (domain_monitor, opt-in): run-time domain events of accepted states
    logical::dommon_on,dommon_stop,dom_active(5)
    integer::unitdom,dom_steps(5),dom_starts(5),dommon_stop_code
    character(len=16)::last_trial_stage
    integer::jacobian_evaluations,residual_evaluations,linear_solves,backtrack_trials,newton_iterations,prepare_calls
    integer(int64)::clock_start,clock_now,clock_rate
    real(wp)::base_mass_flux(2,2),trial_base_mass_flux(2,2),accepted_base(2,2),accepted_in(2),accepted_out(2)
    real(wp)::base_sum(2,2),base_abs(2,2),in_abs(2),out_abs(2),massflow_scale,mass_scale
    real(wp)::mass0(2,3),mass_previous(2,3),mass_current(2,3),mass_residual(2,3),mass_residual_sum(2,3)
    integer :: unitactive,active_kind,active_index,active_status,active_candidate_status,active_ls,active_objective,active_solves
    real(wp) :: active_margin,active_predicted,active_candidate_margin,original_lambda
    logical :: active_direction
    real(wp)::step_balance(2,3),cpu_previous,cpu_now,elapsed_wall
    lo=first_physical_cell(this%cfg);hi=last_physical_cell(this%cfg);n=hi-lo+1
    if(present(status))status=1
    requested_full_jac=this%cfg%jac_dissipation_fd
    if(this%cfg%use_muscl)then
      write(*,'(a)') 'FV1 verified path requires use_muscl=.false.; MUSCL transient is not qualified.'
      return
    endif
    if(.not.allocated(this%cfg%cell_width))then
      write(*,'(a)') 'Exact finite-volume cell widths are required.'
      return
    endif
    allocate(old(size(U,1),3),trial(size(U,1),3),work(size(U,1),3),r(3,n),rt(3,n),a(3,3,n),b(3,3,n),c(3,3,n),dx(3,n), &
      az(3,3,n),bz(3,3,n),cz(3,3,n),original_direction(3,n))
    maxsteps=10000000;if(present(max_iter))maxsteps=max_iter
    if(present(dt_growth))this%dt_growth=dt_growth
    if(present(dt_shrink))this%dt_shrink=dt_shrink
    dt=min(this%cfg%dt_start,this%max_dt)
    if(dt<=0)dt=min(0.01_wp/this%cfg%omega_t,this%max_dt)
    tcur=0;step=0;rej=0;in_sum=0;out_sum=0;lastcode=0;finstatus=0
    restarted=len_trim(this%cfg%restart_file)>0
    outlet_trace_on=trim(this%cfg%riser_head_outlet)=='TRACE';outlet_trace_count=0;gb_cum=0;asm_junction_f3=0
    diag_head_dissolved=0;diag_head_roots=0;diag_head_noroot=0
    diag_head_exits=0;diag_head_exit_sum=0;diag_head_exit_max=0
    head_exit_on=trim(this%cfg%riser_head_exit)=='REMAP'
    exit_out_corr=0.0_wp;exit_remap_event=.false.
    head_nojump=trim(this%cfg%riser_head_dissolve)=='NO_JUMP';head_dissolve_pending=.false.;diag_head_nojump=0
    rmp_shift=.false.;rmp_restart=trim(this%cfg%bdf2_remap_history)=='RESTART'
    rmp_event=.false.;diag_rmp_shifts=0;diag_rmp_restarts=0
    allocate(rmp(size(U,1),3),rmp_lo(size(U,1)));rmp=0.0_wp;rmp_lo=0.0_wp
    bc_tab_gas_on=len_trim(this%cfg%inlet_gas_table)>0;bc_tab_ps_on=len_trim(this%cfg%separator_pressure_table)>0
    if(bc_tab_gas_on)call read_table(trim(this%cfg%inlet_gas_table),tabg)
    if(bc_tab_ps_on)call read_table(trim(this%cfg%separator_pressure_table),tabp)
    if(bc_tab_gas_on.or.bc_tab_ps_on)then
      ! round 23: defined values for the initial boundary diagnostic (the time loop sets those of each step)
      bc_mug_now=this%cfg%mug;bc_nps_now=this%cfg%nPs
      if(.not.restarted)then
        call set_table_bc(0.0_wp,tab_code)
        if(tab_code/=0)then
          bc_mug_now=this%cfg%mug;bc_nps_now=this%cfg%nPs
        endif
      endif
    endif
    if(head_exit_on)then
      open(newunit=unithx,file=trim(this%cfg%out_dir)//'/riser_head_exit.csv',status='replace')
      write(unithx,'(a)')'step,time_s,dt_s,phi,alpha_B,head_speed_m_s,overshoot_m,dM_liquid_kg,dM_gas_kg,dP_momentum_kg_m_s,'// &
        'rh_liquid_kg_m2_s,rh_gas_kg_m2_s,rh_momentum_Pa,alpha_cell_before,alpha_cell_after'
    endif
    call get_environment_variable('PRIMS_JAC_AUDIT_OUT',jac_audit_path,status=jac_audit_stat)
    jac_audit_done=.not.(jac_audit_stat==0.and.len_trim(jac_audit_path)>0)
    jac_audit_base=jac_audit_path;jac_audit_ntimes=0;jac_audit_next=1
    ! round 27.3: write-only Newton trace (looked up once; the per-iteration call is a no-op without it)
    call get_environment_variable('PRIMS_NEWTON_TRACE_OUT',ntrace_path,status=jac_audit_stat)
    ntrace_on=jac_audit_stat==0.and.len_trim(ntrace_path)>0
    if(.not.jac_audit_done)call jac_audit_read_times()
    if(trim(this%cfg%riser_head_start)=='FIXED_POINT')then
      open(newunit=unithr,file=trim(this%cfg%out_dir)//'/riser_head_roots.csv',status='replace')
      write(unithr,'(a)')'step,time_s,kind,alpha_B,junction_status,alpha_riser_trace,residual'
    endif
    if(this%cfg%global_balance)then
      open(newunit=unitgb,file=trim(this%cfg%out_dir)//'/global_balance.csv',status='replace')
      write(unitgb,'(a)')'step,time_s,dt_s,front_event,head_event,source_status,'// &
        'Ml_before_kg,Ml_converged_kg,Ml_after_kg,Ml_in_kg,Ml_out_kg,Ml_junction_jump_kg,Ml_residual_kg,Ml_residual_cum_kg,Ml_bookkeeping_kg,'// &
        'Mg_before_kg,Mg_converged_kg,Mg_after_kg,Mg_in_kg,Mg_out_kg,Mg_junction_jump_kg,Mg_residual_kg,Mg_residual_cum_kg,Mg_bookkeeping_kg,'// &
        'P_before_kg_m_s,P_converged_kg_m_s,P_after_kg_m_s,P_in_kg_m_s,P_out_kg_m_s,P_gravity_kg_m_s,P_friction_kg_m_s,'// &
        'P_junction_jump_kg_m_s,P_residual_kg_m_s,P_residual_cum_kg_m_s,P_bookkeeping_kg_m_s,P_residual_relative'
    endif
    next_output=0;next_field=0;last_print=-huge(1.0_wp)
    next_checkpoint_s=this%cfg%checkpoint_interval_s
    termination_reason='COMPLETED'
    last_trial_status=0;last_trial_index=0;last_trial_stage='NONE';last_backtrack=0
    last_lambda=0.0_wp;proposal_norm=ieee_value(0.0_wp,ieee_quiet_nan)
    linearized_fd=requested_full_jac
    ib=lo+this%cfg%N_pipe-1
    base_sum=0;base_abs=0;in_abs=0;out_abs=0;mass_residual=0;mass_residual_sum=0;step_balance=0
    accepted_in=ieee_value(0.0_wp,ieee_quiet_nan);accepted_out=accepted_in
    accepted_base=ieee_value(0.0_wp,ieee_quiet_nan);initial_flux_status=0
    massflow_scale=this%cfg%omega_rho*this%cfg%omega_u*this%cfg%AREA
    mass_scale=this%cfg%omega_rho*this%cfg%AREA*this%cfg%Lr
    jacobian_evaluations=0;residual_evaluations=0;linear_solves=0;backtrack_trials=0;newton_iterations=0;prepare_calls=0
    call cpu_time(wall0);cpu_previous=wall0
    call system_clock(clock_start,clock_rate)
    call mass_inventory(U,mass0);mass_previous=mass0
    equip_on=sep_dyn_on.or.feed_dyn_on;eq_restored=.false.
    eqb_inc=0.0_wp;eqb_cum=0.0_wp;eqb_S0=0.0_wp;eqb_bal=0.0_wp;eqb_max=0.0_wp
    if(equip_on)then
      open(newunit=uniteq,file=trim(this%cfg%out_dir)//'/equipment.csv',status='replace')
      write(uniteq,'(a)')'step,time_s,dt_s,p_sep_Pa,Mg_sep_kg,Ml_sep_kg,Vg_sep_m3,mg_riser_to_sep_kg_s,ml_riser_to_sep_kg_s,'// &
        'mg_sep_valve_kg_s,ml_sep_valve_kg_s,p_feed_Pa,M_feed_kg,mg_feed_to_pipe_kg_s,mg_supply_kg_s,p_inlet_Pa,'// &
        'system_l_kg,system_g_kg,supply_l_cum_kg,supply_g_cum_kg,discharge_l_cum_kg,discharge_g_cum_kg,'// &
        'balance_l_kg,balance_g_kg,sep_iterations,exit_remap_l_kg,exit_remap_g_kg'
      if(cran_on)then
        ! round 25: states of S104/S101 and of the controllers of the accepted residual (before the exit-remap transfer)
        open(newunit=unitcr,file=trim(this%cfg%out_dir)//'/cranfield.csv',status='replace')
        write(unitcr,'(a)')'step,time_s,p_S104_Pa,p_S101_Pa,z_S104_m,level_error,Ml_S104_kg,Mg_S104_kg,Mg_S101_kg,'// &
          'Vg_S104_m3,mg_riser_kg_s,ml_riser_kg_s,ml_V126_kg_s,mg_line_kg_s,mg_vent_kg_s,vL,uL,yL,xI_L,ef_L,vP,uP,yP,'// &
          'xI_P,dp_V126_Pa,inner_iterations'
      endif
    endif
    call cpu_time(cpu_now)
    do k=1,2
      inventory0(k)=sum(U(lo:hi,k)*this%cfg%cell_width(lo:hi))*this%cfg%omega_rho*this%cfg%AREA*this%cfg%Lr
    enddo
    open(newunit=unitmon,file=trim(this%cfg%out_dir)//'/monitor.csv',status='replace')
    write(unitmon,'(a)') 'time_s,dt_s,p_in_Pa,p_pipe_end_Pa,p_riser_base_Pa,p_out_cell_Pa,p_separator_Pa,'// &
       'alpha_pipe_end,alpha_riser_base,alpha_out,jl_out_m_s,jg_out_m_s,mdot_l_out_kg_s,mdot_g_out_kg_s,'// &
       'Ml_kg,Mg_kg,Ml_pipe_kg,Mg_pipe_kg,Ml_riser_kg,Mg_riser_kg,'// &
       'Ml_in_integral_kg,Mg_in_integral_kg,Ml_out_integral_kg,Mg_out_integral_kg,balance_l_kg,balance_g_kg,newton_iterations,rejected_steps,'// &
       'mdot_l_base_kg_s,mdot_g_base_kg_s,p_junction_Pa,alpha_pipe_trace,alpha_riser_trace,mdot_g_unconstrained_kg_s,blocking_active,'// &
       'holdup_liquid_base,holdup_liquid_out,mdot_l_in_kg_s,mdot_g_in_kg_s,'// &
       'Ml_in_abs_integral_kg,Mg_in_abs_integral_kg,Ml_out_abs_integral_kg,Mg_out_abs_integral_kg,'// &
       'Ml_base_integral_kg,Mg_base_integral_kg,Ml_base_abs_integral_kg,Mg_base_abs_integral_kg,'// &
       'Ml_base_right_integral_kg,Mg_base_right_integral_kg,Ml_base_right_abs_integral_kg,Mg_base_right_abs_integral_kg'
    if(trim(this%cfg%junction_transmission)=='T1')then
      ! T1 only (T2 outputs stay byte-identical): both junction pressure traces.
      open(newunit=unitt1,file=trim(this%cfg%out_dir)//'/junction_transmission.csv',status='replace')
      write(unitt1,'(a)')'time_s,p_L_star_Pa,p_R_star_Pa,dp_RL_Pa,Gl_star_kg_m2_s,Gg_star_kg_m2_s,F3_star_Pa,'// &
        'alpha_pipe_star,alpha_riser_star,face_status'//trim(merge( &
        ',configuration,front_speed_m_s,g0_kg_m2_s',repeat(' ',41),trim(this%cfg%junction_seal)/='OFF'))
    endif
    open(newunit=unitbc,file=trim(this%cfg%out_dir)//'/boundary_conditions.csv',status='replace')
    write(unitbc,'(a)')'step,time_s,dt_s,reduced_phase,status_in,status_out,nin_in,nin_out,nzero_in,nzero_out,'// &
      'nwaves_in,nwaves_out,spectrum_status_in,spectrum_status_out,mdot_l_eff_kg_s,mdot_g_eff_kg_s,'// &
      'mdot_l_target_kg_s,mdot_g_target_kg_s,p_in_face_Pa,p_out_EOS_Pa,p_out_flux_Pa,Pt_Pa,'// &
      'rm_l_kg_s,rm_g_kg_s,rp_Pa,relative_l,relative_g,rhol_in_kg_m3,rhog_in_kg_m3,jl_eff_m_s,jg_eff_m_s,'// &
      'recompute_max_nd,Ql_eff_m3_s,Qg_eff_m3_s,UBL1,UBL2,UBL3,UBR1,UBR2,UBR3,UiL1,UiL2,UiL3,UiR1,UiR2,UiR3'
    open(newunit=unitfield,file=trim(this%cfg%out_dir)//'/fields.csv',status='replace')
    write(unitfield,'(a)') 'time_s,s_m,theta_rad,alpha,holdup_liquid,p_Pa,ul_m_s,ug_m_s,rhol_kg_m3,rhog_kg_m3'
    diagnose_burr15=trim(this%cfg%pipe_regime_mode)=='AUTO_BURR15'
    if(diagnose_burr15)then
      open(newunit=unitburr15,file=trim(this%cfg%out_dir)//'/burr15.csv',status='replace')
      write(unitburr15,'(a)') 'time_s,s_m,closure_id,status,hL_over_D,ug2_m2_s2,ug2_critical_m2_s2,margin_m2_s2,unstable'
    endif
    front_subcell_on=trim(this%cfg%junction_front)=='SUBCELL'.and.this%cfg%N_pipe>=2
    front_last=0;front_alpha_s=0;front_cell=0;front_offset=0;front_remap=0;front_lax=0;front_event=0;front_pref=0
    front_formed=0;front_cross_up=0;front_cross_down=0;front_vanished=0;front_lax_bad=0;front_steps=0
    gaspos_mode=0;gaspos_steps=0;gaspos_run_min=1.0_wp
    diag_gaspos_faces=0;diag_exp_updates=0;diag_remaps=0;diag_head_fallbacks=0;diag_gaspos_mass=0;diag_rh_max=0
    diag_remap_max=0;diag_remap_sum=0;diag_mass_max=0;diag_mom_max=0;diag_last_seal=-1;diag_last_period=0;head_alpha_last=0
    boundary_forward_total=0;junction_h4_expand_count=0
    diag_gas_relres=0;diag_gas_absres_max=0;diag_gas_absres_sum=0;diag_gas_min=huge(1.0_wp)
    diag_mompre_max=0;diag_mompre_summax=0;diag_bin_rel=0;diag_bin_abs=0;diag_remap_defect=0;diag_bin_n=0
    gas_exp=trim(this%cfg%newton_gas_update)=='EXPONENTIAL'
    ! round 27.2 (opt-in): multiplicative update of a decreasing LIQUID mass (evanescent liquid, gas limit)
    liq_exp=trim(this%cfg%newton_liquid_update)=='EXPONENTIAL'.or.trim(this%cfg%newton_liquid_update)=='ACTIVE_SET'
    liq_zero=trim(this%cfg%newton_liquid_update)=='ACTIVE_SET';diag_liq_exp_updates=0;diag_liq_zero_holds=0
    riser_on=trim(this%cfg%riser_front)=='HEAD'.and.front_subcell_on
    head_cell=0;head_alpha=0;head_pref=0;junction_rstar_last=0
    head_event=0;riser_counts=0;head_offset=0;riser_diag=0
    if(riser_on)then
      open(newunit=unitriser,file=trim(this%cfg%out_dir)//'/riser_front.csv',status='replace')
      write(unitriser,'(a)')'step,time_s,head_event,head_cell_from_junction,head_liquid_fraction,head_position_m,head_speed_m_s,head_alpha_B'
      open(newunit=unithg,file=trim(this%cfg%out_dir)//'/riser_head_guess.csv',status='replace')
      write(unithg,'(a)')'step,time_s,candidate,alpha_B_guess,junction_status'
    endif
    if(trim(this%cfg%gas_flux_positivity)=='PROBE')gaspos_mode=1
    if(trim(this%cfg%gas_flux_positivity)=='LIMITED')gaspos_mode=2
    liqpos_on=trim(this%cfg%liquid_flux_positivity)=='LIMITED'.or.trim(this%cfg%liquid_flux_positivity)=='BOUND'
    liqpos_jac=trim(this%cfg%liquid_flux_positivity)=='BOUND';liqpos_faces=0
    jrev_on=trim(this%cfg%junction_gas_reversal)=='MIRROR_SLUG'.or.trim(this%cfg%junction_gas_reversal)=='MIRROR_H7R'
    jrev_solves=0;jrev_gap_seals=0
    h7r_mix_scale=trim(this%cfg%junction_h7r_scale)=='MIXTURE'
    curve_int_on=trim(this%cfg%junction_t1_acoustic_curve)=='INTEGRAL';curve_int_calls=0;curve_int_events=0;curve_int_g0_rescues=0
    curve_int_slides=0;curve_int_slide_steps=0;curve_int_slide_exits=0;curve_int_contractions=0;curve_int_contract_parts=0
    curve_loc_contractions=0;curve_loc_failures=0
    curve_int_adapt_steps=0;curve_int_adapt_rejects=0;curve_int_adapt_halvings=0
    curve_m_mult=1;curve_m_mult_max=1;curve_m_raised=.false.
    curve_refine_raises=0;curve_refine_steps=0;curve_refine_resolves=0
    frz_rec_retries=0;frz_rec_accepts=0;frz_rec_refusals=0
    curve_int_transversal=0;curve_int_grazes=0;curve_int_graze_rmax=0.0_wp;curve_int_trans_rmin=huge(1.0_wp)
    curve_int_graze_ramax=0.0_wp
    skh_on=trim(this%cfg%stratified_stability)=='BARNEA1991';skh_cnt=0;skh_t=0.0_wp;skh_unit=-1;skh_open=.false.
    if(skh_on)then
      open(newunit=skh_unit,file=trim(this%cfg%out_dir)//'/stratified_stability_events.csv',status='replace')
      skh_open=.true.
      write(skh_unit,'(a)')'time_s,closure,alpha,p_Pa,ul_m_s,ug_m_s,Re_l,hL_D,IKH_m2_s2,VKH_m2_s2,X_TD,C_V_m_s,'// &
        'C_IV_m_s,F_RL_Pa_m,class'
    endif
    face_fd_fallback=curve_int_on.or.h7r_mix_scale
    h7r_on=trim(this%cfg%junction_gas_reversal)=='MIRROR_H7R';h7r_tries=0;h7r_solves=0;h7r_fail=0;h4_retries=0;h4_full_solves=0
    if(trim(this%cfg%gas_flux_positivity)=='LIMITED_UP')gaspos_mode=3
    bound_gas_speed=trim(this%cfg%gas_flux_bound_speed)=='GAS'
    gscale_frz_on=trim(this%cfg%gas_residual_scale)=='FLUX_FROZEN'
    if(gaspos_mode>0)then
      open(newunit=unitgaspos,file=trim(this%cfg%out_dir)//'/gas_flux_limiter.csv',status='replace')
      write(unitgaspos,'(a)')'step,time_s,limited_faces,min_psi,face_left_cell,U2_L_kg_m3,U2_R_kg_m3,'// &
        'F2_roe_kg_m2_s,F2_upwind_kg_m2_s,bound_kg_m2_s,beta_m_s'
    endif
    front_rh=0;front_xmax=0
    if(front_subcell_on)then
      open(newunit=unitfront,file=trim(this%cfg%out_dir)//'/front.csv',status='replace')
      write(unitfront,'(a)')'step,time_s,configuration,event,front_cell_from_junction,phi,front_position_m,'// &
        'front_speed_m_s,alpha_S,alpha_offset,split_residual,lax_margin_m_s,remap_liquid,remap_gas,remap_momentum,'// &
        'rh_liquid_kg_m2_s,rh_gas_kg_m2_s,rh_momentum_Pa'
    endif
    dynamic_on=trim(this%cfg%closure_selection)=='DYNAMIC_BURR'
    jtr_on=dynamic_on.and.(trim(this%cfg%junction_trace_regime)=='BURR_TD'.or. &
      trim(this%cfg%junction_trace_regime)=='CHARACTERISTIC')
    jt_cid=0;jt_cid0=0;jt_switches=0;jt_retries=0;jt_inconsistent=0;jt_drift_steps=0;jt_pd_fallbacks=0
    jt_retry_done=.false.
    if(jtr_on)then
      open(newunit=unitjtr,file=trim(this%cfg%out_dir)//'/junction_trace_regime.csv',status='replace')
      write(unitjtr,'(a)')'step,time_s,trace_closure,switches_total,retries_total,inconsistent_total'
    endif
    regime_hold=.false.;regime_updates_step=0;nchg=0
    if(allocated(dyn_closure))deallocate(dyn_closure)
    if(dynamic_on)then
      allocate(dyn_closure(this%cfg%num_dummy_cells+this%cfg%N_pipe),regime_new(this%cfg%num_dummy_cells+this%cfg%N_pipe), &
        regime_margin(this%cfg%num_dummy_cells+this%cfg%N_pipe))
      dyn_closure=this%cfg%closure_pipe
      regime_updates_total=0;regime_inconsistent_steps=0;regime_changes_total=0
      open(newunit=unitregime,file=trim(this%cfg%out_dir)//'/regime.csv',status='replace')
      write(unitregime,'(a)')'step,time_s,n_drift,first_drift_cell,updates_in_step,consistent,max_margin_stratified_m2_s2,regimes'
      if(allocated(drp_diag))deallocate(drp_diag,drp_nroots)
      if(trim(this%cfg%burr_probe_basis)=='FLOW_RATES'.or.this%cfg%burr_probe_diagnostics)then
        allocate(drp_diag(this%cfg%num_dummy_cells+this%cfg%N_pipe,7),drp_nroots(this%cfg%num_dummy_cells+this%cfg%N_pipe))
        drp_diag=ieee_value(0.0_wp,ieee_quiet_nan);drp_nroots=-1
      endif
      if(this%cfg%burr_probe_diagnostics)then
        ! Round 27.8: decision basis audit of the step-start probe (accepted state): per step the number of drift cells
        ! whose flow-rate candidate is stratified-stable (state and flow bases disagree), and the last four pipe
        ! cells [closure, alpha(U), margin_state, G_l, G_g, alpha_s, margin_flow, nroots]
        open(newunit=unitrfr,file=trim(this%cfg%out_dir)//'/regime_flow_rates.csv',status='replace')
        write(unitrfr,'(a)',advance='no')'step,time_s,n_drift,n_drift_flow_stable,n_drift_no_flow_candidate,'// &
          'n_strat_flow_unstable,front_cell,trace_closure,trace_lambda2,trace_own,trace_adjacent'
        do i=3,0,-1
          write(unitrfr,'(8(a,i0))',advance='no')',k_N',-i,',alpha_N',-i,',mstate_N',-i,',Gl_N',-i,',Gg_N',-i, &
            ',alpha_s_N',-i,',mflow_N',-i,',nroots_N',-i
        enddo
        write(unitrfr,'(a)')''
      endif
    endif
    if(this%cfg%momentum_ledger)then
      ! P0.5 (opt-in): integral momentum balance of the ACCEPTED steps, same state,
      ! fluxes, sources and quadrature as the residual (SI; per unit area):
      !   storage  I = sum_i ds_i U3_i                    [kg/(m s)]
      !   fluxes   F3 at inlet, outlet and the two junction traces [Pa]
      !   sources  sum_i ds_i S3_i split into gravity and wall friction [Pa]
      !   residual sum_i ds_i R3_i/dt of the accepted state [Pa]
      ! dI_pipe/dt = F3_in - F3_jL + S_pipe (+ residual); dI_riser/dt = F3_jR - F3_out + S_riser.
      open(newunit=unitmom,file=trim(this%cfg%out_dir)//'/momentum_ledger.csv',status='replace')
      write(unitmom,'(a)') 'step,time_s,dt_s,I3_pipe_kg_m_s,I3_riser_kg_m_s,F3_in_Pa,F3_out_Pa,F3_junction_left_Pa,'// &
        'F3_junction_right_Pa,S_grav_pipe_Pa,S_fric_pipe_Pa,S_grav_riser_Pa,S_fric_riser_Pa,R3_pipe_Pa,R3_riser_Pa,status'
    endif
    open(newunit=unitsteps,file=trim(this%cfg%out_dir)//'/steps.csv',status='replace')
    write(unitsteps,'(a)') 'step,time_s,dt_s,newton_iterations,rejected_steps_total,residual_norm,'// &
      'newton_iterations_total,jacobian_evaluations_total,residual_evaluations_total,linear_solves_total,'// &
      'backtrack_trials_total,prepare_calls_total,cpu_total_s,cpu_since_previous_accept_s,wall_total_s'
    open(newunit=unitmass,file=trim(this%cfg%out_dir)//'/conservation.csv',status='replace')
    write(unitmass,'(a)') 'step,time_s,dt_s,residual_norm,flux_status,'// &
      'Ml_kg,Mg_kg,Ml_pipe_kg,Mg_pipe_kg,Ml_riser_kg,Mg_riser_kg,'// &
      'mdot_l_in_kg_s,mdot_g_in_kg_s,mdot_l_out_kg_s,mdot_g_out_kg_s,'// &
      'mdot_l_base_left_kg_s,mdot_g_base_left_kg_s,mdot_l_base_right_kg_s,mdot_g_base_right_kg_s,'// &
      'Ml_in_integral_kg,Mg_in_integral_kg,Ml_out_integral_kg,Mg_out_integral_kg,'// &
      'Ml_base_left_integral_kg,Mg_base_left_integral_kg,Ml_base_right_integral_kg,Mg_base_right_integral_kg,'// &
      'Ml_in_abs_integral_kg,Mg_in_abs_integral_kg,Ml_out_abs_integral_kg,Mg_out_abs_integral_kg,'// &
      'Ml_base_left_abs_integral_kg,Mg_base_left_abs_integral_kg,Ml_base_right_abs_integral_kg,Mg_base_right_abs_integral_kg,'// &
      'balance_l_kg,balance_g_kg,balance_l_pipe_kg,balance_g_pipe_kg,balance_l_riser_kg,balance_g_riser_kg,'// &
      'step_balance_l_kg,step_balance_g_kg,step_balance_l_pipe_kg,step_balance_g_pipe_kg,step_balance_l_riser_kg,step_balance_g_riser_kg,'// &
      'mass_residual_l_kg,mass_residual_g_kg,mass_residual_l_pipe_kg,mass_residual_g_pipe_kg,mass_residual_l_riser_kg,mass_residual_g_riser_kg,'// &
      'mass_residual_sum_l_kg,mass_residual_sum_g_kg,mass_residual_sum_l_pipe_kg,mass_residual_sum_g_pipe_kg,'// &
      'mass_residual_sum_l_riser_kg,mass_residual_sum_g_riser_kg'
    open(newunit=unittrials,file=trim(this%cfg%out_dir)//'/rejected_proposals.csv',status='replace')
    write(unittrials,'(a)') 'time_s,attempt_dt_s,iteration,backtrack,lambda,linearization_norm,proposal_norm,'// &
      'assembly_status,extended_index,stage,full_jacobian'
    if(trim(this%cfg%newton_globalization)=='ACTIVE_SET')then
      open(newunit=unitactive,file=trim(this%cfg%out_dir)//'/active_set.csv',status='replace')
      write(unitactive,'(a)') 'time_s,dt_s,iteration,constraint_kind,extended_index,margin_status,'// &
        'margin_before,linear_predicted_margin,active,accepted,lambda,proposal_norm,margin_after,direction_objective'
    endif
    ! Round 27 (P0.2): the step-0 checkpoint below writes the restart file BEFORE the time-scheme memory is
    ! initialised further down; without this line restart_step0.dat carried uninitialised stack bytes in
    ! have_hist, have_cfg, retry_be, inc_out and inc_base (non-deterministic file; a restart from step 0 restored
    ! them). Same values as the initialisation below, which is kept unchanged. bdf_reason (BDF2 runs) is the reason
    ! the first step will carry anyway (START at step 0).
    have_hist=.false.;use_hist=.false.;have_cfg=.false.;dt_prev=0.0_wp;gam_h=0.0_wp;retry_be=.false.
    inc_in=0.0_wp;inc_out=0.0_wp;inc_base=0.0_wp;cfg_now=0.0_wp;cfg_prev=0.0_wp;bdf_reason='START'
    ! Initial fluxes are diagnostic only and do not contribute to an integral.
    ! An unavailable diagnostic must not alter the solver's acceptance path.
    if(global_single_phase(U,this%cfg)>0)then
      call single_phase_boundary(U,this%cfg,global_single_phase(U,this%cfg),.true.,fin,code)
    else
      call boundary_flux(U(lo,:),thetav(lo),this%cfg,.true.,fin,code)
    endif
    if(code==0)then
      accepted_in=fin(:2)
    else
      initial_flux_status=3000+code
    endif
    if(global_single_phase(U,this%cfg)>0)then
      call single_phase_boundary(U,this%cfg,global_single_phase(U,this%cfg),.false.,fout,code)
    else
      call boundary_flux(U(hi,:),thetav(hi),this%cfg,.false.,fout,code)
    endif
    if(code==0)accepted_out=fout(:2)
    if(code/=0)then
      initial_flux_status=3000+code
      finstatus=code
      termination_reason='INITIAL_OUTLET'
    else if(.not.restarted)then
      call write_monitor(0.0_wp,0)
      call write_field()
    endif
    if(.not.restarted)then
    call write_mass_record(0.0_wp,0.0_wp,initial_flux_status)
    call write_boundary_record(0._wp)
    ! round 27 (P0.2): the step-0 checkpoint is written below, once the whole time-scheme state exists
    endif
    if(trim(this%cfg%u1_storage)=='DELTA')then
      allocate(ulo(size(U,1)),ulo_old(size(U,1)),ulo_trial(size(U,1)),ulo_work(size(U,1)))
      ulo=0.0_wp;ulo_old=0.0_wp;ulo_trial=0.0_wp;ulo_work=0.0_wp
      if(allocated(this%cfg%u1_lo_init))ulo=this%cfg%u1_lo_init
    endif
    bdf2_on=trim(this%cfg%time_scheme)=='BDF2'
    hist_adm=bdf2_on.and.trim(this%cfg%bdf2_admissibility)=='HISTORY'
    if(hist_adm)then
      open(newunit=unithist,file=trim(this%cfg%out_dir)//'/bdf2_history.csv',status='replace')
      write(unithist,'(a)')'step,time_s,dt_s,ratio_r,cell,component,U_n,U_nm1,history_term'
    endif
    have_hist=.false.;use_hist=.false.;have_cfg=.false.;dt_prev=0.0_wp;gam_h=0.0_wp;dte=dt;retry_be=.false.
    inc_in=0.0_wp;inc_out=0.0_wp;inc_base=0.0_wp;cfg_now=0.0_wp;cfg_prev=0.0_wp
    dommon_on=trim(this%cfg%domain_monitor)/='OFF';dommon_stop=trim(this%cfg%domain_monitor)=='STOP'
    dom_active=.false.;dom_steps=0;dom_starts=0;dommon_stop_code=0
    if(dommon_on)then
      open(newunit=unitdom,file=trim(this%cfg%out_dir)//'/domain_events.csv',status='replace')
      write(unitdom,'(a)')'step,time_s,code,event,transition,cell,variable,value,limit,category,stop_eligible'
    endif
    if(bdf2_on)then
      ! Round 14 (write-only, BDF2 runs only): method of every accepted step and why.
      open(newunit=unitbdf,file=trim(this%cfg%out_dir)//'/bdf2_steps.csv',status='replace')
      write(unitbdf,'(a)')'step,time_s,dt_s,method,reason,configuration,rejections_before,lax_margin_H7,alpha_pipe_front'
      allocate(old2(size(U,1),3));old2=U
      if(allocated(ulo))then
        allocate(ulo_old2(size(U,1)));ulo_old2=ulo
      endif
    endif
    if(muscl_on)then
      allocate(a2(3,3,n),c2(3,3,n));a2=0.0_wp;c2=0.0_wp;muscl_faces_total=0
    endif
    if(front_subcell_on)call front_initial()
    closure_replay=.false.
    if(restarted)call restart_read()
    if(equip_on.and..not.eq_restored)then
      ! coupled inventory of the starting state (equipment at the equilibrium of the deck)
      call mass_inventory(U,mass_current)
      eqb_S0=mass_current(:,1)+[sep_Ml,sep_Mg+feed_M]
      ! a BDF2 continuation needs the previous increment of the coupled inventory: the equipment start without
      ! history, so it is the pipe-riser increment restored from the file (zero at t = 0)
      eqb_inc=[inc_in(1),inc_in(2),inc_out(1),inc_out(2)]
      if(restarted)write(*,'(a)')'[RESTART] file without lumped-equipment state: equipment started at equilibrium'
    endif
    ! Round 27 (P0.2): step-0 checkpoint/restart after the DELTA words, the BDF2 history, the initial tracked front and
    ! the lumped equipment exist. Written before them (as up to R26), restart_step0.dat had no DELTA words and was
    ! refused by the very run that wrote it ('DELTA storage differs from this run'), and it missed the initial front.
    ! checkpoint.dat and restart.dat of step 0 are overwritten later, so no final output of a run changes.
    if(.not.restarted)call write_checkpoint()
    if(muscl_on)call initial_residual_report()
    do while(tcur<T.and.step<maxsteps.and.finstatus==0)
      remaining=T-tcur;dt=min(dt,remaining,this%max_dt)
      old=U;trial=U;accepted=.false.;converged=.false.;it_picard=0
      if(dynamic_on)then
        ! regimes of the accepted state, unless this pass repeats the step with the regimes of
        ! its converged state (regime_hold)
        if(.not.regime_hold)then
          call dynamic_regime_probe(this,U,regime_new,regime_margin,nchg,ulo)
          dyn_closure=regime_new;regime_changes_total=regime_changes_total+nchg;regime_updates_step=0
          if(jtr_on)then
            ! trace regime of the ACCEPTED state (state function: no memory, restart-safe)
            call jt_probe(U,jt_want);jt_cid=jt_want;jt_cid0=jt_cid;jt_retry_done=.false.
          endif
          if(this%cfg%burr_probe_diagnostics)call write_flow_rate_audit()
        endif
        regime_hold=.false.
      endif
      if(allocated(ulo))then
        ulo_old=ulo;ulo_trial=ulo
      endif
      termination_reason='COMPLETED'
      last_trial_status=0;last_trial_index=0;last_trial_stage='NONE';last_backtrack=0
      last_lambda=0.0_wp;proposal_norm=ieee_value(0.0_wp,ieee_quiet_nan)
      linearized_fd=this%cfg%jac_dissipation_fd
      prepare_calls=prepare_calls+1
      dte=dt;gam_h=0.0_wp;use_hist=.false.;ext_code=-1
      ext_ok=.false.
      if(.not.have_hist)then
        if(step==0)then
          bdf_reason='START'
        else if(bdf_reason/='REJECTION')then
          bdf_reason='EVENT'
        endif
      endif
      if(bdf2_on.and.have_hist.and..not.retry_be)then
        if(dt>2.0_wp*dt_prev)dt=2.0_wp*dt_prev
        ! Order reduction, not a clipping: when the linear extrapolation of a phase mass,
        ! U^n + r (U^n - U^{n-1}), is not positive, the history term would ask the new state
        ! for an inadmissible mass. That step is taken with backward Euler.
        work=old+(dt/dt_prev)*(old-old2)
        if(hist_adm)then
          ! Round 21: history term of the BDF2 residual, (1+g) U^n - g U^{n-1}, of both phase masses
          call bdf2_history_ok(ext_ok)
        else
        ext_ok=all(work(lo:hi,1:2)>0.0_wp)
        endif
        if(.not.ext_ok)then
          bdf2_positivity_restarts=bdf2_positivity_restarts+1;bdf_reason='POSITIVITY'
        endif
      endif
      if(ext_ok)then
        ! variable-step BDF2, r = dt/dt_prev <= 2 (zero-stable for r < 1 + sqrt(2)):
        !   [(1+2r)/(1+r) U - (1+r) U^n + r^2/(1+r) U^{n-1}]/dt + L(U) = 0
        ! <=> U - U^n - gamma (U^n - U^{n-1}) + dt_eff L(U) = 0
        rat=dt/dt_prev;gam_h=rat*rat/(1.0_wp+2.0_wp*rat);dte=dt*(1.0_wp+rat)/(1.0_wp+2.0_wp*rat)
        hist=gam_h*(old-old2)
        if(allocated(ulo))hist(:,1)=gam_h*((old(:,1)-old2(:,1))+(ulo_old-ulo_old2))
        use_hist=.true.
        if(trim(this%cfg%bdf2_dissipation)=='EXTRAPOLATED'.and.allocated(this%lagged_dissipation))then
          ! frozen dissipation at the extrapolated state U^n + r (U^n - U^{n-1}): second order
          work=old+rat*(old-old2)
          call apply_ghost_cells(work,this%cfg%num_dummy_cells)
          if(hist_adm)then
            ! exact zeros of the gas mass (liquid cells) stay zero in the extrapolation
            if(all(work(lo:hi,1)>0.0_wp).and.all(work(lo:hi,2)>0.0_wp.or.(old(lo:hi,2)==0.0_wp.and.old2(lo:hi,2)==0.0_wp))) &
              call this%prepare_dissipation(work,ext_code)
          else
          if(all(work(lo:hi,1:2)>0.0_wp))call this%prepare_dissipation(work,ext_code)
          endif
          if(ext_code/=0)bdf2_dissipation_fallbacks=bdf2_dissipation_fallbacks+1
        endif
      else if(allocated(hist))then
        deallocate(hist)
      endif
      skh_t=(tcur+dt)*this%cfg%omega_t
      if(ext_code/=0)call this%prepare_dissipation(old,code)
      if(ext_code==0)code=0
      if(code/=0.and.jtr_on)then
        ! Round 27.7 (BURR_TD): the junction face of the ACCEPTED state has no solution with this trace closure.
        if(jt_cid/=jt_cid0)then
          ! the alternative closure of a retry fails on the accepted state: back to the closure of the step start
          ! and to the ordinary rejection (smaller step)
          jt_cid=jt_cid0;jt_pd_fallbacks=jt_pd_fallbacks+1;rej=rej+1;dt=dt*this%dt_shrink
          if(dt<this%min_dt)then
            finstatus=8000+code;termination_reason='PREPARE_DISSIPATION';exit
          endif
          regime_hold=.true.;cycle
        else if(.not.jt_retry_done)then
          ! the other trace closure is tried once on the same accepted state (the state is not modified)
          jt_retry_done=.true.;jt_retries=jt_retries+1;jt_pd_fallbacks=jt_pd_fallbacks+1
          jt_cid=merge(this%cfg%closure_pipe_drift,0,jt_cid==0)
          regime_hold=.true.;cycle
        endif
      endif
      if(code/=0)then
        finstatus=8000+code
        termination_reason='PREPARE_DISSIPATION'
        exit
      endif
      if(bc_tab_gas_on.or.bc_tab_ps_on)then
        ! round 23: boundary data of the new time level of this attempt (no extrapolation outside the table)
        call set_table_bc((tcur+dt)*this%cfg%omega_t,tab_code)
        if(tab_code/=0)then
          finstatus=9700+tab_code;termination_reason='BC_TABLE_RANGE';exit
        endif
      endif
      if(sep_dyn_on.or.feed_dyn_on)call equipment_begin_step(gam_h)
      do it=1,this%cfg%newton_max
        newton_iterations=newton_iterations+1
        ! A frozen |A| is an inexact Newton matrix. Upgrade to the complete
        ! flux derivative when its convergence slows; the residual never changes.
        if(it>=7.and.trim(this%cfg%newton_jacobian)=='UPGRADE_FD')this%cfg%jac_dissipation_fd=.true.
        linearized_fd=this%cfg%jac_dissipation_fd
        jacobian_evaluations=jacobian_evaluations+1;residual_evaluations=residual_evaluations+1
        call this%assemble(trial,old,dte,r,a,b,c,norm,fin,fout,code,.true.,base_mass_flux,u1_lo=ulo_trial,u1_lo_old=ulo_old,bdf_hist=hist, &
          A2=a2,C2=c2)
        if(code/=0)then
          lastcode=code;termination_reason='ASSEMBLY';exit
        endif
        if(.not.jac_audit_done.and.it==1)then
          if(jac_audit_ntimes==0)then
            call jac_audit();jac_audit_done=.true.
          else if((tcur+dt)*this%cfg%omega_t>=jac_audit_times(jac_audit_next))then
            write(jac_audit_path,'(a,"_t",i0,".csv")')trim(jac_audit_base),jac_audit_next
            call jac_audit()
            jac_audit_next=jac_audit_next+1;jac_audit_done=jac_audit_next>jac_audit_ntimes
          endif
        endif
        if(norm<=this%cfg%tol_res.and.trim(this%cfg%dissipation_mode)=='PICARD')then
          ! Round 12 (opt-in dissipation_mode='PICARD'): fixed point on the frozen dissipation.
          ! The Newton solve above converged R(U; D_k) with D_k frozen; D is now recomputed AT
          ! the converged iterate and the residual is re-assembled. The step is accepted only
          ! when R(U; D(U)) <= tol_res, i.e. on the FULLY implicit residual, without any
          ! difference Jacobian. Otherwise the iteration continues with the new D.
          if(picard_trace_on.and.allocated(this%lagged_dissipation))then
            dprev=this%lagged_dissipation;norm_before_update=norm
          endif
          call this%prepare_dissipation(trial,code)
          if(code/=0)then
            lastcode=8000+code;termination_reason='PREPARE_DISSIPATION';exit
          endif
          picard_updates=picard_updates+1;it_picard=it
          call this%assemble(trial,old,dte,r,a,b,c,norm,fin,fout,code,.true.,base_mass_flux,u1_lo=ulo_trial,u1_lo_old=ulo_old,bdf_hist=hist)
          if(code/=0)then
            lastcode=code;termination_reason='ASSEMBLY';exit
          endif
          if(picard_trace_on.and.allocated(dprev).and.allocated(this%lagged_dissipation))call write_picard_trace()
        endif
        if(norm<=this%cfg%tol_res)then
          call capture_mass_residual(r)
          accepted=.true.;converged=.true.;exit
        endif
        linear_solves=linear_solves+1
        if(trim(this%cfg%newton_linear_scaling)=='EQUILIBRATED')then
          call equilibrated_solve(info)
        else if(muscl_on)then
          call this%ti%solve_block_pentadiagonal_3x3(a2,a,b,c,c2,-r,dx,info)
        else
        call this%ti%solve_block_tridiagonal_3x3(a,b,c,-r,dx,info)
        endif
        if(info/=0)then
          lastcode=5000+info;termination_reason='LINEAR_SOLVE'
          dx=0.0_wp;call write_newton_failure();exit
        endif
        if(ntrace_on)call write_newton_trace()
        lambda=1
        do i=lo,hi
          do k=1,2
            ! round 17: the gas mass of the front cell may pass through zero within a step (the
            ! front leaves the cell); liquid cells have U2 = 0 and a zero gas increment
            if(k==2.and.front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1)cycle
            if(k==2.and.i==head_cell)cycle
            if(k==2.and.gas_exp)cycle
            if(k==1.and.liq_exp)cycle
            if(dx(k,i-lo+1)<0)lambda=min(lambda,-0.90_wp*trial(i,k)/dx(k,i-lo+1))
          enddo
        enddo
        accepted=.false.
        do ls=1,this%max_backtrack
          work=trial
          do i=lo,hi
            work(i,:)=trial(i,:)+lambda*dx(:,i-lo+1)
            if(gas_exp)then
              ! round 18: a decreasing gas mass is updated multiplicatively (positive for any step;
              ! same first-order change). The reduction per iteration is at most exp(-30). The cell
              ! that holds the tracked front keeps the linear update (its gas mass may cross zero).
              ! round 27.4: the quotient may overflow for an evanescent gas mass (1e-145 observed); the release result
              ! was already exp(-30) (IEEE -inf -> max), but the overflow flag stops a trapping build. Same value.
              if(dx(2,i-lo+1)<0.0_wp.and.trial(i,2)>0.0_wp.and.i/=head_cell.and. &
                 .not.(front_cell>0.and.i>=front_cell.and.i<=lo+this%cfg%N_pipe-1))then
                if(abs(lambda*dx(2,i-lo+1))>=1e30_wp*trial(i,2))then
                  work(i,2)=trial(i,2)*exp(-30.0_wp)
                else
                  work(i,2)=trial(i,2)*exp(max(lambda*dx(2,i-lo+1)/trial(i,2),-30.0_wp))
                endif
              endif
              if(dx(2,i-lo+1)<0.0_wp.and.trial(i,2)>0.0_wp)diag_exp_updates=diag_exp_updates+1
            endif
          enddo
          if(allocated(ulo))call delta_update(lambda)
          if(liq_exp)call liquid_exp_update(lambda)
          residual_evaluations=residual_evaluations+1;backtrack_trials=backtrack_trials+1
          call this%assemble(work,old,dte,rt,az,bz,cz,nt,fi2,fo2,code,.false.,trial_base_mass_flux, &
            last_trial_index,last_trial_stage,u1_lo=ulo_work,u1_lo_old=ulo_old,bdf_hist=hist)
          last_trial_status=code;last_backtrack=ls;last_lambda=lambda
          proposal_norm=ieee_value(0.0_wp,ieee_quiet_nan)
          if(code==0)proposal_norm=nt
          if(code==0)then
            if(merge(norm_frz_last,nt,gscale_frz_on)<norm*(1-1e-4_wp*lambda).or.nt<=this%cfg%tol_res)then
              accepted=.true.;exit
            endif
          else
            lastcode=code
          endif
          write(unittrials,'(2(es25.16e3,","),2(i0,","),3(es25.16e3,","),2(i0,","),a,",",l1)') &
            tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,ls,lambda,norm,proposal_norm,code, &
            last_trial_index,trim(last_trial_stage),linearized_fd
          if(ls==1.and.trim(this%cfg%newton_globalization)=='ACTIVE_SET'.and. &
            (code==3012.or.code==1017))then
            ! A known physical-domain refusal of the first Newton proposal
            ! activates a feasible-direction attempt. Keep the original ray
            ! available if this alternative gives no admissible descent.
            original_direction=dx
            original_lambda=lambda
            do active_objective=1,2
              ! The minimax direction is attempted only after a valid L2
              ! direction exhausted its nonlinear admissibility/descent search.
              dx=original_direction
              active_candidate_margin=ieee_value(0.0_wp,ieee_quiet_nan)
              call this%constrained_direction(trial,old,a,b,c,dx,active_direction,active_status, &
                active_kind,active_index,active_margin,active_predicted, &
                minimax=active_objective==2,solve_count=active_solves)
              linear_solves=linear_solves+active_solves
              if(active_direction.and.active_status==0)then
                lambda=1.0_wp
                do i=lo,hi
                  do k=1,2
                    if(dx(k,i-lo+1)<0.0_wp)lambda=min(lambda,-0.90_wp*trial(i,k)/dx(k,i-lo+1))
                  enddo
                enddo
                do active_ls=1,this%max_backtrack
                  work=trial
                  do i=lo,hi
                    work(i,:)=trial(i,:)+lambda*dx(:,i-lo+1)
                  enddo
                  residual_evaluations=residual_evaluations+1
                  backtrack_trials=backtrack_trials+1
                  call this%assemble(work,old,dte,rt,az,bz,cz,nt,fi2,fo2,code,.false.,trial_base_mass_flux, &
                    last_trial_index,last_trial_stage,bdf_hist=hist)
                  last_trial_status=code
                  last_backtrack=active_ls
                  last_lambda=lambda
                  proposal_norm=ieee_value(0.0_wp,ieee_quiet_nan)
                  if(code==0)then
                    proposal_norm=nt
                    call this%admissibility_margin(work,active_kind,active_index, &
                      active_candidate_margin,active_candidate_status)
                    if(active_candidate_status==0)then
                      if(active_candidate_margin>=0.0_wp)then
                        if(merge(norm_frz_last,nt,gscale_frz_on)<norm*(1-1e-4_wp*lambda).or.nt<=this%cfg%tol_res)then
                          accepted=.true.
                          exit
                        endif
                      endif
                    endif
                  else
                    lastcode=code
                  endif
                  write(unittrials,'(2(es25.16e3,","),2(i0,","),3(es25.16e3,","),2(i0,","),a,",",l1)') &
                    tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,active_ls,lambda,norm,proposal_norm,code, &
                    last_trial_index,trim(last_trial_stage),linearized_fd
                  lambda=lambda*0.5_wp
                enddo
              endif
              write(unitactive,'(2(es25.16e3,","),4(i0,","),2(es25.16e3,","),2(l1,","),2(es25.16e3,","),es25.16e3,",",a)') &
                tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,active_kind,active_index,active_status, &
                active_margin,active_predicted,active_direction,accepted,last_lambda,proposal_norm,active_candidate_margin, &
                trim(merge('LINF','L2  ',active_objective==2))
              flush(unitactive)
              if(accepted)exit
              if(.not.active_direction.or.active_status/=0)exit
            enddo
            if(.not.accepted)then
              dx=original_direction
              lambda=original_lambda
            endif
          endif
          if(accepted)exit
          lambda=lambda*0.5_wp
        enddo
        if(.not.accepted)then
          if(.not.this%cfg%jac_dissipation_fd.and.trim(this%cfg%newton_jacobian)=='UPGRADE_FD')then
            this%cfg%jac_dissipation_fd=.true.
            cycle
          endif
          lastcode=NEWTON_GLOBALIZATION_FAILURE
          termination_reason='NEWTON_GLOBALIZATION_FAILURE'
          call write_newton_failure()
          exit
        endif
        ! For an exhausted Newton budget, keep the point that generated
        ! the saved residual and Jacobian for offline reconstruction.
        if(it==this%cfg%newton_max.and.nt>this%cfg%tol_res)exit
        trial=work
        if(allocated(ulo))ulo_trial=ulo_work
        if(nt<=this%cfg%tol_res.and.trim(this%cfg%dissipation_mode)/='PICARD')then
          norm=nt;fin=fi2;fout=fo2;base_mass_flux=trial_base_mass_flux
          call capture_mass_residual(rt)
          converged=.true.;exit
        endif
      enddo
      if(converged.and.front_cell>0)then
        ! the front may cross at most one cell face per step
        call front_split(this,trial(front_cell,:),thetav(front_cell),front_alpha_s,frus,frul,frphi,frsf,code, &
          cid=front_two_phase_closure())
        if(code/=0.or..not.(frphi>-1.0_wp.and.frphi<2.0_wp))then
          converged=.false.;accepted=.false.;lastcode=6200;termination_reason='FRONT_RANGE'
        endif
      endif
      if(converged.and.head_cell>0)then
        call tracked_split(this,trial,head_cell,3,frus,frul,frphi,frsf,code)
        head_dissolve_pending=.false.
        if(code/=0.or..not.(frphi>-1.0_wp.and.frphi<2.0_wp))then
          if(head_nojump.and.code==0.and.frphi<=-1.0_wp.and.abs(frsf)*dt<this%cfg%cell_width(head_cell))then
            ! round 22: not a crossing (the head moved less than one cell); the jump does not exist
            head_dissolve_pending=.true.
          else
            converged=.false.;accepted=.false.;lastcode=6200;termination_reason='FRONT_RANGE'
          endif
        endif
      endif
      if(.not.converged)then
        if(termination_reason=='COMPLETED')then
          lastcode=6100
          termination_reason='MAX_NEWTON'
        endif
        call write_rejected_state()
        if(bdf2_on.and.use_hist)then
          ! a rejected BDF2 attempt is retried with backward Euler (order reduction on failure)
          retry_be=.true.;bdf2_failure_restarts=bdf2_failure_restarts+1;bdf_reason='REJECTION'
        endif
        rej=rej+1
        if(jtr_on.and..not.jt_retry_done)then
          ! Round 27.7: the same step once more with the other closure of the pipe-side junction trace. It is kept
          ! only if its converged trace confirms that closure (check below); nothing of the rejected attempt is used.
          jt_retry_done=.true.;jt_retries=jt_retries+1
          jt_cid=merge(this%cfg%closure_pipe_drift,0,jt_cid==0)
          regime_hold=.true.;cycle
        endif
        ! Round 27.7: a failed retry returns to the trace closure of the accepted state
        if(jtr_on)jt_cid=jt_cid0
        dt=dt*this%dt_shrink
        if(dt<this%min_dt)then
          write(*,'(a,es14.6,a,i0)') 'Time step exhausted at t(s)=',tcur*this%cfg%omega_t,' status=',lastcode
          finstatus=max(1,lastcode);exit
        endif
        cycle
      endif
      if(dynamic_on)then
        call dynamic_regime_probe(this,trial,regime_new,regime_margin,nchg,ulo_trial)
        if(nchg>0.and.regime_updates_step<this%cfg%regime_max_updates)then
          ! The converged state asks for other regimes than the ones used. The SAME step is solved
          ! again from the accepted state with the regimes of the converged state; the residual
          ! that accepts a step is always the complete one for the regimes in use.
          dyn_closure=regime_new;regime_changes_total=regime_changes_total+nchg
          regime_updates_step=regime_updates_step+1;regime_updates_total=regime_updates_total+1
          regime_hold=.true.
          cycle
        endif
        if(nchg>0)regime_inconsistent_steps=regime_inconsistent_steps+1
        if(jtr_on)then
          call jt_probe(trial,jt_want)
          if(jt_want/=jt_cid.and.regime_updates_step<this%cfg%regime_max_updates)then
            jt_cid=jt_want;jt_switches=jt_switches+1
            regime_updates_step=regime_updates_step+1;regime_updates_total=regime_updates_total+1
            regime_hold=.true.;cycle
          endif
          if(jt_want/=jt_cid)jt_inconsistent=jt_inconsistent+1
        endif
      endif
      if(this%cfg%global_balance)call gb_pre()
      U=trial;call apply_ghost_cells(U,this%cfg%num_dummy_cells)
      if(allocated(ulo))ulo=ulo_trial
      if(gaspos_mode>0)then
        ! limiter of the residual that accepted the step
        if(gaspos_count>0)then
          gaspos_steps=gaspos_steps+1;gaspos_run_min=min(gaspos_run_min,gaspos_min_psi)
          diag_gaspos_faces=diag_gaspos_faces+gaspos_count
          ! gas mass whose transport the limiter changed in this step (kg)
          diag_gaspos_mass=diag_gaspos_mass+dte*this%cfg%omega_t*massflow_scale*gaspos_dflux
        endif
        write(unitgaspos,'(i0,",",es24.16,",",i0,",",es24.16,",",i0,6(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t, &
          gaspos_count,gaspos_min_psi,gaspos_face,gaspos_info(1:2)*this%cfg%omega_rho, &
          gaspos_info(3:5)*this%cfg%omega_rho*this%cfg%omega_u,gaspos_info(6)*this%cfg%omega_u
      endif
      rmp=0.0_wp;rmp_lo=0.0_wp;rmp_event=.false.
      if(front_subcell_on)call front_update()
      if(this%cfg%global_balance)call gb_post()
      if(bdf2_on)then
        cfg_now=junction_config_last
        if(use_hist)then
          bdf2_steps=bdf2_steps+1
        else
          bdf2_be_steps=bdf2_be_steps+1
        endif
        old2=old;dt_prev=dt;have_hist=.true.;retry_be=.false.
        if(allocated(ulo))ulo_old2=ulo_old
        if(rmp_event.and.rmp_shift)then
          ! round 23: the remap of this step is a relabelling, not a rate: it enters U^{n-1} as well
          old2=old2+rmp
          if(allocated(ulo))ulo_old2=ulo_old2+rmp_lo
          diag_rmp_shifts=diag_rmp_shifts+1
        endif
        if(rmp_event.and.rmp_restart.and.have_hist)then
          have_hist=.false.;bdf2_event_restarts=bdf2_event_restarts+1;diag_rmp_restarts=diag_rmp_restarts+1
        endif
        ! A change of junction configuration (H4 <-> H7) is a non-smooth event: the next step
        ! restarts the history with backward Euler.
        if(have_cfg.and.ieee_is_finite(cfg_now).and.ieee_is_finite(cfg_prev))then
          if(nint(cfg_now)/=nint(cfg_prev))then
            have_hist=.false.;bdf2_event_restarts=bdf2_event_restarts+1
          endif
        endif
        if(exit_remap_event.and.have_hist)then
          have_hist=.false.;bdf2_event_restarts=bdf2_event_restarts+1
        endif
        cfg_prev=cfg_now;have_cfg=.true.
        write(unitbdf,'(i0,2(",",es24.16),",",a,",",a,",",f4.1,",",i0,2(",",es16.8))')step+1,(tcur+dt)*this%cfg%omega_t, &
          dt*this%cfg%omega_t,trim(merge('BDF2','BE  ',use_hist)),trim(merge('-           ',bdf_reason,use_hist)),cfg_now,rej, &
          junction_seal_lax_last(1:2)
        if(have_hist)then
          bdf_reason='-'
        else
          bdf_reason='EVENT'
        endif
      endif
      this%cfg%jac_dissipation_fd=requested_full_jac
      tcur=tcur+dt;step=step+1
      ! R27.8 REFINE: the curve multiplier holds for one time step (all its attempts), then returns to 1
      if(curve_m_mult>1)curve_refine_steps=curve_refine_steps+1
      curve_m_mult=1
      piecewise_log_tag=step
      if(seal_lax_log_on)write(seal_lax_log_unit,'(i0,6(",",es24.16))')step,tcur*this%cfg%omega_t,junction_config_last, &
        junction_seal_front(1)*this%cfg%omega_u,junction_seal_lax_last(1)*this%cfg%omega_u,junction_seal_lax_last(2), &
        junction_seal_lax_last(3)*this%cfg%omega_u
      if(full_residual_log_on.and.allocated(this%lagged_dissipation))then
        ! same state, same old state, dissipation recomputed at the accepted state
        call move_alloc(this%lagged_dissipation,lag_keep)
        call this%assemble(U,old,dte,rt,az,bz,cz,nt_full,fi_f,fo_f,code_full,.false.,u1_lo=ulo,u1_lo_old=ulo_old,bdf_hist=hist)
        call move_alloc(lag_keep,this%lagged_dissipation)
        write(full_residual_log_unit,'(i0,4(",",es24.16),",",i0)')step,tcur*this%cfg%omega_t,dt*this%cfg%omega_t, &
          norm,nt_full,code_full
      endif
      accepted_in=fin(:2);accepted_out=fout(:2);accepted_base=base_mass_flux
      call mass_inventory(U,mass_current)
      if(equip_on)then
        ! round 24: accept the equipment state of the residual that accepted the step (+ exit-remap transfer)
        call equipment_commit(exit_out_corr)
        ! rates of the step (kg/s): liquid supply, gas supply, liquid discharge, gas discharge
        eqb_x(1)=accepted_in(1)*massflow_scale
        eqb_x(2)=accepted_in(2)*massflow_scale
        if(feed_kind==2)eqb_x(2)=eq_mg_ref
        if(sep_dyn_on)then
          eqb_x(3:4)=[acc_sep(8),acc_sep(7)]
        else
          eqb_x(3:4)=accepted_out*massflow_scale
        endif
        eqb_inc=dte*this%cfg%omega_t*eqb_x+gam_h*eqb_inc
        ! impulses of the exit remap that leave the system: everything without a dynamic separator; the liquid
        ! with ideal level control (drained at once); otherwise they stay in the separator inventory
        if(.not.sep_dyn_on)then
          eqb_inc(3:4)=eqb_inc(3:4)+exit_out_corr
        else if(.not.(this%cfg%separator_level_tau_s>0.0_wp.or.cran_on))then
          eqb_inc(3)=eqb_inc(3)+exit_out_corr(1)
        endif
        eqb_cum=eqb_cum+eqb_inc
        eqb_S=mass_current(:,1)+[sep_Ml,sep_Mg+feed_M]
        eqb_bal=eqb_S-eqb_S0-(eqb_cum(1:2)-eqb_cum(3:4))
        eqb_max=max(eqb_max,abs(eqb_bal))
        write(uniteq,'(i0,15(",",es24.16),8(",",es24.16),",",i0,2(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t, &
          dt*this%cfg%omega_t,sep_p,sep_Mg,sep_Ml,acc_sep(4),acc_sep(5),acc_sep(6),acc_sep(7),acc_sep(8), &
          feed_p,feed_M,acc_feed(3),eqb_x(2),acc_feed(5),eqb_S,eqb_cum,eqb_bal,sep_last_iters,exit_out_corr
        if(cran_on)write(unitcr,'(i0,25(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,cran_acc(1:23),cran_acc(24)
      endif
      ! Mass increment of the step implied by the scheme: BE  dM = dt Phi;
      ! BDF2  dM^{n+1} = dt_eff Phi^{n+1} + gamma dM^n  (same recursion for every flux).
      inc_in=dte*this%cfg%omega_t*massflow_scale*accepted_in+gam_h*inc_in
      inc_out=dte*this%cfg%omega_t*massflow_scale*accepted_out+gam_h*inc_out+exit_out_corr
      inc_base=dte*this%cfg%omega_t*massflow_scale*accepted_base+gam_h*inc_base
      if(use_hist)then
        step_balance(:,1)=mass_current(:,1)-mass_previous(:,1)-(inc_in-inc_out)
        step_balance(:,2)=mass_current(:,2)-mass_previous(:,2)-(inc_in-inc_base(:,1))
        step_balance(:,3)=mass_current(:,3)-mass_previous(:,3)-(inc_base(:,2)-inc_out)
      else
      step_balance(:,1)=mass_current(:,1)-mass_previous(:,1)- &
        dt*this%cfg%omega_t*massflow_scale*(accepted_in-accepted_out)+exit_out_corr
      step_balance(:,2)=mass_current(:,2)-mass_previous(:,2)- &
        dt*this%cfg%omega_t*massflow_scale*(accepted_in-accepted_base(:,1))
      step_balance(:,3)=mass_current(:,3)-mass_previous(:,3)- &
        dt*this%cfg%omega_t*massflow_scale*(accepted_base(:,2)-accepted_out)+exit_out_corr
      endif
      mass_previous=mass_current
      mass_residual_sum=mass_residual_sum+mass_residual
      if(use_hist)then
        base_sum=base_sum+inc_base
      else
      base_sum=base_sum+dt*this%cfg%omega_t*massflow_scale*accepted_base
      endif
      base_abs=base_abs+dt*this%cfg%omega_t*massflow_scale*abs(accepted_base)
      in_abs=in_abs+dt*this%cfg%omega_t*massflow_scale*abs(accepted_in)
      out_abs=out_abs+dt*this%cfg%omega_t*massflow_scale*abs(accepted_out)
      if(use_hist)then
        in_sum=in_sum+inc_in;out_sum=out_sum+inc_out
      else
      in_sum=in_sum+dt*fin(:2)*this%cfg%omega_t*this%cfg%omega_rho*this%cfg%omega_u*this%cfg%AREA
      out_sum=out_sum+dt*fout(:2)*this%cfg%omega_t*this%cfg%omega_rho*this%cfg%omega_u*this%cfg%AREA+exit_out_corr
      endif
      exit_out_corr=0.0_wp;exit_remap_event=.false.
      if(tcur*this%cfg%omega_t>=next_output.or.tcur>=T)call write_monitor(dt*this%cfg%omega_t,it)
      if(tcur*this%cfg%omega_t>=next_field.or.tcur>=T)call write_field()
      call write_mass_record(dt*this%cfg%omega_t,norm,0)
      call write_boundary_record(dt*this%cfg%omega_t)
      if(this%cfg%momentum_ledger)call write_momentum_ledger(dt)
      call cpu_time(cpu_now);call system_clock(clock_now)
      elapsed_wall=ieee_value(0.0_wp,ieee_quiet_nan)
      if(clock_rate>0)elapsed_wall=real(clock_now-clock_start,wp)/real(clock_rate,wp)
      if(front_subcell_on)then
        frpos=0.0_wp
        if(front_cell>0)frpos=(real(lo+this%cfg%N_pipe-1-front_cell,wp)+front_last(1))*this%cfg%cell_width(front_cell)*this%cfg%Lr
        if(front_cell>0)then
          front_steps=front_steps+1;front_xmax=max(front_xmax,frpos)
          if(.not.(front_lax>0.0_wp))front_lax_bad=front_lax_bad+1
          diag_rh_max=max(diag_rh_max,abs(front_rh))
        endif
        if(front_event==2.or.front_event==3)then
          diag_remaps=diag_remaps+1;diag_remap_max=max(diag_remap_max,abs(front_remap));diag_remap_sum=diag_remap_sum+front_remap
        endif
        if(front_event==1)then
          if(diag_last_seal>=0.0_wp)diag_last_period=tcur*this%cfg%omega_t-diag_last_seal
          diag_last_seal=tcur*this%cfg%omega_t
        endif
        write(unitfront,'(i0,",",es24.16,",",f4.1,2(",",i0),13(",",es24.16))')step,tcur*this%cfg%omega_t, &
          junction_config_last,front_event,merge(lo+this%cfg%N_pipe-front_cell,0,front_cell>0),front_last(1),frpos, &
          front_last(2)*this%cfg%omega_u,front_alpha_s,front_offset,front_last(4),front_lax*this%cfg%omega_u,front_remap, &
          front_rh(1:2)*this%cfg%omega_rho*this%cfg%omega_u,front_rh(3)*this%cfg%omega_rho*this%cfg%omega_u**2
      endif
      if(riser_on)write(unitriser,'(i0,",",es24.16,2(",",i0),4(",",es24.16))')step,tcur*this%cfg%omega_t, &
        head_event,merge(head_cell-(lo+this%cfg%N_pipe-1),0,head_cell>0),riser_diag
      if(dynamic_on)then
        first_drift=0;regime_maxm=-huge(1.0_wp)
        do i=lo,lo+this%cfg%N_pipe-1
          if(dyn_closure(i)/=this%cfg%closure_pipe)then
            if(first_drift==0)first_drift=i-lo+1
          else if(ieee_is_finite(regime_margin(i)))then
            regime_maxm=max(regime_maxm,regime_margin(i))
          endif
        enddo
        write(unitregime,'(i0,",",es24.16,3(",",i0),",",l1,",",es24.16,",",*(i1))')step,tcur*this%cfg%omega_t, &
          count(dyn_closure(lo:lo+this%cfg%N_pipe-1)/=this%cfg%closure_pipe),first_drift,regime_updates_step,nchg==0, &
          regime_maxm,dyn_closure(lo:lo+this%cfg%N_pipe-1)
        if(jtr_on)then
          if(jt_cid>0)jt_drift_steps=jt_drift_steps+1
          write(unitjtr,'(i0,",",es24.16,4(",",i0))')step,tcur*this%cfg%omega_t,jt_cid,jt_switches,jt_retries, &
            jt_inconsistent
        endif
      endif
      write(unitsteps,'(i0,2(",",es24.16),2(",",i0),",",es24.16,6(",",i0),3(",",es24.16))') &
        step,tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,rej,norm,newton_iterations,jacobian_evaluations, &
        residual_evaluations,linear_solves,backtrack_trials,prepare_calls,cpu_now-wall0,cpu_now-cpu_previous,elapsed_wall
      cpu_previous=cpu_now
      call cpu_time(wall1)
      if(wall1-last_print>10.0_wp.or.tcur>=T)then
        write(output_unit,'(a,f12.4,a,i0,a,es11.3,a,i0,a,i0)') 't(s)=',tcur*this%cfg%omega_t, &
           ' step=',step,' dt(s)=',dt*this%cfg%omega_t,' Newton=',it,' rejects=',rej
        flush(output_unit);flush(unitmon);flush(unitsteps);flush(unitmass);last_print=wall1
        if(trim(this%cfg%junction_transmission)=='T1')flush(unitt1)
      endif
      dt_next=dt
      if(trim(this%cfg%dissipation_mode)=='PICARD')then
        ! the step controller counts the Newton iterations of the LAST frozen-dissipation solve,
        ! otherwise the outer fixed-point iterations alone would keep dt from ever growing
        if(it-it_picard<=5)dt_next=dt*this%dt_growth
      else
        if(it<=5)dt_next=dt*this%dt_growth
      endif
      if(it>=max(8,this%cfg%newton_max-4))dt_next=dt*0.8_wp
      dt=min(dt_next,this%max_dt)
      if(this%cfg%checkpoint_interval_s>0.and.tcur*this%cfg%omega_t>=next_checkpoint_s)then
        call write_checkpoint()
        next_checkpoint_s=tcur*this%cfg%omega_t+this%cfg%checkpoint_interval_s
      endif
      if(dommon_on.and.finstatus==0)then
        call domain_monitor_step()
        if(dommon_stop_code>0)then
          finstatus=9950+dommon_stop_code;termination_reason='OUTSIDE_QUALIFIED_DOMAIN'
        endif
      endif
    enddo
    if(tcur<T.and.finstatus==0)then
      finstatus=7000
      termination_reason='MAX_TIME_STEPS'
    endif
    ! Round 21: failures of the bookkeeping of the tracked fronts after an accepted step
    if(trim(termination_reason)=='COMPLETED')then
      if(finstatus==6201.or.finstatus==6202)termination_reason='FRONT_BOOKKEEPING'
      if(finstatus==6204)termination_reason='RISER_HEAD'
    endif
    call write_field()
    if(finstatus/=0)call write_monitor(0.0_wp,0)
    call write_checkpoint()
    close(unitbc)
    close(unitmon);close(unitfield);close(unittrials);close(unitsteps);close(unitmass)
    if(this%cfg%momentum_ledger)close(unitmom)
    if(this%cfg%global_balance)close(unitgb)
    if(equip_on)close(uniteq)
    if(equip_on.and.cran_on)close(unitcr)
    if(trim(this%cfg%riser_head_start)=='FIXED_POINT')close(unithr)
    if(head_exit_on)close(unithx)
    if(bdf2_on)close(unitbdf)
    if(trim(this%cfg%junction_transmission)=='T1')close(unitt1)
    if(dommon_on)close(unitdom)
    if(trim(this%cfg%newton_globalization)=='ACTIVE_SET')close(unitactive)
    if(diagnose_burr15)close(unitburr15)
    if(dynamic_on)close(unitregime)
    if(dynamic_on.and.this%cfg%burr_probe_diagnostics)close(unitrfr)
    if(jtr_on)close(unitjtr)
    if(front_subcell_on)close(unitfront)
    if(gaspos_mode>0)close(unitgaspos)
    if(riser_on)close(unitriser)
    if(riser_on)close(unithg)
    open(newunit=unitstat,file=trim(this%cfg%out_dir)//'/run_status.txt',status='replace')
    write(unitstat,'(a,i0)') 'status=',finstatus
    write(unitstat,'(a,es24.16)') 'reached_time_s=',tcur*this%cfg%omega_t
    write(unitstat,'(a,es24.16)') 'requested_time_s=',T*this%cfg%omega_t
    write(unitstat,'(a,i0)') 'accepted_steps=',step
    if(dynamic_on)then
      write(unitstat,'(a,i0)') 'regime_updates_total=',regime_updates_total
      write(unitstat,'(a,i0)') 'regime_inconsistent_steps=',regime_inconsistent_steps
      write(unitstat,'(a,i0)') 'regime_cell_changes_total=',regime_changes_total
      if(jtr_on)then
        write(unitstat,'(a,i0)') 'junction_trace_regime_switches=',jt_switches
        write(unitstat,'(a,i0)') 'junction_trace_regime_retries=',jt_retries
        write(unitstat,'(a,i0)') 'junction_trace_regime_inconsistent_steps=',jt_inconsistent
        write(unitstat,'(a,i0)') 'junction_trace_regime_drift_steps=',jt_drift_steps
        write(unitstat,'(a,i0)') 'junction_trace_regime_dissipation_fallbacks=',jt_pd_fallbacks
      endif
    endif
    write(unitstat,'(a,i0)') 'rejected_steps=',rej
    write(unitstat,'(a,i0)') 'last_rejection_status=',lastcode
    write(unitstat,'(a,a)') 'termination_reason=',trim(termination_reason)
    if(dommon_on)then
      write(unitstat,'(a,a)') 'domain_monitor=',trim(this%cfg%domain_monitor)
      write(unitstat,'(a,5(1x,i0))') 'domain_event_active_steps=',dom_steps
      write(unitstat,'(a,5(1x,i0))') 'domain_event_starts=',dom_starts
    endif
    call cpu_time(wall1)
    write(unitstat,'(a,es24.16)') 'cpu_seconds=',wall1-wall0
    call system_clock(clock_now)
    if(clock_rate>0)write(unitstat,'(a,es24.16)') 'wall_seconds=',real(clock_now-clock_start,wp)/real(clock_rate,wp)
    write(unitstat,'(a,i0)') 'newton_iterations_total=',newton_iterations
    write(unitstat,'(a,i0)') 'jacobian_evaluations_total=',jacobian_evaluations
    write(unitstat,'(a,i0)') 'residual_evaluations_total=',residual_evaluations
    write(unitstat,'(a,i0)') 'linear_solves_total=',linear_solves
    write(unitstat,'(a,i0)') 'backtrack_trials_total=',backtrack_trials
    if(trim(this%cfg%junction_transmission)=='T1')then
      ! profiling of the T1 junction (includes the face solves of FD Jacobians)
      write(unitstat,'(a,i0)') 'junction_face_solves_total=',junction_face_solves
      write(unitstat,'(a,es14.6)') 'junction_face_cpu_s=',junction_face_cpu
      write(unitstat,'(a,i0)') 'junction_face_implicit_jacobians_total=',junction_face_ijac
      write(unitstat,'(a,i0)') 'junction_seal_map_evaluations_total=',junction_seal_res_calls
    endif
    write(unitstat,'(a,i0)') 'prepare_calls_total=',prepare_calls
    if(bdf2_on)then
      write(unitstat,'(a,i0)') 'bdf2_steps=',bdf2_steps
      write(unitstat,'(a,i0)') 'bdf2_backward_euler_steps=',bdf2_be_steps
      write(unitstat,'(a,i0)') 'bdf2_event_restarts=',bdf2_event_restarts
      write(unitstat,'(a,i0)') 'bdf2_dissipation_fallbacks=',bdf2_dissipation_fallbacks
      write(unitstat,'(a,i0)') 'bdf2_positivity_restarts=',bdf2_positivity_restarts
      write(unitstat,'(a,i0)') 'bdf2_failure_restarts=',bdf2_failure_restarts
    endif
    if(equip_on)then
      ! round 24: lumped equipment
      write(unitstat,'(a,a,1x,a)') 'equipment=',trim(this%cfg%separator_model),trim(this%cfg%gas_feed_model)
      write(unitstat,'(a,2(es24.16,1x))') 'equipment_valve_CdA_sep_feed_m2=',eq_Cs,eq_Cf
      write(unitstat,'(a,es24.16)') 'equipment_balance_max_abs_liquid_kg=',eqb_max(1)
      write(unitstat,'(a,es24.16)') 'equipment_balance_max_abs_gas_kg=',eqb_max(2)
      write(unitstat,'(a,2(es24.16,1x))') 'equipment_balance_final_kg=',eqb_bal
      write(unitstat,'(a,2(i0,1x))') 'separator_solves_iterations=',sep_solve_total,sep_iter_total
      write(unitstat,'(a,2(i0,1x))') 'feed_solves_iterations=',feed_solve_total,feed_iter_total
      write(unitstat,'(a,4(es24.16,1x))') 'separator_final_p_Mg_Ml=',sep_p,sep_Mg,sep_Ml
      if(cran_on)write(unitstat,'(a,9(es24.16,1x))') 'cranfield_final_Mg4_Ml4_Mg1_xI_ef_yL_xP_yP_p1=',cran_x
      write(unitstat,'(a,2(es24.16,1x))') 'feed_final_p_M=',feed_p,feed_M
    endif
    ! Round 19: diagnostics of the experimental options, written for every time integrator (they
    ! were inside the BDF2 block in rounds 17/18). Only lines of options that are switched on.
    if(front_subcell_on.or.gaspos_mode>0.or.gas_exp.or.riser_on.or.trim(this%cfg%boundary_jacobian_u2)/='CENTERED'.or. &
       trim(this%cfg%junction_h4_start)/='CELL')then
      write(unitstat,'(a,a)') 'time_scheme=',trim(this%cfg%time_scheme)
      if(.not.bdf2_on)write(unitstat,'(a,i0)') 'backward_euler_steps=',step
      write(unitstat,'(a,es24.16)') 'mass_balance_max_abs_liquid_kg=',diag_mass_max(1)
      write(unitstat,'(a,es24.16)') 'mass_balance_max_abs_gas_kg=',diag_mass_max(2)
      if(this%cfg%momentum_ledger)write(unitstat,'(a,es24.16)') 'momentum_residual_max_abs_Pa=',diag_mom_max
      write(unitstat,'(a,es24.16)') 'gas_mass_min_cell_kg_m3=',diag_gas_min*this%cfg%omega_rho
      write(unitstat,'(a,es24.16)') 'evanescent_gas_residual_max_relative=',diag_gas_relres
      write(unitstat,'(a,es24.16)') 'evanescent_gas_residual_max_abs_step_kg=',diag_gas_absres_max
      write(unitstat,'(a,es24.16)') 'evanescent_gas_residual_abs_sum_kg=',diag_gas_absres_sum
      write(unitstat,'(a,2(es24.16,1x))') 'momentum_converged_residual_max_abs_pipe_riser_Pa=',diag_mompre_max
      write(unitstat,'(a,es24.16)') 'momentum_converged_residual_max_abs_total_Pa=',diag_mompre_summax
      write(unitstat,'(a)') 'gas_residual_bins=cell_steps,max_relative_residual,max_abs_residual_kg'
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_ge_1e-4_kg_m3=',diag_bin_n(1),diag_bin_rel(1),diag_bin_abs(1)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-7_1e-4=',diag_bin_n(2),diag_bin_rel(2),diag_bin_abs(2)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-10_1e-7=',diag_bin_n(3),diag_bin_rel(3),diag_bin_abs(3)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-13_1e-10=',diag_bin_n(4),diag_bin_rel(4),diag_bin_abs(4)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-16_1e-13=',diag_bin_n(5),diag_bin_rel(5),diag_bin_abs(5)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-20_1e-16=',diag_bin_n(6),diag_bin_rel(6),diag_bin_abs(6)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_1e-30_1e-20=',diag_bin_n(7),diag_bin_rel(7),diag_bin_abs(7)
      write(unitstat,'(a,i0,2(1x,es12.4))') 'gas_residual_U2_lt_1e-30=',diag_bin_n(8),diag_bin_rel(8),diag_bin_abs(8)
    endif
    if(trim(this%cfg%junction_h4_start)/='CELL')write(unitstat,'(a,i0)') 'junction_h4_expanded_solves=',junction_h4_expand_count
    if(gaspos_mode>0)then
      write(unitstat,'(a,a)') 'gas_flux_positivity=',trim(this%cfg%gas_flux_positivity)
      write(unitstat,'(a,i0)') 'gas_flux_limited_steps=',gaspos_steps
      write(unitstat,'(a,i0)') 'gas_flux_limited_face_evaluations=',diag_gaspos_faces
      write(unitstat,'(a,es24.16)') 'gas_flux_min_roe_weight=',gaspos_run_min
      write(unitstat,'(a,es24.16)') 'gas_flux_limited_mass_kg=',diag_gaspos_mass
    endif
    if(gas_exp)write(unitstat,'(a,i0)') 'newton_gas_exponential_updates=',diag_exp_updates
    if(liq_exp)write(unitstat,'(a,i0)') 'newton_liquid_exponential_updates=',diag_liq_exp_updates
    if(liq_zero)write(unitstat,'(a,i0)') 'newton_liquid_zero_bound_holds=',diag_liq_zero_holds
    if(drift_factored_active())write(unitstat,'(a)') 'gas_limit_recovery=FACTORED'
    if(jrev_on)write(unitstat,'(a,i0,1x,i0)') 'junction_reverse_face_solutions_and_gap_seals=',jrev_solves,jrev_gap_seals
    if(h7r_on)write(unitstat,'(a,6(1x,i0))') 'junction_h7r_tries_solutions_fail_solve_eig_wave_lambda2pos=',h7r_tries, &
      h7r_solves,h7r_fail
    if(h7r_on)write(unitstat,'(a,i0,1x,i0)') 'junction_h4_illinois_retries_and_full_solves=',h4_retries,h4_full_solves
    if(trim(this%cfg%junction_t1_acoustic_curve)=='INTEGRAL')write(unitstat,'(a,i0,1x,i0)') &
      'acoustic_integral_curves_and_located_switches=',curve_int_calls,curve_int_events
    if(curve_int_on)write(unitstat,'(a,i0)') 'junction_g0_decisions_after_unsolvable_zc=',curve_int_g0_rescues
    if(trim(this%cfg%junction_t1_curve_events)=='FROZEN')write(unitstat,'(a,3(1x,i0))') &
      'acoustic_curve_filippov_slides_steps_exits=',curve_int_slides,curve_int_slide_steps,curve_int_slide_exits
    if(trim(this%cfg%junction_t1_curve_events)=='FROZEN')write(unitstat,'(a,2(1x,i0))') &
      'acoustic_curve_step_contractions_and_parts=',curve_int_contractions,curve_int_contract_parts
    if(trim(this%cfg%junction_t1_curve_step)=='ADAPTIVE')write(unitstat,'(a,3(1x,i0))') &
      'acoustic_curve_adaptive_steps_rejects_halvings=',curve_int_adapt_steps,curve_int_adapt_rejects,curve_int_adapt_halvings
    if(trim(this%cfg%junction_t1_curve_step)=='REFINE')write(unitstat,'(a,4(1x,i0))') &
      'acoustic_curve_refine_raises_steps_resolves_maxmult=',curve_refine_raises,curve_refine_steps, &
      curve_refine_resolves,curve_m_mult_max
    if(trim(this%cfg%junction_t1_frozen_recovery)=='NATURAL')write(unitstat,'(a,3(1x,i0))') &
      'frozen_recovery_retries_accepts_refusals=',frz_rec_retries,frz_rec_accepts,frz_rec_refusals
    if(trim(this%cfg%junction_t1_event_locate)=='CONTRACT')write(unitstat,'(a,2(1x,i0))') &
      'acoustic_curve_locate_contractions_failures=',curve_loc_contractions,curve_loc_failures
    if(trim(this%cfg%junction_t1_curve_events)=='FROZEN')write(unitstat,'(a,2(1x,i0),3(1x,es12.4))') &
      'acoustic_curve_events_transversal_grazing_and_rates=',curve_int_transversal,curve_int_grazes, &
      curve_int_trans_rmin,curve_int_graze_ramax,curve_int_graze_rmax
    if(skh_on)write(unitstat,'(a,4(1x,i0))') &
      'stratified_complex_spectrum_states_other_outside_band_stable=',skh_cnt(0),skh_cnt(1),skh_cnt(2),skh_cnt(3)
    if(skh_open)then
      close(skh_unit);skh_unit=-1;skh_open=.false.
    endif
    write(unitstat,'(a,6(1x,i0))') 'junction_face_solves_refused_H4_H7_liqleft_H4R_H7R=',jface_cnt(0),jface_cnt(4), &
      jface_cnt(7),jface_cnt(8),jface_cnt(9),jface_cnt(10)
    write(unitstat,'(a,6(1x,es11.4))') 'junction_face_cpu_s_refused_H4_H7_liqleft_H4R_H7R=',jface_cpu(0),jface_cpu(4), &
      jface_cpu(7),jface_cpu(8),jface_cpu(9),jface_cpu(10)
    if(jrev_on)write(unitstat,'(a,i0)') 'reverse_face_jacobian_onesided_columns=',face_fd_onesided
    if(liqpos_on)write(unitstat,'(a,i0)') 'liquid_flux_limited_face_evaluations=',liqpos_faces
    if(trim(this%cfg%boundary_jacobian_u2)/='CENTERED')write(unitstat,'(a,i0)') 'boundary_jacobian_forward_evaluations=',boundary_forward_total
    if(riser_on)then
      write(unitstat,'(a,i0)') 'riser_head_created=',riser_counts(1)
      write(unitstat,'(a,i0)') 'riser_head_crossings_up=',riser_counts(2)
      write(unitstat,'(a,i0)') 'riser_head_crossings_down=',riser_counts(3)
      write(unitstat,'(a,i0)') 'riser_head_guess_fallbacks=',diag_head_fallbacks
      write(unitstat,'(a,i0)') 'riser_head_cell_final=',head_cell
    endif
    if(front_subcell_on)then
      write(unitstat,'(a,i0)') 'front_formed=',front_formed
      write(unitstat,'(a,i0)') 'front_crossings_upstream=',front_cross_up
      write(unitstat,'(a,i0)') 'front_crossings_downstream=',front_cross_down
      write(unitstat,'(a,i0)') 'front_vanished=',front_vanished
      write(unitstat,'(a,i0)') 'front_cell_final=',front_cell
      write(unitstat,'(a,i0)') 'front_steps=',front_steps
      write(unitstat,'(a,i0)') 'front_lax_violations=',front_lax_bad
      write(unitstat,'(a,es24.16)') 'front_max_position_m=',front_xmax
      write(unitstat,'(a,i0)') 'seal_events=',front_formed
      write(unitstat,'(a,i0)') 'unseal_events=',front_vanished
      write(unitstat,'(a,i0)') 'seal_to_seal_intervals=',max(front_formed-1,0)
      write(unitstat,'(a,es24.16)') 'last_seal_time_s=',diag_last_seal
      write(unitstat,'(a,es24.16)') 'last_seal_to_seal_interval_s=',diag_last_period
      write(unitstat,'(a,a)') 'front_momentum_jump=',trim(this%cfg%front_momentum_jump)
      write(unitstat,'(a,es24.16)') 'front_rh_liquid_max_abs_kg_m2_s=',diag_rh_max(1)*this%cfg%omega_rho*this%cfg%omega_u
      write(unitstat,'(a,es24.16)') 'front_rh_gas_max_abs_kg_m2_s=',diag_rh_max(2)*this%cfg%omega_rho*this%cfg%omega_u
      write(unitstat,'(a,es24.16)') 'front_rh_momentum_max_abs_Pa=',diag_rh_max(3)*this%cfg%omega_rho*this%cfg%omega_u**2
      write(unitstat,'(a,i0)') 'conservative_remaps=',diag_remaps
      write(unitstat,'(a,3(es24.16,1x))') 'remap_max_abs_nondim=',diag_remap_max
      write(unitstat,'(a,3(es24.16,1x))') 'remap_net_sum_nondim=',diag_remap_sum
      write(unitstat,'(a,3(es24.16,1x))') 'remap_conservation_defect_max_abs_nondim=',diag_remap_defect
      if(outlet_trace_on)write(unitstat,'(a,i0)') 'riser_head_outlet_trace_evaluations=',outlet_trace_count
      if(muscl_on)then
        write(unitstat,'(a,i0)') 'muscl_reconstructed_face_evaluations=',muscl_faces_total
        write(unitstat,'(a,i0)') 'muscl_zero_slope_cells_last_assembly=',muscl_flat_cells
        write(unitstat,'(a,i0)') 'muscl_reconstructed_faces_last_assembly=',muscl_faces_last
      endif
      if(trim(this%cfg%riser_head_dissolve)/='OFF')write(unitstat,'(a,i0)') 'riser_head_dissolved=',diag_head_dissolved
      if(head_nojump)write(unitstat,'(a,i0)') 'riser_head_dissolved_no_jump=',diag_head_nojump
      if(rmp_shift)write(unitstat,'(a,i0)') 'bdf2_remap_history_shifts=',diag_rmp_shifts
      if(rmp_restart)write(unitstat,'(a,i0)') 'bdf2_remap_history_restarts=',diag_rmp_restarts
      if(trim(this%cfg%front_split_start)=='ROBUST')write(unitstat,'(a,i0,1x,i0)') 'front_split_robust_starts_halvings=', &
        split_robust_starts,split_robust_halvings
      if(trim(this%cfg%outlet_backflow)=='RESERVOIR')write(unitstat,'(a,i0)') 'outlet_reservoir_evaluations=',outlet_reservoir_count
      if(closure_replay)write(unitstat,'(a)') 'restart_closure_change=REPLAY (replay with constitutive change)'
      if(trim(this%cfg%outlet_backflow)=='GAS_RESERVOIR'.or.trim(this%cfg%outlet_backflow)=='LIQUID_RESERVOIR') &
        write(unitstat,'(a,2(1x,i0))') 'outlet_kinematic_changed_mixture_pure=',outlet_kinematic_mixture_count, &
        outlet_kinematic_pure_count
      if(head_exit_on)then
        write(unitstat,'(a,i0)') 'riser_head_exit_remaps=',diag_head_exits
        write(unitstat,'(a,3es25.16)') 'riser_head_exit_remap_sum_nondim=',diag_head_exit_sum
        write(unitstat,'(a,3es25.16)') 'riser_head_exit_remap_max_abs_nondim=',diag_head_exit_max
      endif
      if(trim(this%cfg%riser_head_start)=='FIXED_POINT')then
        write(unitstat,'(a,i0)') 'riser_head_start_roots_found=',diag_head_roots
        write(unitstat,'(a,i0)') 'riser_head_start_without_root=',diag_head_noroot
      endif
    endif
    if(trim(this%cfg%newton_jacobian)=='COUPLED')write(unitstat,'(a,i0)') 'coupled_fd_columns_total=',coupled_fd_columns
    if(alpha2gamma_mode>0)then
      write(unitstat,'(a,i0)') 'alpha2gamma_calls=',alpha2gamma_calls
      write(unitstat,'(a,i0)') 'alpha2gamma_memo_hits=',alpha2gamma_hits
    endif
    close(unitstat)
    if(present(status))status=finstatus
  contains
    subroutine front_alpha_of(ic,alpha_c,fc)
      !! void fraction of pipe cell ic at the accepted state (EOS only)
      integer,intent(in)::ic
      real(wp),intent(out)::alpha_c
      integer,intent(out)::fc
      real(wp)::p_,rl_,rg_,dp_
      if(allocated(ulo))then
        call front_eos(this,U(ic,:),p_,rl_,rg_,alpha_c,dp_,fc,ulo(ic))
      else
        call front_eos(this,U(ic,:),p_,rl_,rg_,alpha_c,dp_,fc)
      endif
    end subroutine front_alpha_of
    subroutine front_refresh()
      !! stratified void fraction of the front cell for the next step (upstream neighbour at the
      !! accepted state plus the offset fixed when the front entered the cell) and diagnostics
      use module_lapack_small,only:dgeev_3x3
      real(wp)::an,v_(6),f_(3),s_(3),a_(3,3),d_(3,3),er(3),ei(3),evec(3,3),t_
      integer::fc,i1,i2
      front_lax=0.0_wp;front_rh=0.0_wp;front_pref=0.0_wp
      if(front_cell<=0)then
        front_last(1:3)=0.0_wp;front_alpha_s=0.0_wp;return
      endif
      call front_alpha_of(front_cell-1,an,fc)
      if(fc/=0)then
        finstatus=6201;return
      endif
      front_alpha_s=an+front_offset
      call front_split(this,U(front_cell,:),thetav(front_cell),front_alpha_s,frus,frul,frphi,frsf,fc, &
        cid=front_two_phase_closure())
      if(fc/=0)then
        finstatus=6201;return
      endif
      front_last(1:3)=[frphi,frsf,front_alpha_s]
      ! Lax margin of the two-phase side: lambda2(US) - s (gas must enter the front)
      call this%point_state(frus,thetav(front_cell),v_,f_,s_,a_,d_,fc,.true.,front_two_phase_closure())
      if(fc==0)front_pref=v_(4)
      if(fc==0)then
        ! Rankine-Hugoniot residuals s [U] - [F] of the reconstructed pair. Phase masses: zero by
        ! construction (round-off). Momentum: the dynamic pressure jump of the front,
        ! rho_l alpha (1-alpha) (u_l - s)^2, which the single-pressure reconstruction does not carry.
        front_rh(1)=frsf*(frul(1)-frus(1))-(frul(3)-f_(1))
        front_rh(2)=frsf*(0.0_wp-frus(2))-(0.0_wp-f_(2))
        front_rh(3)=frsf*(frul(3)-frus(3))-(frul(3)**2/frul(1)-(f_(3)-this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)*v_(4)))
        ! round 18: with the pressure of the liquid part (p_L from its density)
        if(trim(this%cfg%front_momentum_jump)/='NONE')front_rh(3)=front_rh(3)-this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)* &
          (this%cfg%nP_l0+this%cfg%nCl**2*(frul(1)-this%cfg%nrho_l0)-v_(4))
      endif
      if(fc==0)call dgeev_3x3(a_,er,ei,evec,fc)
      if(fc==0)then
        do i1=1,2
          do i2=i1+1,3
            if(er(i2)<er(i1))then
              t_=er(i1);er(i1)=er(i2);er(i2)=t_
            endif
          enddo
        enddo
        front_lax=er(2)-frsf
      else
        front_lax=ieee_value(0.0_wp,ieee_quiet_nan)
      endif
    end subroutine front_refresh
    subroutine jt_probe(us,want)
      !! Round 27.7 (junction_trace_regime='BURR_TD'): closure that the pipe-side trace of the junction solution of
      !! state us asks for. The junction face is solved as in the residual (same tracked-front states, lagged
      !! dissipation and trace closure jt_cid); its pipe trace U* = ((1-a*) rho_l(p*), a* rho_g(p*), G_l* + G_g*)
      !! (U3 = U1 u_l + U2 u_g is the total mass flux) is recovered with the STRATIFIED closure and the Burr criterion
      !! is applied to that candidate, exactly as dynamic_regime_probe does for a cell. want = 0 (the cell closure)
      !! while the candidate is stratified-stable or one phase is absent (sealed junction); closure_pipe_drift when it
      !! is unstable or has no stratified candidate. A failed junction evaluation keeps the current value.
      use module_lapack_small, only: dgeev_3x3
      real(wp),intent(in)::us(:,:)
      integer,intent(out)::want
      real(wp)::tr(6),bf_(3),bp_(3),ua_(3),ub_(3),ust_(3),vv_(6),ff_(3),ss_(3),aa_(3,3),dd_(3,3),rl_,rg_,a_,mm_
      real(wp)::as_,er_(3),ei_(3),vr_(3,3)
      integer,allocatable::jf_(:)
      integer::ib_,cc_,st_,frm_,nr_,wown_,cnow_
      logical::blk_
      want=jt_cid
      ib_=lo+this%cfg%N_pipe-1
      if(global_single_phase(us,this%cfg)>0)then
        want=0;return
      endif
      call front_face_states(this,us,ib_,ua_,ub_,jf_,cc_)
      if(cc_/=0)return
      tr=ieee_value(0.0_wp,ieee_quiet_nan)
      if(allocated(this%lagged_dissipation))then
        call this%face_pair(ua_,ub_,thetav(ib_),thetav(ib_+1),bf_,bp_,cc_,blocking_active=blk_,junction_trace=tr, &
          dissipation_matrix=this%lagged_dissipation(:,:,ib_),left_cell=ib_,force_ids=jf_)
      else
        call this%face_pair(ua_,ub_,thetav(ib_),thetav(ib_+1),bf_,bp_,cc_,blocking_active=blk_,junction_trace=tr, &
          left_cell=ib_,force_ids=jf_)
      endif
      if(cc_/=0.or..not.all(ieee_is_finite(tr(1:4))))return
      a_=tr(4)
      if(.not.(a_>0.0_wp.and.a_<1.0_wp))then
        want=0;return
      endif
      rg_=tr(1)/this%cfg%nCg**2;rl_=this%cfg%nrho_l0+(tr(1)-this%cfg%nP_l0)/this%cfg%nCl**2
      ust_=[(1.0_wp-a_)*rl_,a_*rg_,tr(2)+tr(3)]
      frm_=1
      if(trim(this%cfg%burr_criterion)=='BURR53')frm_=2
      if(trim(this%cfg%burr_criterion)=='PRINTED')frm_=3
      if(trim(this%cfg%burr_probe_basis)=='FLOW_RATES')then
        ! Round 27.8: Taitel-Dukler candidate at the phase mass fluxes G_l*, G_g* of the trace (its own closure)
        call stratified_rate_candidate(this,tr(1),tr(2),tr(3),thetav(ib_),frm_,as_,mm_,nr_,st_)
        want=this%cfg%closure_pipe_drift
        if(nr_>0.and.(st_==0.and.mm_<0.0_wp.or.st_==2))want=0
      else
        call this%point_state(ust_,thetav(ib_),vv_,ff_,ss_,aa_,dd_,cc_,.false.,1)
        if(cc_/=0)then
          want=this%cfg%closure_pipe_drift
        else
          mm_=stratified_stability_margin(vv_(1),vv_(6)*this%cfg%omega_u,vv_(2)*this%cfg%omega_rho, &
            vv_(3)*this%cfg%omega_rho,thetav(ib_),this%cfg%D_H,this%cfg%G,frm_,st_)
          want=0
          if(st_==0)then
            if(mm_>=0.0_wp)want=this%cfg%closure_pipe_drift
          else if(st_/=2)then
            want=this%cfg%closure_pipe_drift
          endif
        endif
      endif
      if(trim(this%cfg%junction_trace_regime)=='CHARACTERISTIC')then
        ! Round 27.8: the flow pattern travels with the kinematic (void) wave lambda_2 of the pipe-side trace under
        ! the closure the trace currently uses. lambda_2 > 0: the wave enters the junction from the pipe, the trace
        ! takes the regime of the adjacent pipe cell (want = 0). lambda_2 <= 0 or no real spectrum: the pattern is
        ! set at the junction and the trace keeps its own decision above.
        wown_=want;cnow_=cell_closure(this,thetav(ib_),ib_)
        if(jt_cid>0.and.cnow_/=CLOSURE_LIQUID)cnow_=jt_cid
        jt_char_last=[ieee_value(0.0_wp,ieee_quiet_nan),real(wown_,wp),real(cell_closure(this,thetav(ib_),ib_),wp)]
        if(cnow_==CLOSURE_LIQUID)return
        call this%point_state(ust_,thetav(ib_),vv_,ff_,ss_,aa_,dd_,cc_,.true.,cnow_)
        if(cc_/=0)return
        call dgeev_3x3(aa_,er_,ei_,vr_,cc_)
        if(cc_/=0)return
        if(any(ei_/=0.0_wp))return
        call sort3(er_)
        jt_char_last(1)=er_(2)
        if(er_(2)>0.0_wp)want=0
      endif
    end subroutine jt_probe
    subroutine write_flow_rate_audit()
      !! Round 27.8 (burr_probe_diagnostics): one line per step from the step-start probe of the accepted state
      integer::i_,nd_,nfs_,nnc_,nsu_,kc_,fc_
      logical::sflow_,sstate_
      nd_=0;nfs_=0;nnc_=0;nsu_=0
      do i_=lo,lo+this%cfg%N_pipe-1
        if(drp_nroots(i_)<0)cycle
        kc_=nint(drp_diag(i_,7))
        sflow_=drp_nroots(i_)>0.and.drp_diag(i_,6)<0.0_wp
        if(kc_/=this%cfg%closure_pipe)then
          nd_=nd_+1
          if(drp_nroots(i_)==0)then
            nnc_=nnc_+1
          else if(sflow_)then
            nfs_=nfs_+1
          endif
        else
          sstate_=drp_diag(i_,2)<0.0_wp
          if(sstate_.neqv.sflow_)nsu_=nsu_+1
        endif
      enddo
      fc_=0
      if(front_cell>0)fc_=front_cell-lo+1
      write(unitrfr,'(i0,",",es24.16,6(",",i0),3(",",es16.8))',advance='no')step,tcur*this%cfg%omega_t,nd_,nfs_,nnc_, &
        nsu_,fc_,jt_cid,jt_char_last
      do i_=lo+this%cfg%N_pipe-4,lo+this%cfg%N_pipe-1
        write(unitrfr,'(",",i0,6(",",es16.8),",",i0)',advance='no')nint(drp_diag(i_,7)),drp_diag(i_,1:6),drp_nroots(i_)
      enddo
      write(unitrfr,'(a)')''
    end subroutine write_flow_rate_audit
    subroutine sort3(x)
      real(wp),intent(inout)::x(3)
      real(wp)::t_
      if(x(2)<x(1))then
        t_=x(1);x(1)=x(2);x(2)=t_
      endif
      if(x(3)<x(2))then
        t_=x(2);x(2)=x(3);x(3)=t_
      endif
      if(x(2)<x(1))then
        t_=x(1);x(1)=x(2);x(2)=t_
      endif
    end subroutine sort3
    subroutine front_initial()
      !! front of the initial state: front_init_cell, or liquid cells (U2 = 0) next to the junction
      integer::iN,ic
      iN=lo+this%cfg%N_pipe-1
      if(this%cfg%front_init_cell>0)then
        front_cell=iN-this%cfg%front_init_cell+1;front_offset=this%cfg%front_init_offset
      else if(U(iN,2)==0.0_wp)then
        ic=iN
        do while(ic>lo+1.and.U(ic,2)==0.0_wp)
          ic=ic-1
        enddo
        front_cell=ic
      endif
      if(front_cell>0)then
        if(front_cell<lo+1.or.any(U(front_cell+1:iN,2)/=0.0_wp))error stop 'front_init: cells downstream of the front must have U2 = 0'
        call front_refresh()
      endif
    end subroutine front_initial
    subroutine front_update()
      !! Round 17: bookkeeping of the tracked front at an ACCEPTED state.
      !!  formation      first accepted step with the junction sealed (H7): the front is created in
      !!                 the last pipe cell with phi = 0 (offset = own void fraction - neighbour's);
      !!  phi >= 1       the front passed the upstream face by (phi-1) cell widths. Conservative
      !!                 remap (relabelling, total content of the two cells unchanged): the cell
      !!                 becomes the liquid state UL of its reconstruction and the difference goes
      !!                 to the upstream cell, which now holds the front;
      !!  phi <= 0       the front passed the downstream face: the cell becomes its stratified state
      !!                 US, the difference goes to the downstream (liquid) cell; in the last pipe
      !!                 cell the front reaches the junction and disappears (no state is changed).
      integer::iN,m,fc
      real(wp)::d(3),an,an2,tot(3)
      iN=lo+this%cfg%N_pipe-1
      front_event=0;front_remap=0.0_wp
      if(front_cell==0)then
        if(.not.ieee_is_finite(junction_config_last))goto 90
        if(nint(junction_config_last)/=7)goto 90
        call front_alpha_of(iN,an,fc)
        if(fc==0)call front_alpha_of(iN-1,an2,fc)
        if(fc/=0)then
          finstatus=6201;return
        endif
        front_cell=iN;front_offset=an-an2;front_formed=front_formed+1;front_event=1
      else
        m=front_cell
        if(allocated(ulo))then
          call front_split(this,U(m,:),thetav(m),front_alpha_s,frus,frul,frphi,frsf,fc,ulo(m),front_two_phase_closure())
        else
          call front_split(this,U(m,:),thetav(m),front_alpha_s,frus,frul,frphi,frsf,fc,cid=front_two_phase_closure())
        endif
        if(fc/=0)then
          finstatus=6201;return
        endif
        if(frphi>=1.0_wp)then
          if(m-2<lo)then
            finstatus=6202;return
          endif
          call front_alpha_of(m-1,an,fc)
          if(fc==0)call front_alpha_of(m-2,an2,fc)
          if(fc/=0)then
            finstatus=6201;return
          endif
          tot=U(m,:)*this%cfg%cell_width(m)+U(m-1,:)*this%cfg%cell_width(m-1)
          d=U(m,:)-frul;U(m,:)=frul;U(m-1,:)=U(m-1,:)+d
          rmp(m,:)=rmp(m,:)-d;rmp(m-1,:)=rmp(m-1,:)+d;rmp_event=.true.
          if(allocated(ulo))then
            rmp_lo(m-1)=rmp_lo(m-1)+ulo(m);rmp_lo(m)=rmp_lo(m)-ulo(m)
          endif
          diag_remap_defect=max(diag_remap_defect,abs(U(m,:)*this%cfg%cell_width(m)+U(m-1,:)*this%cfg%cell_width(m-1)-tot)/ &
            this%cfg%cell_width(m))
          if(allocated(ulo))then
            ulo(m-1)=ulo(m-1)+ulo(m);ulo(m)=0.0_wp
          endif
          front_cell=m-1;front_offset=an-an2;front_cross_up=front_cross_up+1;front_event=2;front_remap=d
        else if(frphi<=0.0_wp)then
          if(m==iN)then
            front_cell=0;front_offset=0.0_wp;front_vanished=front_vanished+1;front_event=4
          else
            tot=U(m,:)*this%cfg%cell_width(m)+U(m+1,:)*this%cfg%cell_width(m+1)
            d=U(m,:)-frus;U(m,:)=frus;U(m+1,:)=U(m+1,:)+d
            rmp(m,:)=rmp(m,:)-d;rmp(m+1,:)=rmp(m+1,:)+d;rmp_event=.true.
            if(allocated(ulo))then
              rmp_lo(m+1)=rmp_lo(m+1)+ulo(m);rmp_lo(m)=rmp_lo(m)-ulo(m)
            endif
            diag_remap_defect=max(diag_remap_defect,abs(U(m,:)*this%cfg%cell_width(m)+U(m+1,:)*this%cfg%cell_width(m+1)-tot)/ &
              this%cfg%cell_width(m))
            if(allocated(ulo))then
              ulo(m+1)=ulo(m+1)+ulo(m);ulo(m)=0.0_wp
            endif
            front_cell=m+1;front_offset=0.0_wp;front_cross_down=front_cross_down+1;front_event=3;front_remap=d
          endif
        endif
        if(front_event==2.or.front_event==3)call apply_ghost_cells(U,this%cfg%num_dummy_cells)
      endif
      if(riser_on)call riser_update()
      call front_refresh()
      if(riser_on)call riser_refresh()
      return
90    continue
      ! no pipe front and no seal: only the riser front (if any) is updated
      if(riser_on)then
        call riser_update()
        call riser_refresh()
      endif
    end subroutine front_update
    subroutine riser_move(ifrom,ito,unew)
      !! conservative remap of a face crossing: cell ifrom becomes unew, the difference goes to ito
      integer,intent(in)::ifrom,ito
      real(wp),intent(in)::unew(3)
      real(wp)::d(3),rat,tot(3)
      rat=this%cfg%cell_width(ifrom)/this%cfg%cell_width(ito)
      tot=U(ifrom,:)*this%cfg%cell_width(ifrom)+U(ito,:)*this%cfg%cell_width(ito)
      d=U(ifrom,:)-unew;U(ifrom,:)=unew;U(ito,:)=U(ito,:)+d*rat
      rmp(ifrom,:)=rmp(ifrom,:)-d;rmp(ito,:)=rmp(ito,:)+d*rat;rmp_event=.true.
      if(allocated(ulo))then
        rmp_lo(ito)=rmp_lo(ito)+ulo(ifrom)*rat;rmp_lo(ifrom)=rmp_lo(ifrom)-ulo(ifrom)
      endif
      diag_remap_defect=max(diag_remap_defect,abs(U(ifrom,:)*this%cfg%cell_width(ifrom)+U(ito,:)*this%cfg%cell_width(ito)-tot)/ &
        this%cfg%cell_width(ifrom))
      if(allocated(ulo))then
        ulo(ito)=ulo(ito)+ulo(ifrom)*rat;ulo(ifrom)=0.0_wp
      endif
      diag_remaps=diag_remaps+1;diag_remap_max=max(diag_remap_max,abs(d));diag_remap_sum=diag_remap_sum+d
    end subroutine riser_move
    subroutine riser_update()
      !! Round 18: bookkeeping of the gas penetration front of the riser at an ACCEPTED state.
      !! Events: 1 created (the pipe front reached the junction), 2 crossed the upper face,
      !! 3 crossed the lower face, 4 back at the junction, 5 left through the top of the riser.
      !! Crossings are the conservative remap of riser_move. The cells ahead of the front are
      !! regular riser cells (their evanescent gas is never removed).
      integer::iN,h,fc,ks,nroot,kb,sa,sb,sm
      real(wp)::u2p(3),ulq(3),frac,sf,an,an2,u2q(3),ulq2(3),frac2,sf2
      integer,parameter::NSC=49
      real(wp)::asc(NSC),rsc(NSC),roots(8),ra,rb,rm,xa,xb,xm,best,tgt
      integer::ssc(NSC)
      iN=lo+this%cfg%N_pipe-1
      head_event=0;fc=0
      if(head_cell>0.and.head_dissolve_pending)then
        head_dissolve_pending=.false.
        head_cell=0;head_event=6;diag_head_dissolved=diag_head_dissolved+1;diag_head_nojump=diag_head_nojump+1
      else if(head_cell>0)then
        h=head_cell
        call tracked_split(this,U,h,3,u2p,ulq,frac,sf,fc)
        if(fc/=0)then
          finstatus=6204;return
        endif
        if(frac<=0.0_wp)then
          if(h==hi)then
            if(head_exit_on)call riser_exit_remap(u2p,ulq,frac,sf)
            head_cell=0;head_event=5
          else
            call riser_move(h,h+1,u2p)
            head_cell=h+1;head_offset=0.0_wp;head_event=2;riser_counts(2)=riser_counts(2)+1
            if(trim(this%cfg%riser_head_dissolve)/='OFF')then
              ! Round 20: frac of the cell just entered, with the same reference (alpha_B, pressure).
              ! After a crossing with -1 < frac < 0 into a LIQUID cell the new liquid fraction is
              ! 1 - |frac| w_h/w_{h+1} > 0. A value <= 0 means that the cell already held gas up to the
              ! level of the mixture: there is no liquid state ahead and the jump (alpha_B | liquid) does
              ! not exist in it. The head is no longer tracked; no state is changed (the crossing was
              ! the conservative relabelling of riser_move).
              call apply_ghost_cells(U,this%cfg%num_dummy_cells)
              call tracked_split(this,U,h+1,3,u2q,ulq2,frac2,sf2,fc)
              if(fc==0.and.frac2<=0.0_wp)then
                head_cell=0;head_event=6;diag_head_dissolved=diag_head_dissolved+1
              endif
              fc=0
            endif
          endif
        else if(frac>=1.0_wp)then
          if(h==iN+1)then
            head_cell=0;head_event=4
          else
            call front_alpha_of(h-1,an,fc)
            an2=junction_rstar_last
            if(fc==0.and.h-2>iN)call front_alpha_of(h-2,an2,fc)
            if(fc/=0)then
              finstatus=6204;return
            endif
            call riser_move(h,h-1,ulq)
            head_cell=h-1;head_offset=an-an2;head_event=3;riser_counts(3)=riser_counts(3)+1
          endif
        endif
      else if(front_event==4)then
        ! the pipe front reached the junction: gas arrives at the base of a liquid-filled riser
        head_cell=iN+1;head_offset=0.0_wp;head_alpha=0.1_wp;head_event=1;riser_counts(1)=riser_counts(1)+1
        ! Round 19: reference void fraction of the first penetration step. The mixture state shown to
        ! the junction lies on the contact curve through the liquid state of the cell for any value,
        ! so the value only has to make the junction problem solvable. The default 0.1 is kept; the
        ! other candidates are tried only when the junction face cannot be solved with it (no state
        ! is changed by these evaluations; the diagnostics of the face are restored).
        hg_cand=[0.1_wp,head_alpha_last,0.05_wp,0.2_wp,0.02_wp,0.4_wp]
        hg_keep=[junction_rstar_last,junction_config_last]
        do hg_k=1,6
          if(.not.(hg_cand(hg_k)>0.0_wp))cycle
          head_alpha=hg_cand(hg_k)
          call front_face_states(this,U,iN,dga,dgb,dgf,dgc)
          if(dgc==0)call this%face_pair(dga,dgb,thetav(iN),thetav(iN+1),hg_fm,hg_fp,dgc,left_cell=iN,force_ids=dgf)
          write(unithg,'(i0,",",es24.16,",",i0,",",es24.16,",",i0)')step+1,(tcur+dt)*this%cfg%omega_t,hg_k,head_alpha,dgc
          if(dgc==0)exit
        enddo
        junction_rstar_last=hg_keep(1);junction_config_last=hg_keep(2)
        if(dgc/=0)then
          head_alpha=0.1_wp
        else if(hg_k>1)then
          diag_head_fallbacks=diag_head_fallbacks+1
        endif
        if(trim(this%cfg%riser_head_start)=='FIXED_POINT')then
          ! Round 20: the reference of the first penetration step is the void fraction that the
          ! junction solution itself gives to the riser side: root of g(a) = alpha_R*(a) - a.
          ! Scan of the solvable range (logarithmic, 1e-4 ... 0.6), bisection of every sign change
          ! between two solvable points, all roots logged. Selection: the root nearest to the value
          ! of the previous penetration (continuation of the branch); without a previous value, the
          ! smallest root. Without any root the round-19 choice above is kept and counted.
          nroot=0
          do ks=1,NSC
            asc(ks)=10.0_wp**(-4.0_wp+(ks-1)*(log10(0.6_wp)+4.0_wp)/(NSC-1))
            call head_trace(asc(ks),ssc(ks),rsc(ks))
            write(unithr,'(i0,",",es24.16,",scan,",es24.16,",",i0,2(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t, &
              asc(ks),ssc(ks),rsc(ks)+asc(ks),rsc(ks)
          enddo
          do ks=1,NSC-1
            if(ssc(ks)/=0.or.ssc(ks+1)/=0)cycle
            if(rsc(ks)==0.0_wp.or.(rsc(ks)<0.0_wp.neqv.rsc(ks+1)<0.0_wp))then
              xa=asc(ks);xb=asc(ks+1);ra=rsc(ks);rb=rsc(ks+1);sm=0
              do kb=1,60
                xm=0.5_wp*(xa+xb);call head_trace(xm,sm,rm)
                if(sm/=0)exit
                if(rm<0.0_wp.eqv.ra<0.0_wp)then
                  xa=xm;ra=rm
                else
                  xb=xm;rb=rm
                endif
                if(xb-xa<=1e-13_wp*xa)exit
              enddo
              ! a sign change that does not close to a zero is a jump of the map, not a root
              if(sm==0.and.max(abs(ra),abs(rb))<=1e-8_wp.and.nroot<8)then
                nroot=nroot+1;roots(nroot)=0.5_wp*(xa+xb)
                write(unithr,'(i0,",",es24.16,",root,",es24.16,",",i0,2(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t, &
                  roots(nroot),0,roots(nroot)+0.5_wp*(ra+rb),0.5_wp*(ra+rb)
              endif
            endif
          enddo
          if(nroot>0)then
            tgt=head_alpha_last;best=roots(1)
            if(tgt>0.0_wp)then
              do ks=2,nroot
                if(abs(roots(ks)-tgt)<abs(best-tgt))best=roots(ks)
              enddo
            endif
            head_alpha=best;diag_head_roots=diag_head_roots+nroot
            write(unithr,'(i0,",",es24.16,",selected,",es24.16,",",i0,2(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,best,nroot,best,0.0_wp
          else
            diag_head_noroot=diag_head_noroot+1
            write(unithr,'(i0,",",es24.16,",no_root,",es24.16,",",i0,2(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,head_alpha,dgc,0.0_wp,0.0_wp
          endif
          junction_rstar_last=hg_keep(1);junction_config_last=hg_keep(2)
        endif
      endif
      if(head_event==2.or.head_event==3.or.(head_event==5.and.head_exit_on))call apply_ghost_cells(U,this%cfg%num_dummy_cells)
    end subroutine riser_update
    subroutine equilibrated_solve(info_)
      !! round 23: the Newton system after the diagonal change of variables dx = Cs y and of equations Rs
      integer,intent(out)::info_
      real(wp),allocatable::cs(:,:),rs(:,:),sa(:,:,:),sb(:,:,:),sc(:,:,:),sa2(:,:,:),sc2(:,:,:),y(:,:)
      integer::nb_,k_,q_,ii
      real(wp)::s2
      nb_=size(r,2)
      allocate(cs(3,nb_),rs(3,nb_),y(3,nb_))
      do k_=1,nb_
        ii=lo+k_-1
        s2=max(abs(trial(ii,2)),abs(old(ii,2)))
        ! round 23: with the frozen FLUX scale, the scale of the gas equation (content and throughput of the step)
        if(gscale_frz_on.and.allocated(gscale_frz))then
          if(size(gscale_frz)==nb_)s2=max(s2,gscale_frz(k_))
        endif
        if(.not.(s2>0.0_wp))s2=1.0_wp   ! a gas-free cell (U2 = 0 exactly): the gas unknown keeps unit scale
        cs(:,k_)=[max(abs(trial(ii,1)),1e-3_wp),s2,max(abs(trial(ii,3)),1.0_wp)]
        rs(:,k_)=1.0_wp/[max(old(ii,1),1e-3_wp),s2,max(abs(old(ii,3)),1.0_wp)]
      enddo
      sa=a;sb=b;sc=c
      do k_=1,nb_
        do q_=1,3
          sb(q_,:,k_)=rs(q_,k_)*b(q_,:,k_)*cs(:,k_)
          if(k_>1)sa(q_,:,k_)=rs(q_,k_)*a(q_,:,k_)*cs(:,k_-1)
          if(k_<nb_)sc(q_,:,k_)=rs(q_,k_)*c(q_,:,k_)*cs(:,k_+1)
        enddo
      enddo
      if(muscl_on)then
        sa2=a2;sc2=c2
        do k_=1,nb_
          do q_=1,3
            if(k_>2)sa2(q_,:,k_)=rs(q_,k_)*a2(q_,:,k_)*cs(:,k_-2)
            if(k_<nb_-1)sc2(q_,:,k_)=rs(q_,k_)*c2(q_,:,k_)*cs(:,k_+2)
          enddo
        enddo
        call this%ti%solve_block_pentadiagonal_3x3(sa2,sa,sb,sc,sc2,-rs*r,y,info_)
      else
        call this%ti%solve_block_tridiagonal_3x3(sa,sb,sc,-rs*r,y,info_)
      endif
      if(info_==0)dx=cs*y
    end subroutine equilibrated_solve
    subroutine read_table(path,tab)
      !! two columns (time s, value), '#' comments, increasing times; refused otherwise
      character(len=*),intent(in)::path
      real(wp),allocatable,intent(out)::tab(:,:)
      integer::un_,ios_,n_
      character(len=512)::line_
      real(wp)::a_,b_
      real(wp),allocatable::tmp_(:,:)
      allocate(tmp_(2,200000));n_=0
      open(newunit=un_,file=path,status='old',action='read',iostat=ios_)
      if(ios_/=0)error stop 'boundary table cannot be opened'
      do
        read(un_,'(a)',iostat=ios_)line_
        if(ios_/=0)exit
        line_=adjustl(line_)
        if(len_trim(line_)==0.or.line_(1:1)=='#'.or.line_(1:1)=='t')cycle
        read(line_,*,iostat=ios_)a_,b_
        if(ios_/=0)error stop 'boundary table: unreadable line'
        n_=n_+1;tmp_(:,n_)=[a_,b_]
      enddo
      close(un_)
      if(n_<2)error stop 'boundary table needs at least two rows'
      if(any(tmp_(1,2:n_)<=tmp_(1,1:n_-1)))error stop 'boundary table: times must increase'
      if(.not.all(ieee_is_finite(tmp_(:,1:n_))))error stop 'boundary table: non-finite value'
      tab=tmp_(:,1:n_)
    end subroutine read_table
    subroutine set_table_bc(t_,code_)
      real(wp),intent(in)::t_
      integer,intent(out)::code_
      real(wp)::v_
      code_=0
      if(bc_tab_gas_on)then
        call interp(tabg,t_,v_,code_)
        if(code_/=0)then
          code_=1;return
        endif
        if(.not.(v_>=0.0_wp))then
          code_=1;return
        endif
        bc_mug_now=v_/(this%cfg%AREA*this%cfg%omega_rho*this%cfg%omega_u)
      endif
      if(bc_tab_ps_on)then
        call interp(tabp,t_,v_,code_)
        if(code_/=0)then
          code_=2;return
        endif
        if(.not.(v_>0.0_wp))then
          code_=2;return
        endif
        bc_nps_now=v_/this%cfg%omega_P
      endif
    end subroutine set_table_bc
    subroutine interp(tab,t_,v_,code_)
      real(wp),intent(in)::tab(:,:),t_
      real(wp),intent(out)::v_
      integer,intent(out)::code_
      integer::k_,n_
      real(wp)::w_,tol_
      n_=size(tab,2);code_=1;v_=0.0_wp;tol_=1e-9_wp*max(1.0_wp,abs(t_))
      if(t_<tab(1,1)-tol_.or.t_>tab(1,n_)+tol_)return
      k_=1
      do while(k_<n_-1.and.tab(1,k_+1)<t_)
        k_=k_+1
      enddo
      w_=(t_-tab(1,k_))/(tab(1,k_+1)-tab(1,k_));w_=min(max(w_,0.0_wp),1.0_wp)
      v_=(1.0_wp-w_)*tab(2,k_)+w_*tab(2,k_+1);code_=0
    end subroutine interp
    subroutine riser_exit_remap(ub,ul_,phi_,s_)
      !! Round 22: the head left through the outlet face during the accepted step (phi_ <= 0 in the last
      !! cell). The residual of the step used the liquid trace at the outlet for the whole step, as an
      !! interior face ahead of the head does; the exact time integral of the outlet flux is
      !!   tau F_L + (dt - tau) F_B = dt F_L - (dt - tau) s (U_L - U_B)      (Rankine-Hugoniot of the head)
      !! and (dt - tau) s = |phi| dx is the overshoot. The cell average is U = U_B + phi (U_L - U_B), so
      !! the correction is exactly U := U_B: the same conservative remap as riser_move, with the cell
      !! beyond the face outside the domain. Nothing is clipped; the amount is logged and appears in the
      !! bookkeeping column of the global balance as a correction of the outlet flux integral.
      real(wp),intent(in)::ub(3),ul_(3),phi_,s_
      real(wp)::d(3),vb(6),fb(3),sb(3),ab(3,3),db(3,3),vl(6),fl(3),rh(3),w_,a0,a1,sc(3),pip_
      integer::cb,cl
      w_=this%cfg%cell_width(hi)
      d=U(hi,:)-ub
      if(allocated(ulo))then
        d(1)=d(1)+ulo(hi);ulo(hi)=0.0_wp
      endif
      call this%point_state(U(hi,:),thetav(hi),vb,fb,sb,ab,db,cb,.false.,this%cfg%closure_riser);a0=vb(1)
      U(hi,:)=ub
      call this%point_state(ub,thetav(hi),vb,fb,sb,ab,db,cb,.false.,this%cfg%closure_riser);a1=vb(1)
      call this%point_state(ul_,thetav(hi),vl,fl,sb,ab,db,cl,.false.,CLOSURE_LIQUID)
      rh=ieee_value(0.0_wp,ieee_quiet_nan)
      if(cb==0.and.cl==0)rh=(fl-s_*ul_)-(fb-s_*ub)
      pip_=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
      sc=[this%cfg%omega_rho*this%cfg%Lr*this%cfg%AREA,this%cfg%omega_rho*this%cfg%Lr*this%cfg%AREA, &
        this%cfg%omega_rho*this%cfg%omega_u*this%cfg%Lr*this%cfg%AREA]
      diag_head_exits=diag_head_exits+1;diag_head_exit_sum=diag_head_exit_sum+d*w_
      exit_out_corr=d(1:2)*w_*mass_scale;exit_remap_event=.true.
      diag_head_exit_max=max(diag_head_exit_max,abs(d*w_))
      write(unithx,'(i0,14(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,dt*this%cfg%omega_t,phi_,head_alpha, &
        s_*this%cfg%omega_u,-phi_*w_*this%cfg%Lr,-d*w_*sc,rh(1:2)*this%cfg%omega_rho*this%cfg%omega_u, &
        rh(3)*this%cfg%omega_rho*this%cfg%omega_u**2,a0,a1
    end subroutine riser_exit_remap
    subroutine head_trace(a_,st_,res_)
      !! junction face with the head reference a_: status and g = alpha_R* - a_ (no state is changed)
      real(wp),intent(in)::a_
      integer,intent(out)::st_
      real(wp),intent(out)::res_
      integer::jn_
      real(wp)::keep_
      jn_=lo+this%cfg%N_pipe-1
      keep_=head_alpha;head_alpha=a_;res_=0.0_wp;junction_rstar_last=0.0_wp
      call front_face_states(this,U,jn_,dga,dgb,dgf,st_)
      if(st_==0)call this%face_pair(dga,dgb,thetav(jn_),thetav(jn_+1),hg_fm,hg_fp,st_,left_cell=jn_,force_ids=dgf)
      if(st_==0)then
        if(junction_rstar_last>0.0_wp)then
          res_=junction_rstar_last-a_
        else
          st_=-1      ! solved without a gas-transmitting riser trace
        endif
      endif
      head_alpha=keep_
    end subroutine head_trace
    subroutine riser_refresh()
      !! reference void fraction of the penetration front for the next step and diagnostics: in the
      !! riser base cell the void fraction of the riser trace of the junction; above it the cell
      !! below the front plus the offset fixed at the crossing
      integer::iN,fc
      real(wp)::an,u2p(3),ulq(3),frac,sf,v_(6),f_(3),s_(3),a_(3,3),d_(3,3)
      iN=lo+this%cfg%N_pipe-1
      riser_diag=0.0_wp;fc=0
      if(head_cell<=0)then
        head_alpha=0.0_wp;head_pref=0.0_wp;return
      endif
      if(head_cell==iN+1)then
        if(junction_rstar_last>0.0_wp)then
          head_alpha=junction_rstar_last;head_alpha_last=junction_rstar_last
        endif
      else
        call front_alpha_of(head_cell-1,an,fc)
        head_alpha=an+head_offset
      endif
      if(fc==0)call tracked_split(this,U,head_cell,3,u2p,ulq,frac,sf,fc)
      if(fc==0)call this%point_state(u2p,thetav(head_cell),v_,f_,s_,a_,d_,fc,.false.,this%cfg%closure_riser)
      if(fc/=0)then
        finstatus=6204;return
      endif
      head_pref=v_(4)
      riser_diag=[frac,(real(head_cell-iN-1,wp)+1.0_wp-frac)*this%cfg%cell_width(head_cell)*this%cfg%Lr,sf*this%cfg%omega_u,head_alpha]
    end subroutine riser_refresh
    subroutine write_boundary_record(dts)
      use module_feed_contracts,only:inlet_mass_fluxes
      use module_lapack_small,only:dgeev_3x3
      real(wp),intent(in)::dts
      real(wp)::lb(3),rb(3),fl(3),fr(3),vel(2,2),data(20),pp(2),rl(2),rg(2),al(2)
      real(wp)::aa(3,3),er(3),ei(3),ev(3,3),massscale,pip,gl,gg,angle(2),cs,kin
      integer::st(2),spectral(2),nin(2),nzero(2),nwaves(2),ph,q,cc,model
      ph=global_single_phase(U,this%cfg)
      data=ieee_value(0._wp,ieee_quiet_nan);vel=ieee_value(0._wp,ieee_quiet_nan)
      spectral=-1;nin=-1;nzero=-1;nwaves=3
      if(ph>0)then
        call single_phase_boundary(U,this%cfg,ph,.true.,fl,st(1),lb)
        call single_phase_boundary(U,this%cfg,ph,.false.,fr,st(2),rb)
        nwaves=2
      else
        call boundary_flux(U(lo,:),thetav(lo),this%cfg,.true.,fl,st(1),lb,velocities=vel(:,1))
        call boundary_flux(U(hi,:),thetav(hi),this%cfg,.false.,fr,st(2),rb,velocities=vel(:,2))
      endif
      massscale=this%cfg%AREA*this%cfg%omega_rho*this%cfg%omega_u
      pip=this%cfg%omega_P/(this%cfg%omega_rho*this%cfg%omega_u**2)
      data(1:2)=accepted_in*massscale;data(8)=separator_np(this%cfg)*this%cfg%omega_P
      angle=[thetav(lo),thetav(hi)]
      if(trim(this%cfg%boundary_method)=='STEADY_TRACE')angle=[-this%cfg%beta,atan(this%cfg%Lr/this%cfg%CA)]
      do q=1,2
        if(st(q)/=0)cycle
        if(q==1)then
          pp(q)=pressure_fun_uj(lb(1),lb(2),this%cfg%nCg,this%cfg%nCl,this%cfg%nrho_l0,this%cfg%nP_l0)
        else
          pp(q)=pressure_fun_uj(rb(1),rb(2),this%cfg%nCg,this%cfg%nCl,this%cfg%nrho_l0,this%cfg%nP_l0)
        endif
        rl(q)=this%cfg%nrho_l0+(pp(q)-this%cfg%nP_l0)/this%cfg%nCl**2;rg(q)=pp(q)/this%cfg%nCg**2
        if(ph>0)then
          if(q==1)cs=lb(3)/lb(ph)
          if(q==2)cs=rb(3)/rb(ph)
          kin=cs
          cs=sqrt(pip)*this%cfg%nCl;if(ph==2)cs=sqrt(pip)*this%cfg%nCg
          nin(q)=count([kin-cs,kin+cs]<0);if(q==1)nin(q)=count([kin-cs,kin+cs]>0)
          nzero(q)=count([kin-cs,kin+cs]==0);spectral(q)=0
        else
          model=this%cfg%closure_pipe;if(q==2)model=this%cfg%closure_riser
          if(q==1)then
            al(q)=lb(2)/rg(q)
          else
            al(q)=rb(2)/rg(q)
          endif
          aa=DFduj(al(q),rl(q),rg(q),vel(1,q),vel(2,q),this%cfg%nCl,this%cfg%nCg,angle(q), &
            this%cfg%D_H,this%cfg%AREA,this%cfg%eps,this%cfg%G,this%cfg%mu_l,this%cfg%mu_g,this%cfg%sigma, &
            this%cfg%omega_u,this%cfg%omega_rho,this%cfg%omega_P,this%cfg%tol,status=cc,closure_id=model)
          spectral(q)=cc
          if(cc/=0)cycle
          call dgeev_3x3(aa,er,ei,ev,cc);spectral(q)=cc
          if(cc/=0)cycle
          if(any(ei/=0))then
            spectral(q)=-2;cycle
          endif
          nin(q)=count(er<0);if(q==1)nin(q)=count(er>0)
          nzero(q)=count(er==0)
        endif
      enddo
      if(st(1)==0)then
        call inlet_mass_fluxes(pp(1),this%cfg,gl,gg,cc)
        if(cc==0)then
          data(3:4)=[gl,gg]*massscale
          data(9:10)=data(1:2)-data(3:4)
          if(gl/=0)data(12)=data(9)/(abs(gl)*massscale)
          if(gg/=0)data(13)=data(10)/(abs(gg)*massscale)
        endif
        data(5)=pp(1)*this%cfg%omega_P
        data(14:15)=[rl(1),rg(1)]*this%cfg%omega_rho
        data(16:17)=accepted_in/[rl(1),rg(1)]*this%cfg%omega_u
        data(19:20)=data(16:17)*this%cfg%AREA
      endif
      if(st(2)==0)then
        data(6)=pp(2)*this%cfg%omega_P
        kin=0
        if(ph>0)then
          kin=rb(3)**2/rb(ph)
        else
          kin=rb(1)*vel(1,2)**2+rb(2)*vel(2,2)**2
        endif
        data(7)=(fout(3)-kin)/pip*this%cfg%omega_P
        data(11)=data(7)-data(8)
      endif
      if(all(st==0))data(18)=max(maxval(abs(fl(:2)-accepted_in)),maxval(abs(fr(:2)-accepted_out)))
      write(unitbc,'(i0,2(",",es25.16),11(",",i0),",",*(es25.16,:,","))') &
        step,tcur*this%cfg%omega_t,dts,ph,st,nin,nzero,nwaves,spectral,data,lb,rb,U(lo,:),U(hi,:)
      flush(unitbc)
    end subroutine
    subroutine write_checkpoint()
      integer::ck,ii,rename_status
      character(len=40)::seal_tag
      seal_tag=''
      if(trim(this%cfg%junction_seal)/='OFF')seal_tag=' junction_seal='//trim(this%cfg%junction_seal)
      open(newunit=ck,file=trim(this%cfg%out_dir)//'/checkpoint.next',status='replace')
      write(ck,'(a,i0,a,i0,13a)')'# PRIMS-F accepted U; autonomous model; dt is the next attempted step, not a reinitialization;'// &
        ' closure_pipe=',this%cfg%closure_pipe,' closure_riser=',this%cfg%closure_riser,' gas_eos=',trim(this%cfg%gas_eos), &
        ' junction_model=',trim(this%cfg%junction_model),' junction_flux=',trim(this%cfg%junction_flux), &
        ' junction_trace=',trim(this%cfg%junction_trace),' junction_riser_limit=',trim(this%cfg%junction_riser_limit), &
        ' junction_transmission=',trim(this%cfg%junction_transmission),trim(seal_tag)
      write(ck,'(5(i0,1x),6(es25.16e3,1x))')size(U,1),this%cfg%num_dummy_cells,this%cfg%N_pipe,step,rej, &
        tcur,dt,this%cfg%omega_t,this%cfg%omega_u,this%cfg%omega_rho,this%cfg%omega_P
      do ii=1,size(U,1)
        if(allocated(ulo))then
          ! u1_storage='DELTA': 7th column = low-order word of U1 (exact restart)
          write(ck,'(i0,7(1x,es25.16e3))')ii,vns(ii),thetav(ii),this%cfg%cell_width(ii),U(ii,:),ulo(ii)
        else
        write(ck,'(i0,6(1x,es25.16e3))')ii,vns(ii),thetav(ii),this%cfg%cell_width(ii),U(ii,:)
        endif
      enddo
      close(ck)
      rename_status=checkpoint_rename(trim(this%cfg%out_dir)//'/checkpoint.next'//c_null_char, &
        trim(this%cfg%out_dir)//'/checkpoint.dat'//c_null_char)
      if(rename_status/=0)error stop 'Checkpoint atomic rename failed (I/O, not physical failure)'
      if(trim(this%cfg%restart_write)/='OFF')call restart_write_file()
    end subroutine
    subroutine jac_audit_read_times()
      !! Round 21 (diagnostic): PRIMS_JAC_AUDIT_TIMES, comma-separated physical times (s)
      character(len=1024)::ts_
      integer::st_,k_,p_,q_
      call get_environment_variable('PRIMS_JAC_AUDIT_TIMES',ts_,status=st_)
      if(st_/=0.or.len_trim(ts_)==0)return
      p_=1
      do k_=1,size(jac_audit_times)
        q_=index(ts_(p_:),',')
        if(q_==0)then
          read(ts_(p_:),*)jac_audit_times(k_);jac_audit_ntimes=k_;exit
        endif
        read(ts_(p_:p_+q_-2),*)jac_audit_times(k_);jac_audit_ntimes=k_;p_=p_+q_
      enddo
    end subroutine
    subroutine jac_audit()
      !! Round 20 (diagnostic, PRIMS_JAC_AUDIT_OUT): assembled Jacobian (a, b, c) of the residual of the
      !! first Newton iterate against central differences of the SAME residual (same lagged dissipation,
      !! same front state), two steps and Richardson extrapolation. One row per column (cell, component).
      !! The difference of the two step sizes estimates the error of the reference itself.
      real(wp),allocatable::rp(:,:),rm(:,:),d1(:,:),d2(:,:),dd(:,:),aa_(:,:,:),bb_(:,:,:),cc_(:,:,:),ut(:,:)
      real(wp)::nn_,fi_(3),fo_(3),h_,asm(3,-2:2),ref(3,-2:2),er(3,-2:2),mxa,mxd,mxr,mxe,nonloc,den_
      integer::ua_,j_,k_,l_,c_,m_,kind_,iN_,pass_,hst_
      real(wp)::hrel_,u2cap_
      character(len=64)::hstr_
      iN_=lo+this%cfg%N_pipe-1
      hrel_=1e-5_wp;u2cap_=0.25_wp
      call get_environment_variable('PRIMS_JAC_AUDIT_HREL',hstr_,status=hst_)
      if(hst_==0.and.len_trim(hstr_)>0)read(hstr_,*)hrel_
      call get_environment_variable('PRIMS_JAC_AUDIT_U2CAP',hstr_,status=hst_)
      if(hst_==0.and.len_trim(hstr_)>0)read(hstr_,*)u2cap_
      allocate(rp(3,n),rm(3,n),d1(3,n),d2(3,n),dd(3,n),aa_(3,3,n),bb_(3,3,n),cc_(3,3,n),ut(size(U,1),3))
      open(newunit=ua_,file=trim(jac_audit_path),status='replace')
      write(ua_,'(a)')'step,time_s,cell,component,cell_kind,U_value,fd_step,max_abs_assembled,max_abs_difference,'// &
        'max_relative_difference,reference_error_estimate,max_abs_nonlocal,status'
      do j_=lo,hi
        l_=j_-lo+1
        kind_=merge(1,2,j_<=iN_)
        if(j_==iN_.or.j_==iN_+1)kind_=5
        if(j_==lo.or.j_==hi)kind_=6
        if(front_cell>0.and.j_>front_cell.and.j_<=iN_)kind_=7
        if(head_cell>0.and.j_>head_cell)kind_=8
        if(j_==front_cell)kind_=3
        if(j_==head_cell)kind_=4
        do k_=1,3
          h_=hrel_*max(abs(trial(j_,k_)),merge(1e-6_wp,1e-3_wp,k_==2))
          if(k_==2.and.trial(j_,2)>0.0_wp)h_=min(h_,u2cap_*trial(j_,2))
          if(k_==2.and.trial(j_,2)==0.0_wp)then
            ! exactly absent gas (liquid closure): the gas content is not an unknown of the cell
            write(ua_,'(i0,",",es24.16,3(",",i0),7(",",es16.8),",",i0)')step+1,(tcur+dt)*this%cfg%omega_t,j_-lo+1,k_,kind_,0.0_wp,0.0_wp, &
              maxval(abs(b(:,k_,l_))),0.0_wp,0.0_wp,0.0_wp,0.0_wp,-2
            cycle
          endif
          c_=0
          do pass_=1,2
            ut=trial;ut(j_,k_)=trial(j_,k_)+h_
            call this%assemble(ut,old,dte,rp,aa_,bb_,cc_,nn_,fi_,fo_,m_,.false.,u1_lo=ulo_trial,u1_lo_old=ulo_old,bdf_hist=hist)
            c_=max(c_,abs(m_))
            ut(j_,k_)=trial(j_,k_)-h_
            call this%assemble(ut,old,dte,rm,aa_,bb_,cc_,nn_,fi_,fo_,m_,.false.,u1_lo=ulo_trial,u1_lo_old=ulo_old,bdf_hist=hist)
            c_=max(c_,abs(m_))
            if(pass_==1)then
              d1=(rp-rm)/(2*h_);h_=0.5_wp*h_
            else
              d2=(rp-rm)/(2*h_);h_=2.0_wp*h_
            endif
          enddo
          dd=(4.0_wp*d2-d1)/3.0_wp
          asm=0;ref=0;er=0
          asm(:,0)=b(:,k_,l_);ref(:,0)=dd(:,l_);er(:,0)=abs(d2(:,l_)-d1(:,l_))/3.0_wp
          if(l_>1)then
            asm(:,-1)=c(:,k_,l_-1);ref(:,-1)=dd(:,l_-1);er(:,-1)=abs(d2(:,l_-1)-d1(:,l_-1))/3.0_wp
          endif
          if(l_<n)then
            asm(:,1)=a(:,k_,l_+1);ref(:,1)=dd(:,l_+1);er(:,1)=abs(d2(:,l_+1)-d1(:,l_+1))/3.0_wp
          endif
          if(allocated(a2))then
            if(l_>2)then
              asm(:,-2)=c2(:,k_,l_-2);ref(:,-2)=dd(:,l_-2);er(:,-2)=abs(d2(:,l_-2)-d1(:,l_-2))/3.0_wp
            endif
            if(l_<n-1)then
              asm(:,2)=a2(:,k_,l_+2);ref(:,2)=dd(:,l_+2);er(:,2)=abs(d2(:,l_+2)-d1(:,l_+2))/3.0_wp
            endif
          endif
          mxa=maxval(abs(asm));mxd=maxval(abs(asm-ref));mxe=maxval(er)
          den_=max(maxval(abs(ref)),mxa,tiny(1.0_wp))
          mxr=mxd/den_
          nonloc=0.0_wp
          do m_=1,n
            if(abs(m_-l_)>merge(2,1,allocated(a2)))nonloc=max(nonloc,maxval(abs(dd(:,m_))))
          enddo
          write(ua_,'(i0,",",es24.16,3(",",i0),7(",",es16.8),",",i0)')step+1,(tcur+dt)*this%cfg%omega_t,j_-lo+1,k_,kind_,trial(j_,k_),h_, &
            mxa,mxd,mxr,mxe,nonloc,c_
        enddo
      enddo
      close(ua_)
      ! the audit assemblies overwrote the write-only diagnostics of the face solves: redo the accepted one
      call this%assemble(trial,old,dte,r,a,b,c,norm,fin,fout,code,.true.,base_mass_flux,u1_lo=ulo_trial,u1_lo_old=ulo_old,bdf_hist=hist)
    end subroutine
    subroutine bdf2_history_ok(ok)
      !! Round 21: sufficient condition of a positive BDF2 solution with the donor-bounded gas flux.
      !! Rewriting the residual, a0 Q^{n+1} + dt_eff (outflows) = (1+g) Q^n - g Q^{n-1} + dt_eff (inflows),
      !! g = r^2/(1+2r): with the history term h >= 0 the M-matrix argument of the backward-Euler step
      !! applies with h in place of Q^n. A cell whose two history values are exactly zero (liquid cell of
      !! a tracked front, U2 = 0) has h = 0 and keeps U2 = 0. The first failing cell is logged.
      logical,intent(out)::ok
      integer::i_,k_
      real(wp)::r_,g_,h_
      ok=.true.;r_=dt/dt_prev;g_=r_*r_/(1.0_wp+2.0_wp*r_)
      do i_=lo,hi
        do k_=1,2
          if(old(i_,k_)==0.0_wp.and.old2(i_,k_)==0.0_wp)cycle
          h_=(1.0_wp+g_)*old(i_,k_)-g_*old2(i_,k_)
          if(.not.(h_>0.0_wp))then
            ok=.false.
            write(unithist,'(i0,3(",",es24.16),2(",",i0),3(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,dt*this%cfg%omega_t, &
              r_,i_-lo+1,k_,old(i_,k_)*this%cfg%omega_rho,old2(i_,k_)*this%cfg%omega_rho,h_*this%cfg%omega_rho
            return
          endif
        enddo
      enddo
    end subroutine
    subroutine initial_residual_report()
      !! Round 21 (MUSCL): steady residual of the initial state, L(U0) per cell, with the MUSCL operator and
      !! with the first-order operator, written to initial_residual.csv (diagnostic only; no state changed).
      real(wp),allocatable::r1(:,:),r2(:,:),aa_(:,:,:),bb_(:,:,:),cc_(:,:,:)
      real(wp)::nn_,fi_(3),fo_(3)
      integer::u_,c1_,c2_,j_
      allocate(r1(3,n),r2(3,n),aa_(3,3,n),bb_(3,3,n),cc_(3,3,n))
      call this%prepare_dissipation(U,c1_)
      call this%assemble(U,U,1.0_wp,r2,aa_,bb_,cc_,nn_,fi_,fo_,c2_,.false.,u1_lo=ulo,u1_lo_old=ulo)
      muscl_on=.false.
      call this%assemble(U,U,1.0_wp,r1,aa_,bb_,cc_,nn_,fi_,fo_,c1_,.false.,u1_lo=ulo,u1_lo_old=ulo)
      muscl_on=.true.
      open(newunit=u_,file=trim(this%cfg%out_dir)//'/initial_residual.csv',status='replace')
      write(u_,'(a)')'cell,s_m,theta_rad,L1_first_order,L2_first_order,L3_first_order,L1_muscl,L2_muscl,L3_muscl,status_fo,status_muscl'
      do j_=lo,hi
        write(u_,'(i0,8(",",es24.16),2(",",i0))')j_-lo+1,vns(j_)*this%cfg%Lr,thetav(j_),r1(:,j_-lo+1),r2(:,j_-lo+1),c1_,c2_
      enddo
      close(u_)
    end subroutine
    subroutine gb_pre()
      !! Round 20: quantities of the independent global balance at the CONVERGED state of the step,
      !! with the front state that the step used (before any bookkeeping): inventories, sources
      !! evaluated cell by cell with the dispatch of assemble, boundary fluxes and junction fluxes of
      !! the accepting assembly. Nothing here is taken from the residual vector.
      integer::i_,tk_,cd_
      real(wp)::v_(6),f_(3),s_(3),fj_(3,3),sj_(3,3),us_(3),ul_(3),ph_,sf_,lo1_,grav_
      gb_code=0;gb_src=0;gb_grav=0;gb_inv0=0;gb_inv1=0;lo1_=0
      grav_=this%cfg%G*this%cfg%Lr/this%cfg%omega_u**2
      do i_=lo,hi
        if(allocated(ulo))lo1_=ulo_trial(i_)
        tk_=0
        if(i_==front_cell)tk_=1
        if(i_==head_cell)tk_=3
        if(tk_==1)then
          call front_cell_eval(this,trial(i_,:),thetav(i_),front_alpha_s,us_,ul_,ph_,sf_,s_,cd_,lo1_,front_two_phase_closure())
        else if(tk_==3)then
          call front_cell_eval(this,trial(i_,:),thetav(i_),head_alpha,us_,ul_,ph_,sf_,s_,cd_,lo1_,this%cfg%closure_riser,head_pref)
        else
          call this%point_state(trial(i_,:),thetav(i_),v_,f_,s_,fj_,sj_,cd_,.false.,cell_closure(this,thetav(i_),i_),u1_lo=lo1_)
        endif
        if(cd_/=0)gb_code=max(gb_code,abs(cd_))
        gb_src=gb_src+this%cfg%cell_width(i_)*s_
        gb_grav=gb_grav-this%cfg%cell_width(i_)*(trial(i_,1)+trial(i_,2))*grav_*sin(thetav(i_))
        gb_inv0=gb_inv0+this%cfg%cell_width(i_)*old(i_,:);gb_inv1=gb_inv1+this%cfg%cell_width(i_)*trial(i_,:)
        if(allocated(ulo))then
          gb_inv0(1)=gb_inv0(1)+this%cfg%cell_width(i_)*ulo_old(i_);gb_inv1(1)=gb_inv1(1)+this%cfg%cell_width(i_)*ulo_trial(i_)
        endif
      enddo
      gb_fin=fin;gb_fout=fout;gb_dt=dte
      gb_jump(1:2)=base_mass_flux(:,2)-base_mass_flux(:,1);gb_jump(3)=asm_junction_f3(2)-asm_junction_f3(1)
      if(.not.all(ieee_is_finite(gb_jump)))gb_jump=0
      gb_res=gb_inv1-gb_inv0-gb_dt*(gb_fin-gb_fout+gb_src+gb_jump)
      if(use_hist.and.allocated(hist))then
        ! BDF2: the step balance is  Q^{n+1} - Q^n - g(Q^n - Q^{n-1}) = dt_eff (fluxes + sources)
        do i_=lo,hi
          gb_res=gb_res-this%cfg%cell_width(i_)*hist(i_,:)
        enddo
      endif
    end subroutine
    subroutine gb_post()
      !! inventories after the front bookkeeping (remap, change of topology, exit) and the row
      integer::i_
      real(wp)::sc_(3),den_,fric_
      gb_inv2=0
      do i_=lo,hi
        gb_inv2=gb_inv2+this%cfg%cell_width(i_)*U(i_,:)
        if(allocated(ulo))gb_inv2(1)=gb_inv2(1)+this%cfg%cell_width(i_)*ulo(i_)
      enddo
      sc_(1:2)=mass_scale;sc_(3)=mass_scale*this%cfg%omega_u
      gb_cum=gb_cum+gb_res
      fric_=gb_src(3)-gb_grav
      den_=abs(gb_inv1(3)-gb_inv0(3))+gb_dt*(abs(gb_fin(3))+abs(gb_fout(3))+abs(gb_grav)+abs(fric_))
      write(unitgb,'(i0,2(",",es24.16),3(",",i0),31(",",es24.16))')step+1,(tcur+dt)*this%cfg%omega_t,dt*this%cfg%omega_t, &
        front_event,head_event,gb_code, &
        gb_inv0(1)*sc_(1),gb_inv1(1)*sc_(1),gb_inv2(1)*sc_(1),gb_dt*gb_fin(1)*sc_(1),gb_dt*gb_fout(1)*sc_(1),gb_dt*gb_jump(1)*sc_(1), &
        gb_res(1)*sc_(1),gb_cum(1)*sc_(1),(gb_inv2(1)-gb_inv1(1))*sc_(1), &
        gb_inv0(2)*sc_(2),gb_inv1(2)*sc_(2),gb_inv2(2)*sc_(2),gb_dt*gb_fin(2)*sc_(2),gb_dt*gb_fout(2)*sc_(2),gb_dt*gb_jump(2)*sc_(2), &
        gb_res(2)*sc_(2),gb_cum(2)*sc_(2),(gb_inv2(2)-gb_inv1(2))*sc_(2), &
        gb_inv0(3)*sc_(3),gb_inv1(3)*sc_(3),gb_inv2(3)*sc_(3),gb_dt*gb_fin(3)*sc_(3),gb_dt*gb_fout(3)*sc_(3),gb_dt*gb_grav*sc_(3), &
        gb_dt*fric_*sc_(3),gb_dt*gb_jump(3)*sc_(3),gb_res(3)*sc_(3),gb_cum(3)*sc_(3),(gb_inv2(3)-gb_inv1(3))*sc_(3),abs(gb_res(3))/max(den_,tiny(1.0_wp))
    end subroutine
    subroutine restart_signature(sig,isg,rsg)
      !! what a restart file must agree with: mesh, closures, option set and scales
      character(len=32),intent(out)::sig(15)
      integer,intent(out)::isg(5)
      real(wp),intent(out)::rsg(5)

      sig(1)=this%cfg%time_scheme
      sig(2)=this%cfg%junction_front
      sig(3)=this%cfg%riser_front
      sig(4)=this%cfg%front_momentum_jump
      sig(5)=this%cfg%gas_flux_positivity
      sig(6)=this%cfg%newton_gas_update
      sig(7)=this%cfg%boundary_jacobian_u2
      sig(8)=this%cfg%junction_seal_ijac_u2
      sig(9)=this%cfg%u1_storage
      sig(10)=this%cfg%dissipation_mode
      sig(11)=this%cfg%junction_model
      sig(12)=this%cfg%junction_seal
      sig(13)=this%cfg%gas_eos
      sig(14)=this%cfg%newton_globalization
      sig(15)=this%cfg%newton_jacobian
      ! round 22: riser_head_exit, eigen_gas_row and riser_head_dissolve do not change the state or its format and
      ! may be switched at a restart (bitwise continuation only when unchanged)
      isg=[size(U,1),this%cfg%num_dummy_cells,this%cfg%N_pipe,this%cfg%closure_pipe,this%cfg%closure_riser]
      rsg=[this%cfg%omega_t,this%cfg%omega_u,this%cfg%omega_rho,this%cfg%omega_P,this%cfg%tol_res]
    end subroutine
    function restart_hash() result(h)
      !! rolling checksum (mod 2^31-1) of the conservative state, the DELTA words and the front state
      integer(int64)::h
      integer(int32),allocatable::w(:)
      integer::q
      w=transfer(U,[0_int32])
      if(allocated(ulo))w=[w,transfer(ulo,[0_int32])]
      w=[w,transfer([tcur,dt,front_offset,front_alpha_s,front_pref,head_alpha,head_pref,head_offset],[0_int32]),front_cell,head_cell,step]
      h=7_int64
      do q=1,size(w)
        h=mod(h*31_int64+iand(int(w(q),int64),4294967295_int64),2147483647_int64)
      enddo
    end function
    subroutine restart_write_file()
      !! Round 20: complete state of the accepted step (unformatted stream, exact bits), written to
      !! restart.next and renamed (atomic). Derived data (lagged dissipation of the next step, face
      !! states) are rebuilt; warm-start arrays are stored because they are not derived from U.
      integer::un,rs
      integer(int64)::hfile
      character(len=32)::sig(15)
      integer::isg(5)
      real(wp)::rsg(5)
      character(len=600)::fn
      call restart_signature(sig,isg,rsg)
      fn=trim(this%cfg%out_dir)//'/restart.next'
      open(newunit=un,file=trim(fn),access='stream',form='unformatted',status='replace')
      if(bendiksen_variant_active())then
        ! round 27.2: format 4 = format 3 + the record of the riser drift relation (written only with a variant)
        write(un)'PRIMSFRS',4,isg,rsg,sig
        write(un)closure_record()
      else
        write(un)'PRIMSFRS',3,isg,rsg,sig
      endif
      write(un)this%cfg%cell_width,thetav
      write(un) &

        tcur,dt,in_sum,out_sum,inventory0,next_output,next_field,next_checkpoint_s,base_sum,base_abs,in_abs, &
          out_abs,mass0,mass_previous,mass_residual_sum,accepted_in,accepted_out,accepted_base,front_offset, &
          front_alpha_s,front_last,front_pref,front_xmax,head_alpha,head_pref,head_offset,head_alpha_last, &
          junction_rstar_last,junction_config_last,junction_seal_front,junction_seal_inner_last, &
          junction_seal_wave_last,junction_seal_lax_last,junction_seal_res_fail,gaspos_run_min,gaspos_dflux, &
          diag_gaspos_mass,diag_rh_max,diag_remap_max,diag_remap_sum,diag_mass_max,diag_mom_max, &
          diag_last_seal,diag_last_period,diag_gas_relres,diag_gas_absres_max,diag_gas_absres_sum, &
          diag_gas_min,diag_mompre_max,diag_mompre_summax,diag_bin_rel,diag_bin_abs,diag_remap_defect, &
          riser_diag,dt_prev,inc_in,inc_out,inc_base,cfg_now,cfg_prev
      write(un) &
        step,rej,front_cell,head_cell,front_formed,front_cross_up,front_cross_down,front_vanished, &
          front_lax_bad,front_steps,riser_counts,gaspos_steps,diag_remaps,diag_head_fallbacks,diag_bin_n, &
          jacobian_evaluations,residual_evaluations,linear_solves,backtrack_trials,newton_iterations, &
          prepare_calls,regime_updates_total,regime_inconsistent_steps,regime_changes_total
      write(un) &
        diag_gaspos_faces,diag_exp_updates,boundary_forward_total,junction_h4_expand_count, &
          junction_face_solves,junction_face_ijac,junction_seal_res_calls
      write(un)have_hist,have_cfg,retry_be
      write(un)U
      write(un)allocated(ulo)
      if(allocated(ulo))write(un)ulo
      write(un)allocated(this%ul_prev),allocated(this%lagged_dissipation),allocated(dyn_closure),allocated(old2)
      if(allocated(this%ul_prev))write(un)size(this%ul_prev),this%ul_prev,this%ug_prev,this%idx_prev
      if(allocated(this%lagged_dissipation))write(un)shape(this%lagged_dissipation),this%lagged_dissipation
      if(allocated(dyn_closure))write(un)size(dyn_closure),dyn_closure
      ! format 3: BDF2 history (previous accepted state, its DELTA words, reason and counters)
      if(allocated(old2))then
        write(un)old2
        write(un)allocated(ulo_old2)
        if(allocated(ulo_old2))write(un)ulo_old2
        write(un)bdf_reason,bdf2_steps,bdf2_be_steps,bdf2_event_restarts,bdf2_dissipation_fallbacks, &
          bdf2_positivity_restarts,bdf2_failure_restarts
      endif
      ! round 24 (lumped equipment only): states n, n-1, accepted pressures, coupled-balance accumulators, coefficients
      if(equip_on)write(un)'EQUIPv01',sep_Mg,sep_Ml,sep_Mg1,sep_Ml1,sep_p,feed_M,feed_M1,feed_p,eqb_inc,eqb_cum, &
        eqb_S0,eqb_max,eq_Cs,eq_Cf
      ! round 25 (separator_model='CRANFIELD' only): S104/S101 and controller states n, n-1 and coefficients
      if(equip_on.and.cran_on)write(un)'CRANv001',cran_x,cran_x1,cran_coef
      close(un)
      hfile=file_hash(trim(fn),-1)
      open(newunit=un,file=trim(fn),access='stream',form='unformatted',status='old',position='append')
      write(un)hfile,'ENDPRIMS'
      close(un)
      rs=checkpoint_rename(trim(fn)//c_null_char,trim(this%cfg%out_dir)//'/restart.dat'//c_null_char)
      if(rs/=0)error stop 'Restart atomic rename failed (I/O, not physical failure)'
      if(trim(this%cfg%restart_write)=='ALL')then
        ! a second, independent atomic write under the step name
        write(fn,'(a,i0,a)')trim(this%cfg%out_dir)//'/restart_step',step,'.next'
        call restart_copy(trim(this%cfg%out_dir)//'/restart.dat',trim(fn))
        rs=checkpoint_rename(trim(fn)//c_null_char,fn(1:len_trim(fn)-5)//'.dat'//c_null_char)
        if(rs/=0)error stop 'Restart atomic rename failed (I/O, not physical failure)'
      endif
    end subroutine
    function file_hash(path,nbytes) result(h)
      !! rolling checksum (mod 2^31-1) of the first nbytes bytes of a file (all of it when nbytes < 0)
      character(len=*),intent(in)::path
      integer,intent(in)::nbytes
      integer(int64)::h
      character(len=1),allocatable::buf(:)
      integer::q,nb,uq
      inquire(file=path,size=nb)
      if(nbytes>=0)nb=min(nb,nbytes)
      allocate(buf(max(nb,0)))
      open(newunit=uq,file=path,access='stream',form='unformatted',status='old',action='read')
      if(nb>0)read(uq)buf
      close(uq)
      h=7_int64
      do q=1,nb
        h=mod(h*31_int64+int(ichar(buf(q)),int64),2147483647_int64)
      enddo
    end function
    subroutine restart_copy(src,dst)
      character(len=*),intent(in)::src,dst
      integer::u1,u2,sz
      character(len=1),allocatable::buf(:)
      inquire(file=src,size=sz)
      allocate(buf(sz))
      open(newunit=u1,file=src,access='stream',form='unformatted',status='old',action='read')
      read(u1)buf;close(u1)
      open(newunit=u2,file=dst,access='stream',form='unformatted',status='replace')
      write(u2)buf;close(u2)
    end subroutine
    subroutine restart_read()
      !! Continue from a restart file. Anything that does not agree with this run is refused.
      integer::un,ios,q,sz,shp(3),ver
      character(len=8)::magic,tail
      character(len=32)::sig(15),sig0(15)
      character(len=512)::cs0,csrun
      integer::isg(5),isg0(5)
      real(wp)::rsg(5),rsg0(5)
      real(wp),allocatable::cw(:),th(:)
      logical::f1,f2,f3,f4
      integer(int64)::h0,hfile
      call restart_signature(sig,isg,rsg)
      open(newunit=un,file=trim(this%cfg%restart_file),access='stream',form='unformatted',status='old',action='read',iostat=ios)
      if(ios/=0)error stop 'restart_file cannot be opened'
      read(un,iostat=ios)magic,ver
      if(ios/=0.or.magic/='PRIMSFRS')error stop 'restart_file: not a PRIMS-F restart file'
      if(ver<1.or.ver>4)error stop 'restart_file: unsupported format version'
      read(un,iostat=ios)isg0,rsg0,sig0
      if(ios/=0)error stop 'restart_file: truncated header'
      ! round 27.2: riser drift relation of the file (format 4) against this run. A format <= 3 file carries no record:
      ! it is accepted by the legacy Bendiksen family (as before) and refused by a variant unless the replay is declared.
      cs0='';csrun=''
      if(ver>=4)read(un,iostat=ios)cs0
      if(ios/=0)error stop 'restart_file: truncated closure record'
      if(bendiksen_variant_active())csrun=closure_record()
      if(cs0/=csrun)then
        if(trim(this%cfg%restart_closure_change)/='REPLAY')then
          write(*,'(4a)')'restart_file closure: file=[',trim(cs0),'] run=',trim(csrun)
          error stop 'restart_file: the state was generated with another riser closure (or without a closure record); '// &
            'set restart_closure_change=REPLAY for a replay with constitutive change'
        endif
        closure_replay=.true.
        write(*,'(5a)')'[RESTART] REPLAY with constitutive change: file closure [',trim(cs0),'] run closure [', &
          trim(csrun),'] (warm starts and BDF2 history discarded; not a continuous physical trajectory)'
      endif
      if(any(isg0/=isg))then
        write(*,'(a,5(1x,i0),a,5(1x,i0))')'restart_file mesh/closures',isg0,' run',isg
        error stop 'restart_file: number of cells, ghost cells, pipe cells or closures differ from this run'
      endif
      if(any(rsg0/=rsg))error stop 'restart_file: scales or tol_res differ from this run'
      do q=1,size(sig)
        if(sig0(q)/=sig(q))then
          ! Round 21: a backward-Euler state may start a BDF2 run (the first step is backward Euler);
          ! a BDF2 state never continues as backward Euler (its history would be dropped)
          if(q==1.and.trim(sig0(1))=='BE'.and.trim(sig(1))=='BDF2')then
            write(*,'(a)')'[RESTART] backward-Euler state continued with BDF2 (first step backward Euler)'
            cycle
          endif
          write(*,'(a,i0,4a)')'restart_file option ',q,': file=',trim(sig0(q)),' run=',trim(sig(q))
          error stop 'restart_file: option set differs from this run'
        endif
      enddo
      allocate(cw(size(this%cfg%cell_width)),th(size(thetav)))
      read(un,iostat=ios)cw,th
      if(ios/=0)error stop 'restart_file: truncated geometry'
      if(any(cw/=this%cfg%cell_width).or.any(th/=thetav))error stop 'restart_file: geometry differs from this run'
      read(un,iostat=ios) &

        tcur,dt,in_sum,out_sum,inventory0,next_output,next_field,next_checkpoint_s,base_sum,base_abs,in_abs, &
          out_abs,mass0,mass_previous,mass_residual_sum,accepted_in,accepted_out,accepted_base,front_offset, &
          front_alpha_s,front_last,front_pref,front_xmax,head_alpha,head_pref,head_offset,head_alpha_last, &
          junction_rstar_last,junction_config_last,junction_seal_front,junction_seal_inner_last, &
          junction_seal_wave_last,junction_seal_lax_last,junction_seal_res_fail,gaspos_run_min,gaspos_dflux, &
          diag_gaspos_mass,diag_rh_max,diag_remap_max,diag_remap_sum,diag_mass_max,diag_mom_max, &
          diag_last_seal,diag_last_period,diag_gas_relres,diag_gas_absres_max,diag_gas_absres_sum, &
          diag_gas_min,diag_mompre_max,diag_mompre_summax,diag_bin_rel,diag_bin_abs,diag_remap_defect, &
          riser_diag,dt_prev,inc_in,inc_out,inc_base,cfg_now,cfg_prev
      if(ios/=0)error stop 'restart_file: truncated record (reals)'
      read(un,iostat=ios) &
        step,rej,front_cell,head_cell,front_formed,front_cross_up,front_cross_down,front_vanished, &
          front_lax_bad,front_steps,riser_counts,gaspos_steps,diag_remaps,diag_head_fallbacks,diag_bin_n, &
          jacobian_evaluations,residual_evaluations,linear_solves,backtrack_trials,newton_iterations, &
          prepare_calls,regime_updates_total,regime_inconsistent_steps,regime_changes_total
      if(ios/=0)error stop 'restart_file: truncated record (integers)'
      read(un,iostat=ios) &
        diag_gaspos_faces,diag_exp_updates,boundary_forward_total,junction_h4_expand_count, &
          junction_face_solves,junction_face_ijac,junction_seal_res_calls
      if(ios/=0)error stop 'restart_file: truncated record (counters)'
      read(un,iostat=ios)have_hist,have_cfg,retry_be
      if(ios/=0)error stop 'restart_file: truncated record (flags)'
      if(closure_replay)have_hist=.false.
      read(un,iostat=ios)U
      if(ios/=0)error stop 'restart_file: truncated state'
      read(un,iostat=ios)f1
      if(ios/=0)error stop 'restart_file: truncated record'
      if(f1.neqv.allocated(ulo))error stop 'restart_file: DELTA storage differs from this run'
      if(f1)read(un,iostat=ios)ulo
      if(ios/=0)error stop 'restart_file: truncated DELTA words'
      read(un,iostat=ios)f1,f2,f3,f4
      if(ios/=0)error stop 'restart_file: truncated record'
      if(f4.and.ver<3)error stop 'restart_file: BDF2 history in a format older than 3'
      if(f4.and..not.allocated(old2))error stop 'restart_file: BDF2 history present but this run is not BDF2'
      if(f1)then
        read(un,iostat=ios)sz
        if(ios/=0)error stop 'restart_file: truncated record'
        if(allocated(this%ul_prev))deallocate(this%ul_prev,this%ug_prev,this%idx_prev)
        allocate(this%ul_prev(sz),this%ug_prev(sz),this%idx_prev(sz))
        read(un,iostat=ios)this%ul_prev,this%ug_prev,this%idx_prev
        if(ios/=0)error stop 'restart_file: truncated warm-start arrays'
        if(closure_replay)then
          ! the recovered velocities of the file belong to the other closure: recover them with this one
          this%ul_prev=0.0_wp;this%ug_prev=0.0_wp;this%idx_prev=0
          call this%update_prev_arrays(U,thetav)
        endif
      endif
      if(f2)then
        read(un,iostat=ios)shp
        if(ios/=0)error stop 'restart_file: truncated record'
        if(allocated(this%lagged_dissipation))deallocate(this%lagged_dissipation)
        allocate(this%lagged_dissipation(shp(1),shp(2),shp(3)))
        read(un,iostat=ios)this%lagged_dissipation
        if(ios/=0)error stop 'restart_file: truncated dissipation'
      endif
      if(f3)then
        read(un,iostat=ios)sz
        if(ios/=0)error stop 'restart_file: truncated record'
        if(.not.allocated(dyn_closure))error stop 'restart_file: dynamic closures present but not active in this run'
        if(sz/=size(dyn_closure))error stop 'restart_file: dynamic closure size differs'
        read(un,iostat=ios)dyn_closure
        if(ios/=0)error stop 'restart_file: truncated dynamic closures'
      endif
      if(f4)then
        read(un,iostat=ios)old2
        if(ios/=0)error stop 'restart_file: truncated BDF2 history'
        read(un,iostat=ios)f1
        if(ios/=0)error stop 'restart_file: truncated BDF2 history'
        if(f1.neqv.allocated(ulo_old2))error stop 'restart_file: DELTA storage of the BDF2 history differs'
        if(f1)read(un,iostat=ios)ulo_old2
        if(ios/=0)error stop 'restart_file: truncated BDF2 history'
        read(un,iostat=ios)bdf_reason,bdf2_steps,bdf2_be_steps,bdf2_event_restarts,bdf2_dissipation_fallbacks, &
          bdf2_positivity_restarts,bdf2_failure_restarts
        if(ios/=0)error stop 'restart_file: truncated BDF2 counters'
      endif
      if(equip_on)then
        ! round 24: equipment block present when more than the 16-byte tail remains
        block
          integer::pos_
          character(len=8)::tag_
          real(wp)::cs_,cf_
          inquire(unit=un,pos=pos_);inquire(file=trim(this%cfg%restart_file),size=sz)
          if(sz-pos_+1>16)then
            read(un,iostat=ios)tag_,sep_Mg,sep_Ml,sep_Mg1,sep_Ml1,sep_p,feed_M,feed_M1,feed_p,eqb_inc,eqb_cum, &
              eqb_S0,eqb_max,cs_,cf_
            if(ios/=0.or.tag_/='EQUIPv01')error stop 'restart_file: truncated lumped-equipment state'
            if(cs_/=eq_Cs.or.cf_/=eq_Cf)error stop 'restart_file: lumped-equipment parameters differ from this run'
            eq_restored=.true.;sep_p_try=sep_p/this%cfg%omega_P
            acc_sep(1:3)=[sep_p,sep_Mg,sep_Ml];acc_feed(1:2)=[feed_p,feed_M]
            if(cran_on)then
              block
                real(wp)::cx_(size(cran_x)),cx1_(size(cran_x)),cc_(size(cran_coef))
                read(un,iostat=ios)tag_,cx_,cx1_,cc_
                if(ios/=0.or.tag_/='CRANv001')error stop 'restart_file: S104/S101 state missing (file of another separator model)'
                if(any(cc_/=cran_coef))error stop 'restart_file: S104/S101 parameters differ from this run'
                cran_x=cx_;cran_x1=cx1_
              end block
            endif
          endif
        end block
      endif
      read(un,iostat=ios)h0,tail
      if(ios/=0.or.tail/='ENDPRIMS')error stop 'restart_file: truncated (end marker missing)'
      close(un)
      inquire(file=trim(this%cfg%restart_file),size=sz)
      hfile=file_hash(trim(this%cfg%restart_file),sz-16)
      if(h0/=hfile)then
        ! version 1 written by the first binary of round 20: checksum of the state only
        if(ver/=1.or.h0/=restart_hash())error stop 'restart_file: integrity check failed (checksum)'
        write(*,'(a)')'[RESTART] version-1 file with the checksum of the state only (accepted)'
      endif
      write(*,'(a,i0,a,es24.16,a)')'[RESTART] continuing after step ',step,' at t = ',tcur*this%cfg%omega_t,' s'
    end subroutine

    subroutine mass_inventory(state,mass)
      real(wp),intent(in)::state(:,:)
      real(wp),intent(out)::mass(2,3)
      integer::phase
      do phase=1,2
        mass(phase,1)=sum(state(lo:hi,phase)*this%cfg%cell_width(lo:hi))*mass_scale
        mass(phase,2)=sum(state(lo:ib,phase)*this%cfg%cell_width(lo:ib))*mass_scale
        mass(phase,3)=sum(state(ib+1:hi,phase)*this%cfg%cell_width(ib+1:hi))*mass_scale
      enddo
    end subroutine
    subroutine capture_mass_residual(residual)
      real(wp),intent(in)::residual(:,:)
      integer::phase,np,ic,kb
      real(wp)::ab,u2si,mp(2)
      real(wp),parameter::edges(7)=[1e-4_wp,1e-7_wp,1e-10_wp,1e-13_wp,1e-16_wp,1e-20_wp,1e-30_wp]
      np=this%cfg%N_pipe
      ! Round 19c (diagnostic only): momentum residual of the converged assembly, summed over the
      ! pipe and over the riser (Pa), with the reconstruction that the step actually used.
      mp(1)=sum(residual(3,1:np)*this%cfg%cell_width(lo:ib))
      mp(2)=sum(residual(3,np+1:n)*this%cfg%cell_width(ib+1:hi))
      mp=mp/dte*this%cfg%omega_rho*this%cfg%omega_u**2
      diag_mompre_max=max(diag_mompre_max,abs(mp));diag_mompre_summax=max(diag_mompre_summax,abs(mp(1)+mp(2)))
      ! local gas residual by level of gas content of the cell (kg/m3)
      do ic=lo,hi
        if(.not.(trial(ic,2)>0.0_wp))cycle
        u2si=trial(ic,2)*this%cfg%omega_rho
        kb=1+count(u2si<edges)
        diag_bin_n(kb)=diag_bin_n(kb)+1
        diag_bin_rel(kb)=max(diag_bin_rel(kb),abs(residual(2,ic-lo+1))/trial(ic,2))
        diag_bin_abs(kb)=max(diag_bin_abs(kb),abs(residual(2,ic-lo+1))*this%cfg%cell_width(ic)*mass_scale)
      enddo
      ! Round 19 (diagnostic only): local gas balance of the cells with evanescent gas at the state
      ! that met tol_res. The convergence norm scales the gas residual with max(U2,1e-7); here it is
      ! measured against the gas content of the cell itself and as an absolute gas mass.
      ab=0.0_wp
      do ic=lo,hi
        if(trial(ic,2)>0.0_wp)diag_gas_min=min(diag_gas_min,trial(ic,2))
        if(trial(ic,2)>0.0_wp.and.trial(ic,2)<1e-7_wp)then
          diag_gas_relres=max(diag_gas_relres,abs(residual(2,ic-lo+1))/trial(ic,2))
          ab=ab+abs(residual(2,ic-lo+1))*this%cfg%cell_width(ic)*mass_scale
        endif
      enddo
      diag_gas_absres_max=max(diag_gas_absres_max,ab);diag_gas_absres_sum=diag_gas_absres_sum+ab
      ! Preserve the residual of the assembly that actually met tol_res.
      ! This is a signed defect in kg, not a corrected conservation balance.
      do phase=1,2
        mass_residual(phase,1)=sum(residual(phase,:)*this%cfg%cell_width(lo:hi))*mass_scale
        mass_residual(phase,2)=sum(residual(phase,1:np)*this%cfg%cell_width(lo:ib))*mass_scale
        mass_residual(phase,3)=sum(residual(phase,np+1:n)*this%cfg%cell_width(ib+1:hi))*mass_scale
      enddo
    end subroutine
    subroutine write_momentum_ledger(dtn)
      !! one row per accepted step; dtn nondimensional. Recomputes the residual at the
      !! accepted state (deterministic: identical fluxes) and the junction face.
      real(wp),intent(in)::dtn
      real(wp)::rr(3,size(r,2)),aa(3,3,size(r,2)),bb(3,3,size(r,2)),cc(3,3,size(r,2)),nn,fi_(3),fo_(3)
      real(wp)::v(6),f(3),s3(3),a3(3,3),d3(3,3),fm_(3),fp_(3),ip(2),gs(2),fs(2),rs(2),rhom,grav,lsc,fsc,isc
      integer::i,k,c1,c2,code_,jn
      call this%assemble(U,old,dte,rr,aa,bb,cc,nn,fi_,fo_,c1,.false.,bdf_hist=hist)
      jn=lo+this%cfg%N_pipe-1
      fm_=ieee_value(0.0_wp,ieee_quiet_nan);fp_=fm_;c2=0
      if(this%cfg%N_pipe>0.and.jn<hi)then
        if(allocated(this%lagged_dissipation))then
          call front_face_states(this,U,jn,dga,dgb,dgf,dgc)
          call this%face_pair(dga,dgb,thetav(jn),thetav(jn+1),fm_,fp_,c2, &
            dissipation_matrix=this%lagged_dissipation(:,:,jn),left_cell=jn,force_ids=dgf)
        else
          call front_face_states(this,U,jn,dga,dgb,dgf,dgc)
          call this%face_pair(dga,dgb,thetav(jn),thetav(jn+1),fm_,fp_,c2,left_cell=jn,force_ids=dgf)
        endif
      endif
      ip=0;gs=0;fs=0;rs=0
      grav=this%cfg%G*this%cfg%Lr/this%cfg%omega_u**2
      do i=lo,hi
        k=merge(1,2,i<=jn)
        call this%point_state(U(i,:),thetav(i),v,f,s3,a3,d3,code_,.false.,cell_closure(this,thetav(i),i))
        if(code_/=0)c1=max(c1,10000+code_)
        rhom=U(i,1)+U(i,2)
        ip(k)=ip(k)+this%cfg%cell_width(i)*U(i,3)
        gs(k)=gs(k)+this%cfg%cell_width(i)*(-rhom*grav*sin(thetav(i)))
        fs(k)=fs(k)+this%cfg%cell_width(i)*(s3(3)+rhom*grav*sin(thetav(i)))
        rs(k)=rs(k)+this%cfg%cell_width(i)*rr(3,i-lo+1)/dte
      enddo
      lsc=this%cfg%Lr;fsc=this%cfg%omega_rho*this%cfg%omega_u**2;isc=this%cfg%omega_rho*this%cfg%omega_u*lsc
      diag_mom_max=max(diag_mom_max,maxval(abs(rs))*fsc)
      write(unitmom,'(i0,14(",",es24.16),",",i0)') step,tcur*this%cfg%omega_t,dtn*this%cfg%omega_t,ip*isc, &
        fi_(3)*fsc,fo_(3)*fsc,fm_(3)*fsc,fp_(3)*fsc,gs(1)*fsc,fs(1)*fsc,gs(2)*fsc,fs(2)*fsc,rs*fsc,max(c1,c2)
    end subroutine
    subroutine write_mass_record(dts,residual_norm,flux_status)
      real(wp),intent(in)::dts,residual_norm
      integer,intent(in)::flux_status
      real(wp)::mass(2,3),error(2,3)
      call mass_inventory(U,mass)
      error(:,1)=mass(:,1)-mass0(:,1)-in_sum+out_sum
      diag_mass_max=max(diag_mass_max,abs(error(:,1)))
      error(:,2)=mass(:,2)-mass0(:,2)-in_sum+base_sum(:,1)
      error(:,3)=mass(:,3)-mass0(:,3)-base_sum(:,2)+out_sum
      write(unitmass,'(i0,3(",",es24.16),",",i0,",",*(es24.16,:,","))') &
        step,tcur*this%cfg%omega_t,dts,residual_norm,flux_status,mass, &
        accepted_in*massflow_scale,accepted_out*massflow_scale,accepted_base*massflow_scale, &
        in_sum,out_sum,base_sum,in_abs,out_abs,base_abs,error,step_balance,mass_residual,mass_residual_sum
    end subroutine
    subroutine write_picard_trace()
      integer::ic,kc,imax,kmax,ftop,nchg,pcode
      real(wp)::sc(3),rmax,rel,reltop,val,probe(5,2),pfm(3),pfp(3)
      rmax=-1;imax=0;kmax=0
      do ic=lo,hi
        sc=[max(old(ic,1),1e-3_wp),max(old(ic,2),1e-7_wp),max(abs(old(ic,3)),1.0_wp)]
        do kc=1,3
          val=abs(r(kc,ic-lo+1))/sc(kc)
          if(val>rmax)then
            rmax=val;imax=ic;kmax=kc
          endif
        enddo
      enddo
      reltop=-1;ftop=0;nchg=0
      do ic=lo,hi-1
        rel=maxval(abs(this%lagged_dissipation(:,:,ic)-dprev(:,:,ic)))/ &
          max(maxval(abs(this%lagged_dissipation(:,:,ic))),tiny(1.0_wp))
        if(rel>1e-8_wp)nchg=nchg+1
        if(rel>reltop)then
          reltop=rel;ftop=ic
        endif
      enddo
      call this%face_pair(trial(ftop,:),trial(ftop+1,:),this%cfg%thetav(ftop),this%cfg%thetav(ftop+1),pfm,pfp,pcode, &
        left_cell=ftop,regime_probe=probe)
      write(picard_trace_unit,'(i0,2(",",es24.16),",",i0,2(",",es24.16),3(",",i0),",",es24.16,",",i0,34(",",es24.16))') &
        step+1,tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,norm_before_update,norm,imax,kmax,ftop,reltop,nchg, &
        trial(ftop,:),trial(ftop+1,:),dprev(:,:,ftop),this%lagged_dissipation(:,:,ftop),probe
    end subroutine write_picard_trace
    subroutine delta_update(lam)
      !! work(:,1) + ulo_work = trial(:,1) + ulo_trial + lam*dx(1,:), by an error-free
      !! two-sum (Knuth): the liquid-mass increment below ulp(U1) is kept, not rounded away.
      real(wp),intent(in)::lam
      real(wp)::s_,h_,b_
      integer::ic
      do ic=lo,hi
        s_=ulo_trial(ic)+lam*dx(1,ic-lo+1)
        h_=trial(ic,1)+s_
        b_=h_-trial(ic,1)
        ulo_work(ic)=(trial(ic,1)-(h_-b_))+(s_-b_)
        work(ic,1)=h_
      enddo
    end subroutine delta_update
    subroutine liquid_exp_update(lam)
      !! Round 27.2 (newton_liquid_update='EXPONENTIAL'): the liquid analogue of the round-18 rule for gas. With a gas
      !! limit of the drift relation a riser cell may empty of liquid (its liquid mass decays towards zero); the
      !! fraction-to-boundary rule would cut every step that lowers it to lambda ~ U1/|dU1|. A decreasing liquid mass
      !! (both words when u1_storage='DELTA') is updated multiplicatively: positive for any step, same first-order
      !! change, reduction per iteration at most exp(-30). The cells of the tracked fronts keep the linear update.
      real(wp),intent(in)::lam
      real(wp)::u1t
      integer::ic
      do ic=lo,hi
        if(dx(1,ic-lo+1)>=0.0_wp.or.ic==head_cell)cycle
        if(front_cell>0.and.ic>=front_cell.and.ic<=lo+this%cfg%N_pipe-1)cycle
        u1t=trial(ic,1)
        if(allocated(ulo))u1t=u1t+ulo_trial(ic)
        if(u1t<=0.0_wp)then
          ! round 27.3 (newton_liquid_update='ACTIVE_SET'): a cell without liquid whose Newton direction asks for less
          ! stays at the bound U1 = 0 (active constraint of the iterate; the accepted state must still satisfy the
          ! liquid balance of the cell within the tolerance). Without it the trial state is negative and refused.
          if(liq_zero.and.u1t==0.0_wp)then
            work(ic,1)=0.0_wp
            if(allocated(ulo))ulo_work(ic)=0.0_wp
            diag_liq_zero_holds=diag_liq_zero_holds+1
          endif
          cycle
        endif
        ! round 27.3: with an evanescent liquid mass (1e-300, subnormal) the quotient overflows before the max();
        ! the result (exp(-30)) was right, but the IEEE overflow flag is raised (trap of the check_all build).
        ! Same value bit for bit wherever the quotient is representable.
        if(abs(lam*dx(1,ic-lo+1))>=1e30_wp*u1t)then
          work(ic,1)=u1t*exp(-30.0_wp)
        else
          work(ic,1)=u1t*exp(max(lam*dx(1,ic-lo+1)/u1t,-30.0_wp))
        endif
        if(allocated(ulo))ulo_work(ic)=0.0_wp
        diag_liq_exp_updates=diag_liq_exp_updates+1
      enddo
    end subroutine liquid_exp_update
    subroutine write_newton_trace()
      !! Round 27.3 (write-only diagnostic, env PRIMS_NEWTON_TRACE_OUT): one line per Newton iteration with the
      !! cell of the largest scaled residual: its residual, direction, state and diagonal Jacobian block.
      character(len=512)::pth
      integer::ju,ii,ll,ist,iw
      real(wp)::sc(3),rn,rw
      call get_environment_variable('PRIMS_NEWTON_TRACE_OUT',pth,status=ist)
      if(ist/=0.or.len_trim(pth)==0)return
      rw=-1.0_wp;iw=lo
      do ii=lo,hi
        ll=ii-lo+1
        sc=[max(old(ii,1),1e-3_wp),max(old(ii,2),1e-7_wp),max(abs(old(ii,3)),1.0_wp)]
        rn=maxval(abs(r(:,ll))/sc)
        if(rn>rw)then
          rw=rn;iw=ii
        endif
      enddo
      ll=iw-lo+1
      open(newunit=ju,file=trim(pth),position='append',action='write')
      write(ju,'(es25.16e3,",",es25.16e3,",",i0,",",es25.16e3,",",i0,21(",",es25.16e3))')tcur*this%cfg%omega_t,dt*this%cfg%omega_t,it,norm,iw, &
        r(:,ll),dx(:,ll),trial(iw,:),old(iw,:),transpose(b(:,:,ll))
      close(ju)
    end subroutine
    subroutine write_newton_failure()
      !! Round 27.3 (write-only diagnostic, env PRIMS_NEWTON_FAIL_OUT): linearisation of the iterate whose line search
      !! found no descent — residual, Newton direction and the three Jacobian blocks of every cell whose scaled
      !! residual is within a factor 1e3 of the norm (and of its two neighbours).
      character(len=512)::pth
      integer::ju,ii,ll,ist,kk
      real(wp)::sc(3),rn
      logical::near
      call get_environment_variable('PRIMS_NEWTON_FAIL_OUT',pth,status=ist)
      if(ist/=0.or.len_trim(pth)==0)return
      open(newunit=ju,file=trim(pth),status='replace',action='write')
      write(ju,'(a,i0,a,es25.16,a,es25.16,a,es25.16)')'# it=',it,' norm=',norm,' dt_nd=',dt,' dte_nd=',dte
      write(ju,'(a)')'# cell,l,scaled_r(3) | r(3) | dx(3) | trial(3) | old(3) | A(3x3 row-major) | B | C'
      do ii=lo,hi
        ll=ii-lo+1
        near=.false.
        do kk=max(1,ll-1),min(hi-lo+1,ll+1)
          sc=[max(old(kk+lo-1,1),1e-3_wp),max(old(kk+lo-1,2),1e-7_wp),max(abs(old(kk+lo-1,3)),1.0_wp)]
          rn=maxval(abs(r(:,kk))/sc)
          if(rn>=1e-3_wp*norm)near=.true.
        enddo
        if(.not.near)cycle
        sc=[max(old(ii,1),1e-3_wp),max(old(ii,2),1e-7_wp),max(abs(old(ii,3)),1.0_wp)]
        write(ju,'(i0,",",i0,42(",",es25.16e3))')ii,ll,r(:,ll)/sc,r(:,ll),dx(:,ll),trial(ii,:),old(ii,:), &
          transpose(a(:,:,ll)),transpose(b(:,:,ll)),transpose(c(:,:,ll))
      enddo
      close(ju)
    end subroutine
    subroutine write_rejected_state()
      integer::ju,ii
      open(newunit=ju,file=trim(this%cfg%out_dir)//'/last_rejected_state.dat',status='replace')
      write(ju,'(a)') '# t_nd dt_nd residual code; then i,theta,width,Uold(3),Utrial(3),residual(3)'
      write(ju,'(3es25.16,i10)') tcur,dt,norm,lastcode
      do ii=lo,hi
        write(ju,'(i8,11es25.16)')ii,thetav(ii),this%cfg%cell_width(ii),old(ii,:),trial(ii,:),r(:,ii-lo+1)
      enddo
      close(ju)
      open(newunit=ju,file=trim(this%cfg%out_dir)//'/last_rejected_iteration.txt',status='replace')
      write(ju,'(a,a)')'reason=',trim(termination_reason)
      write(ju,'(a,i0)')'newton_iteration=',min(it,this%cfg%newton_max)
      write(ju,'(a,i0)')'backtrack=',last_backtrack
      write(ju,'(a,l1)')'jac_dissipation_fd=',linearized_fd
      write(ju,'(a,es25.16e3)')'lambda=',last_lambda
      write(ju,'(a,i0)')'proposal_status=',last_trial_status
      write(ju,'(a,i0)')'proposal_index=',last_trial_index
      write(ju,'(a,a)')'proposal_stage=',trim(last_trial_stage)
      write(ju,'(a,es25.16e3)')'proposal_norm=',proposal_norm
      close(ju)
    end subroutine
    subroutine write_monitor(dts,nit)
      real(wp),intent(in)::dts
      integer,intent(in)::nit
      real(wp)::pr(6,4),v(6),f(3),s(3),aj(3,3),sj(3,3),mpi(2),mr(2),err(2),conv,rlout,rgout
      real(wp)::baseflux(3),baseplus(3),trace(6),massflow_scale,sealinfo(3)
      logical::blocked,t1mode
      integer::ii,k,cc,indices(4),ib,t1status
      ib=lo+this%cfg%N_pipe-1;indices=[lo,ib,ib+1,hi]
      blocked=.false.;trace=ieee_value(0._wp,ieee_quiet_nan)
      sealinfo=ieee_value(0._wp,ieee_quiet_nan)
      t1mode=trim(this%cfg%junction_transmission)=='T1'
      if(global_single_phase(U,this%cfg)>0)then
        if(step==0)then
          call single_phase_face(U,U,this%cfg,global_single_phase(U,this%cfg),ib,baseflux,cc)
        else
          call single_phase_face(U,old,this%cfg,global_single_phase(U,this%cfg),ib,baseflux,cc)
        endif
        baseplus=baseflux
      else if(allocated(this%lagged_dissipation))then
        call front_face_states(this,U,ib,dga,dgb,dgf,dgc)
        call this%face_pair(dga,dgb,thetav(ib),thetav(ib+1),baseflux,baseplus,cc, &
          blocking_active=blocked,junction_trace=trace,dissipation_matrix=this%lagged_dissipation(:,:,ib),left_cell=ib, &
          junction_seal_info=sealinfo,force_ids=dgf)
      else
        call front_face_states(this,U,ib,dga,dgb,dgf,dgc)
        call this%face_pair(dga,dgb,thetav(ib),thetav(ib+1),baseflux,baseplus,cc, &
          blocking_active=blocked,junction_trace=trace,left_cell=ib,junction_seal_info=sealinfo,force_ids=dgf)
      endif
      t1status=cc
      ! Round 27 (P0.2): a failed diagnostic evaluation leaves baseplus undefined; its F3 column was written to
      ! junction_transmission.csv as uninitialised memory (non-deterministic record). Failed record = NaN.
      if(cc/=0)baseplus=ieee_value(0._wp,ieee_quiet_nan)
      if(step==0)then
        if(cc==0)then
          accepted_base(:,1)=baseflux(:2);accepted_base(:,2)=baseplus(:2)
        else
          initial_flux_status=2000+cc
        endif
      else
        ! A later failed trial may have overwritten fout or the lagged cache.
        ! Report only the phase fluxes that advanced the accepted state.
        baseflux(:2)=accepted_base(:,1)
      endif
      massflow_scale=this%cfg%omega_rho*this%cfg%omega_u*this%cfg%AREA
      do k=1,4
        ii=indices(k)
        call this%point_state(U(ii,:),thetav(ii),v,f,s,aj,sj,cc,.false.,cell_closure(this,thetav(ii),ii))
        pr(:,k)=v
      enddo
      conv=this%cfg%omega_rho*this%cfg%AREA*this%cfg%Lr
      do k=1,2
        mpi(k)=sum(U(lo:ib,k)*this%cfg%cell_width(lo:ib))*conv
        mr(k)=sum(U(ib+1:hi,k)*this%cfg%cell_width(ib+1:hi))*conv
      enddo
      inventory=mpi+mr;err=inventory-inventory0-in_sum+out_sum
      rlout=this%cfg%nrho_l0+(separator_np(this%cfg)-this%cfg%nP_l0)/this%cfg%nCl**2
      rgout=separator_np(this%cfg)/this%cfg%nCg**2
      write(unitmon,'(*(es24.16,:,","))') tcur*this%cfg%omega_t,dts,pr(4,:)*this%cfg%omega_P, &
        separator_np(this%cfg)*this%cfg%omega_P,pr(1,2:4), &
        accepted_out(1)/rlout*this%cfg%omega_u,accepted_out(2)/rgout*this%cfg%omega_u, &
        accepted_out*this%cfg%omega_rho*this%cfg%omega_u*this%cfg%AREA, &
        inventory,mpi,mr,in_sum,out_sum,err,real(nit,wp),real(rej,wp),baseflux(:2)*massflow_scale, &
        trace(1)*this%cfg%omega_P,trace(4:5),merge(trace(3),trace(6),t1mode)*massflow_scale, &
        merge(1.0_wp,0.0_wp,blocked),1-pr(1,3),1-pr(1,4), &
        accepted_in*massflow_scale,in_abs,out_abs,base_sum(:,1),base_abs(:,1),base_sum(:,2),base_abs(:,2)
      if(t1mode.and.trim(this%cfg%junction_seal)=='OFF')write(unitt1,'(*(es24.16,:,","))')tcur*this%cfg%omega_t, &
        trace(1)*this%cfg%omega_P,trace(6)*this%cfg%omega_P, &
        (trace(6)-trace(1))*this%cfg%omega_P,trace(2:3)*this%cfg%omega_rho*this%cfg%omega_u, &
        baseplus(3)*this%cfg%omega_rho*this%cfg%omega_u**2,trace(4:5),real(t1status,wp)
      if(t1mode.and.trim(this%cfg%junction_seal)/='OFF')then
        write(unitt1,'(*(es24.16,:,","))')tcur*this%cfg%omega_t,trace(1)*this%cfg%omega_P,trace(6)*this%cfg%omega_P, &
          (trace(6)-trace(1))*this%cfg%omega_P,trace(2:3)*this%cfg%omega_rho*this%cfg%omega_u, &
          baseplus(3)*this%cfg%omega_rho*this%cfg%omega_u**2,trace(4:5),real(t1status,wp), &
          sealinfo(1),sealinfo(2)*this%cfg%omega_u,sealinfo(3)*this%cfg%omega_rho*this%cfg%omega_u
      endif
      next_output=tcur*this%cfg%omega_t+this%cfg%output_interval_s
    end subroutine
    subroutine domain_monitor_step()
      !! Round 27 (P4.5, opt-in domain_monitor): domain events of the ACCEPTED state, see module_config. Start and
      !! end of each event are written with the worst cell; nothing is corrected.
      real(wp)::v(6),f(3),s(3),aj(3,3),sj(3,3),wv(5),lim(5),jj,fr,c0,vref,ac,jt,jstar,thb,val,vcd,vud,vdg,vfa,vfb
      real(wp)::gq(4),rlb,rgb
      integer::ii,cc,cid,k,wc(5),ib_,code2
      logical::now(5),vkink
      character(len=24),parameter::nm(5)=[character(len=24)::'FR_TRANSITION','OUTLET_REVERSAL','ALPHA_CRITICAL', &
        'JUNCTION_REFLUX_MARGIN','RISER_COUNTERCURRENT']
      character(len=8),parameter::var(5)=[character(len=8)::'Fr_j','j_out','alpha','j_trace','u_l']
      logical,parameter::stoppable(5)=[.true.,.true.,.true.,.false.,.false.]
      now=.false.;wv=0;lim=0;wc=0
      vref=sqrt(this%cfg%G*this%cfg%D_H)
      ib_=lo+this%cfg%N_pipe-1
      rlb=-1.0_wp;rgb=-1.0_wp
      do ii=ib_+1,hi
        cid=cell_closure(this,thetav(ii),ii)
        call this%point_state(U(ii,:),thetav(ii),v,f,s,aj,sj,cc,.false.,cid)
        if(cc/=0)cycle
        if(ii==ib_+1)then
          rlb=v(2)*this%cfg%omega_rho;rgb=v(3)*this%cfg%omega_rho
        endif
        if(cid==2.and.v(1)>0.0_wp)then
          jj=(v(1)*v(6)+(1-v(1))*v(5))*this%cfg%omega_u;fr=abs(jj)/vref
          if(drift_relation_id==1)then
            ! round 27.2 (SHI2005): no Froude switch; slope of g(j, alpha, rho) of the active relation
            call drift_g_si(jj,v(1),v(2)*this%cfg%omega_rho,v(3)*this%cfg%omega_rho,thetav(ii),this%cfg%D_H, &
              this%cfg%G,this%cfg%sigma,gq(1),c0,gq(2),gq(3),gq(4),vkink,code2)
            if(code2/=0)c0=0.0_wp
          else if(bendiksen_variant_active())then
            ! round 27.1: events of the active variant. FR_TRANSITION = inside the transition interval of a blend
            ! (or within 0.05 of the abrupt switch); ALPHA_CRITICAL from the slope dg/dj of the same closure
            ! (dU3/dj = rho_l - alpha (rho_l - rho_g) dg/dj; no critical void where dg/dj <= 0)
            call bendiksen_family_si(jj,thetav(ii),this%cfg%D_H,this%cfg%G,vcd,vud,vdg,vkink)
            if(bendiksen_blend_id/=0)then
              call bendiksen_interval(thetav(ii),vfa,vfb)
              if(fr>vfa.and.fr<vfb.and..not.now(1))then
                now(1)=.true.;wv(1)=fr;wc(1)=ii;lim(1)=vfa
              endif
            else if(vkink.or.abs(fr-3.5_wp)<0.05_wp.or.abs(fr-2.3_wp)<0.05_wp)then
              call bendiksen_family_si((fr-0.06_wp)*vref,thetav(ii),this%cfg%D_H,this%cfg%G,vcd,vud,c0,vkink)
              call bendiksen_family_si((fr+0.06_wp)*vref,thetav(ii),this%cfg%D_H,this%cfg%G,vfa,vfb,ac,vkink)
              if(vcd/=vfa.and..not.now(1))then
                now(1)=.true.;wv(1)=fr;wc(1)=ii;lim(1)=fr
              endif
            endif
            c0=vdg
            if(drift_extension_active())then
              ! round 27.2 (gas limit): slope dg/dj of g(j, alpha, rho) at the cell state (-> 1 as alpha -> 1)
              call drift_g_si(jj,v(1),v(2)*this%cfg%omega_rho,v(3)*this%cfg%omega_rho,thetav(ii),this%cfg%D_H, &
                this%cfg%G,this%cfg%sigma,gq(1),c0,gq(2),gq(3),gq(4),vkink,code2)
              if(code2/=0)c0=0.0_wp
            endif
          else
          if(abs(fr-3.5_wp)<0.05_wp)then
            if(.not.now(1).or.abs(fr-3.5_wp)<abs(wv(1)-3.5_wp))then
              now(1)=.true.;wv(1)=fr;wc(1)=ii;lim(1)=3.5_wp
            endif
          endif
          c0=merge(1.05_wp+0.15_wp*sin(thetav(ii)),1.2_wp,fr<3.5_wp)
          endif
          ac=huge(1.0_wp)
          if(c0>0.0_wp)ac=1.0_wp/c0
          if(v(1)>ac-0.02_wp.and.v(1)>wv(3))then
            now(3)=.true.;wv(3)=v(1);wc(3)=ii;lim(3)=ac
          endif
        endif
        if(v(5)<0.0_wp.and.v(1)>0.01_wp)then
          val=v(5)*this%cfg%omega_u
          if(.not.now(5).or.val<wv(5))then
            now(5)=.true.;wv(5)=val;wc(5)=ii;lim(5)=0.0_wp
          endif
        endif
      enddo
      if(accepted_out(1)<0.0_wp.or.accepted_out(2)<0.0_wp)then
        now(2)=.true.;wv(2)=min(accepted_out(1),accepted_out(2))*this%cfg%omega_u;wc(2)=hi;lim(2)=0.0_wp
      endif
      if(cell_closure(this,thetav(ib_+1),ib_+1)==2)then
        ! liquid-left seal admissibility (R27 JUNCTION_WAVE_CURVES): lambda2 = C0 j + Vgj > 0 at the riser trace
        thb=thetav(ib_+1)
        jstar=-vref*(0.35_wp*sin(thb)+0.54_wp*cos(thb))/(1.05_wp+0.15_wp*sin(thb))
        if(drift_relation_id==1.and.rlb>0.0_wp.and.rgb>0.0_wp)then
          ! round 27.2 (SHI2005): stagnation of the gas at alpha -> 0 (g linear in j there: beta = alpha)
          call drift_g_si(-1e-6_wp*vref,1e-6_wp,rlb,rgb,thb,this%cfg%D_H,this%cfg%G,this%cfg%sigma,gq(1),gq(2), &
            gq(3),gq(4),vdg,vkink,code2,vcd,vud)
          if(code2==0)jstar=-vud/vcd
        else if(bendiksen_variant_active())then
          ! bubble stagnation g(j*) = 0 on the low (down-flow) branch of the active variant
          call bendiksen_family_si(-1e-6_wp*vref,thb,this%cfg%D_H,this%cfg%G,vcd,vud,vdg,vkink)
          jstar=-vud/vcd
        endif
        jt=accepted_base(1,2)/this%cfg%nrho_l0*this%cfg%omega_u
        if(jt<0.5_wp*jstar)then
          now(4)=.true.;wv(4)=jt;wc(4)=ib_;lim(4)=jstar
        endif
      endif
      do k=1,5
        if(now(k))dom_steps(k)=dom_steps(k)+1
        if(now(k).neqv.dom_active(k))then
          if(now(k))dom_starts(k)=dom_starts(k)+1
          write(unitdom,'(i0,",",es24.16,",",i0,",",a,",",a,",",i0,",",a,2(",",es24.16),",",a,",",l1)')step, &
            tcur*this%cfg%omega_t,k,trim(nm(k)),trim(merge('START','END  ',now(k))),wc(k),trim(var(k)),wv(k),lim(k), &
            trim(merge('MODEL_LIMITATION        ','OUTSIDE_QUALIFIED_DOMAIN',k==4)),stoppable(k)
          if(now(k).and.dommon_stop.and.stoppable(k).and.dommon_stop_code==0)dommon_stop_code=k
        endif
      enddo
      dom_active=now
    end subroutine domain_monitor_step
    subroutine write_field()
      real(wp)::v(6),f(3),s(3),aj(3,3),sj(3,3),nan
      type(burr15_result_t)::criterion
      integer::ii,cc,cid
      do ii=lo,hi
        cid=cell_closure(this,thetav(ii),ii)
        call this%point_state(U(ii,:),thetav(ii),v,f,s,aj,sj,cc,.false.,cid)
        if(global_single_phase(U,this%cfg)==1)v(6)=ieee_value(0._wp,ieee_quiet_nan)
        if(global_single_phase(U,this%cfg)==2)v(5)=ieee_value(0._wp,ieee_quiet_nan)
        write(unitfield,'(*(es24.16,:,","))') tcur*this%cfg%omega_t,vns(ii)*this%cfg%Lr,thetav(ii), &
          v(1),1-v(1),v(4)*this%cfg%omega_P,v(5:6)*this%cfg%omega_u,v(2:3)*this%cfg%omega_rho
        if(diagnose_burr15.and.ii<lo+this%cfg%N_pipe)then
          if(cc==0.and.cid==1)then
            criterion=burr15_stability(v(1),v(5)*this%cfg%omega_u,v(6)*this%cfg%omega_u, &
              v(2)*this%cfg%omega_rho,v(3)*this%cfg%omega_rho,thetav(ii),this%cfg%D_H,this%cfg%AREA,this%cfg%G)
          else
            nan=ieee_value(0.0_wp,ieee_quiet_nan)
            criterion=burr15_result_t(BURR15_NOT_EVALUATED,nan,nan,nan,nan,.false.)
          endif
          write(unitburr15,'(2(es24.16,","),2(i0,","),4(es24.16,","),i0)') &
            tcur*this%cfg%omega_t,vns(ii)*this%cfg%Lr,cid,criterion%status,criterion%hL_over_D, &
            criterion%ug2,criterion%critical_ug2,criterion%margin,merge(1,0,criterion%unstable)
        endif
      enddo
      next_field=tcur*this%cfg%omega_t+this%cfg%field_interval_s
    end subroutine
  end subroutine
end module module_simulate_pipe_riser
