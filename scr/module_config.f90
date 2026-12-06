module module_config
  !! Shared configuration type replacing the Python dict `config`.
  !!
  !! Indexing/ghost cells:
  !!   total cells include ghosts: N = cfg%nCells
  !!   left ghosts:   1..nd
  !!   physical:      nd+1..N-nd
  !!   right ghosts:  N-nd+1..N
  use mod_kinds, only: wp, i4
  implicit none
  private

  integer, parameter, public :: STR_LEN = 64
  integer, parameter, public :: PATH_LEN = 256

  type, public :: sim_config_t
    ! --- tolerances
    real(wp) :: tol      = 1.0e-15_wp   ! legacy (root-finding etc.)
    real(wp) :: tola     = 1.0e-13_wp   ! legacy (steady-state etc.)
    real(wp) :: tol_res  = 1.0e-15_wp   ! Newton residual RMS tolerance
    real(wp) :: tol_inc  = 1.0e-15_wp   ! Newton increment RMS tolerance

    ! --- nonlinear solve controls (Python: maxit)
    integer(i4) :: maxit = 1000
    integer(i4) :: newton_max = 10  ! max Newton iterations per time step

    ! --- scenario/IO
    character(len=STR_LEN) :: regime = 'default'
    character(len=PATH_LEN) :: out_dir = 'output'
    integer(i4) :: max_workers = 1
    integer(i4) :: save_every = 100

    ! --- mesh
    integer(i4) :: num_dummy_cells = 2
    integer(i4) :: nCells = 0
    integer(i4) :: N_pipe = 0          ! number of pipe cells in the extended vector (Python: nodes-1)
    ! Fixed policy is independent of the scenario label and geometric angle.
    ! AUTO_BURR15 currently records diagnostics with the stratified operator.
    character(len=STR_LEN) :: pipe_regime_mode = 'FIXED_STRATIFIED'
    integer(i4) :: closure_pipe = 1
    ! 1 stratified; 2 Bendiksen; 3 Bhagwat; 4 Montgomery;
    ! 5 Chexal1992 auto, 6 Chexal1992 high-alpha, 7 Chexal1992 low-alpha.
    ! Explicit branches never extend countercurrent validity to inclined flow.
    ! Development default: CHEXAL_1992 AUTO (main.f90 sets the same default).
    integer(i4) :: closure_riser = 5
    character(len=16) :: flux_scheme = 'ROE'
    character(len=16) :: gas_eos = 'ISOTHERMAL'
    character(len=16) :: junction_model = 'MATCHED'
    ! 'CENTER' (legacy): Roe at the junction between cell-centre traces.
    ! 'STEADY' (opt-in): both traces reconstructed to the junction face by the
    ! steady ODE of their own section/closure before the same MATCHED flux.
    character(len=16) :: junction_trace = 'CENTER'
    !! EXPERIMENTAL (opt-in): 'PHASE_UPWIND' replaces the Roe junction-face
    !! vector (Gl*, Gg*, p*) by phase-upwind mass fluxes with an acoustic
    !! pressure/velocity coupling. Default 'ROE' is the qualified operator.
    character(len=16) :: junction_flux = 'ROE'
    ! EXPERIMENTAL E2 (opt-in, default 'NONE'): riser-trace limit at zero gas
    ! flux. 'ALPHA0' accepts alpha*_riser=0 only when the transmitted gas flux
    ! is exactly zero, the liquid flux is non-negative and the riser drift
    ! closure has a regular branch alpha*(j_g)->0+ (checked at run time). It
    ! never changes a flux, a state or a sign; negative gas flux stays refused.
    character(len=16) :: junction_riser_limit = 'NONE'
    ! Junction transmission condition (MATCHED). 'T2' (default, legacy): Gl, Gg
    ! and p continuous, momentum point force F3_R-F3_L. 'T1' (EXPERIMENTAL,
    ! 21/11/2026): Gl, Gg and F3 continuous (Burr eqs.72-75, no singular
    ! source); the two pressure traces may differ.
    character(len=16) :: junction_transmission = 'T2'
    ! Seal limit of the T1 junction (EXPERIMENTAL, 21/11/2026). 'OFF' (default):
    ! T1 unchanged. 'LIQUID_BRIDGE': configuration chosen by the sign of g0, the
    ! pipe-side gas flux at the face when the riser trace is gas-free (alpha_R*=0,
    ! closed endpoint of the Chexal kinematic curve, z=sqrt(alpha) parametrization):
    ! g0>0 -> H4 (gas passes, alpha_R*>0); g0<=0 -> H7 liquid bridge (Gg*=0, pure
    ! liquid face state, pipe accumulation front s=u_g(U_L1)<=0 by Rankine-Hugoniot).
    ! The face flux is continuous at g0=0. Requires junction_transmission='T1'.
    character(len=16) :: junction_seal = 'OFF'
    ! Inner face Newton of the seal solver: accept max|res|/scale < 1e-14, or a
    ! stagnated iterate (reduction < 2x) below junction_seal_face_tol. Default
    ! 1e-11 = 10x the relative tolerance of the closures' velocity recovery (tol),
    ! the round-off floor of every flux evaluation.
    real(wp) :: junction_seal_face_tol = 1e-11_wp
    ! Round 20261122 (all opt-in; defaults reproduce prims_f_seal5_46e8830):
    ! junction_seal_curve_steps: RK4 steps of the seal kinematic curve in z. 0 = legacy
    ! adaptive rule (16..32, piecewise constant in the data); N>0 = N fixed steps, a
    ! smooth map of (U_R, p_M, z), required for a consistent implicit Jacobian.
    integer :: junction_seal_curve_steps = 0
    ! junction_seal_jacobian: 'FD' (legacy: differences of the complete face solve) or
    ! 'IMPLICIT' (implicit differentiation of the converged H4/H7 equations).
    character(len=16) :: junction_seal_jacobian = 'FD'
    ! junction_t1_curve_steps: RK4 steps of the ORIGINAL T1 kinematic curve in ln(alpha)
    ! (operator A). Default 8 = original operator; other values only for convergence studies.
    integer :: junction_t1_curve_steps = 8
    ! Relative step of the central differences of the two ELEMENTARY explicit face maps
    ! in the implicit Jacobian (not a namelist option; offline step studies only).
    ! Default 1e-5: error <= 7.5e-6 (scaled) against Richardson differences of the
    ! complete face solve on all verified states, including the H4/H7 vicinity.
    real(wp) :: junction_seal_ijac_eps = 1e-5_wp
    ! Round 20261124 (opt-in): evaluation of the seal kinematic-curve field near alpha = 0.
    ! 'DIRECT' (default): the riser closure and its derivative are evaluated at every RK4
    ! stage. 'ASYMPTOTIC': for alpha = z^2 < junction_seal_alpha0_threshold the field
    ! phi = (grad p . r2, r2_3)/(grad alpha . r2) of dw/dz = 2 z phi is evaluated at
    ! (w, alpha*) instead of (w, alpha); phi has a finite limit with phi - phi0 = O(alpha^q),
    ! q ~ 0.45..0.6 (verified against a 60-digit reference, round-9 report), so the
    ! integrated error over [0, alpha*] is <= alpha* |phi(alpha*) - phi0|. Above the
    ! threshold the operator is unchanged. Requires the fixed-steps seal curve.
    character(len=16) :: junction_seal_alpha0 = 'DIRECT'
    ! Round 20261124 (opt-in): T1 acoustic curve on the stratified pipe side. 'LINEAR'
    ! (default) = one linearization at the cell state; 'PIECEWISE' = the first regime switch
    ! of the stratified closure crossed along the path (Fanning Re 2000/2300, interfacial
    ! Re_l 2000/2200) is located and the rest of the path uses the field of the entered side.
    character(len=16) :: junction_t1_acoustic_curve = 'LINEAR'
    ! R27.8 (opt-in, with junction_t1_acoustic_curve='INTEGRAL'): event treatment of t1s_curve_int. 'LEGACY' (default,
    ! R27.5): the four RK4 stages of a sub-step use the closure piece of their own state, and a switch crossed twice
    ! inside one sub-step is screened only at the Euler half-step state; the map p1 -> u1 then has jumps where the
    ! detected event pattern changes (K8_T3C11, t = 572.15 s). 'FROZEN': within a sub-step every stage, and the regime
    ! indicators, use the Reynolds pieces of the sub-step start (strat_piece_freeze, the smooth extension of that
    ! branch); the first indicator zero is located by Illinois on that smooth map, the integration stops there and
    ! restarts with the pieces of the new side. Same closure, same field inside each piece, same tolerances.
    character(len=8) :: junction_t1_curve_events = 'LEGACY'
    ! R27.8: FIXED (default) = M equal RK4 sub-steps; ADAPTIVE = RK4 step-doubling error control inside each sub-step
    ! (FROZEN only; for strong acoustic waves, where M = 2 is neither accurate nor evaluable). ADAPTIVE makes the map
    ! p1 -> u1 noisy at the rtol level (the step sequence changes with the inputs), above the inner junction Newton
    ! tolerance (junction_seal_face_tol); REFINE = FIXED with M doubled (up to 32x) only when a sub-step is not
    ! evaluable without a bracketed event, M then held for the rest of the time step and the junction face
    ! re-solved at the new M, so every accepted face uses ONE smooth map
    character(len=8) :: junction_t1_curve_step = 'FIXED'
    ! R27.8: relative local error bound of one ADAPTIVE RK4 step of the acoustic curve (default 1e-10)
    real(wp) :: junction_t1_curve_rtol = 1.0e-10_wp
    ! R27.8 (opt-in, FROZEN only): 'OFF' (default) = a primitive recovery that fails with the frozen pieces is a failure
    ! of the curve; 'NATURAL' = such a failure (root search, code 14) is retried with the natural pieces and accepted
    ! ONLY if the natural pieces of the recovered state equal the frozen ones (the state then solves the equations of
    ! the frozen branch; the frozen root search had left the branch domain at a trial iterate, KG_T4C18 start-up)
    character(len=8) :: junction_t1_frozen_recovery = 'OFF'
    ! R27.8 (opt-in, FROZEN only): 'PLAIN' (default) = a trial fraction of the event location (Illinois) whose frozen
    ! map is not evaluable is a failure of the curve; 'CONTRACT' = that fraction is contracted dyadically towards the
    ! lower bracket end to the largest evaluable one, and the location continues there ONLY if the crossing is
    ! bracketed before it (same rule as the step contraction; KR_T4C07_N51_DT4 at 674.10 s, CRITICAL_FAILURES §3.10)
    character(len=8) :: junction_t1_event_locate = 'PLAIN'
    ! Round 11 (experimental): Newton matrix policy. 'UPGRADE_FD' (default, legacy) switches to
    ! the full difference flux Jacobian (jac_dissipation_fd) from iteration 7 or after a failed
    ! line search. 'ASSEMBLED' keeps the assembled block Jacobian (point Jacobians + lagged
    ! dissipation + implicit junction derivative), which is the derivative of the LAGGED
    ! residual itself; it never perturbs phase masses (U2 ~ 1e-22 under the H7 bridge has no
    ! admissible, resolvable difference step). Requires dissipation_mode='LAGGED'.
    character(len=16) :: newton_jacobian = 'UPGRADE_FD'
    ! Round 11 (P1.1 reference): pressure sub-intervals of the PIECEWISE acoustic curve
    ! (1 = single linearization, the PIECEWISE default; M -> infinity = integral curve).
    ! R27.8 (opt-in): with junction_t1_acoustic_curve='INTEGRAL', a value > 1 is the number M of RK4 pressure sub-steps
    ! of t1s_curve_int (1 keeps the R27.5 value M = 2). The double crossings of a Reynolds switch inside one sub-step are
    ! screened only at the Euler half-step state, so u1(p1) has jumps of O(1/M) (K8_T3C11, t = 572.15 s: r1 jump
    ! 1.3e-2 at M = 2, 3.1e-3 at M = 8; audits/r27_8_*/CRITICAL_FAILURES_9621_9623_9624.md).
    integer :: junction_t1_acoustic_substeps = 1
    ! Round 12 (experimental): storage of the liquid mass U1. 'DOUBLE' (default, legacy):
    ! one double. 'DELTA': U1 = hi + lo with an error-free low-order word carried through the
    ! Newton update, the residual (U1 - U1_old), the pressure recovery of cell states and the
    ! dissipation increment. Same equations, same unknown; only the increment of U1 below
    ! ulp(U1) (delta rho_l ~ 1e-16, i.e. delta p ~ c_l^2 ulp) is no longer discarded.
    character(len=16) :: u1_storage = 'DOUBLE'
    ! Round 12 (experimental): gas-mass step of the implicit seal Jacobian. 'RELATIVE' (legacy)
    ! or 'PRESSURE' (at least a pressure change eps*p; one-sided when U2 - h is inadmissible).
    character(len=16) :: junction_seal_ijac_u2 = 'RELATIVE'
    ! Round 27 (opt-in): scale of the liquid mass-flux condition r1 = F1_L - F1_R of the inner seal Newton in the
    ! LIQUID-LEFT configuration (tracked pipe front, single-phase liquid pipe trace). 'FLUX' (default, legacy):
    ! |r1| is measured against max(|F1|, 1e-8); when the junction liquid flux passes through zero (riser liquid
    ! falling back) the test asks for an absolute accuracy below the round-off floor of F1, about
    ! c_l * ulp(rho_l) (the liquid wave carries m = U3 + (u - c_l)(rho_l(p) - rho)), and the face fails with
    ! 1623/1624 although its root exists and is well conditioned (round 27, family B). 'ACOUSTIC': |r1| is
    ! measured against max(|F1|, P/c_l), P = the pressure scale of the momentum condition r2: through the liquid
    ! acoustic wave a pressure error dp gives dF1 = dp/c_l and dF3 = dp, so both conditions are tested to the
    ! same relative accuracy in pressure (junction_seal_face_tol unchanged). Other configurations unchanged.
    character(len=16) :: junction_seal_flux_scale = 'FLUX'
    ! Round 27 (opt-in, P4.5): run-time domain monitor on ACCEPTED states (trial states of the integrator are never
    ! judged). 'OFF' (default, nothing written) | 'WARN' (domain_events.csv: start/end of every event with the
    ! worst cell, variable, value and limit; counters in run_status) | 'STOP' (as WARN, and the run ends with status
    ! 9950+code, termination OUTSIDE_QUALIFIED_DOMAIN, at the first stop-eligible event). Events: 1 Bendiksen
    ! cell within 0.05 of Fr_j = 3.5 (family A, transition not qualified) [stop]; 2 outlet flow reversal (separator
    ! backflow, not representable) [stop]; 3 Bendiksen cell with alpha > 1/C0 - 0.02 (critical void of the
    ! long-bubble form) [stop]; 4 junction liquid trace velocity below half of the admissibility limit -Vgj/C0 of
    ! the liquid-left seal [warn]; 5 riser cell with u_l < 0 and alpha > 0.01 (countercurrent without inclined
    ! data) [warn]. Nothing is corrected.
    character(len=8) :: domain_monitor = 'OFF'
    ! Round 13 (experimental): quadrature of the Roe path matrix int_0^1 dF/dU ds. 'GAUSS'
    ! (legacy): fixed Gauss-Legendre nodes; the matrix JUMPS when a node crosses a regime switch
    ! of the C0 stratified closure. 'SPLIT': the switches (Fanning Re 2000/2300 of either phase,
    ! interfacial Re_l 2000/2200) crossed by the path are located and each smooth piece is
    ! integrated separately, so the matrix is a continuous function of the two states.
    character(len=16) :: roe_path_quadrature = 'GAUSS'
    ! Round 13 (experimental, performance only): 'OFF' (legacy), 'MEMO' (exact-key reuse of
    ! the wetted-angle inversion; bitwise identical results) or 'NEWTON' (MEMO + bracketed
    ! Newton converged to 4 ulp). See mod_void_helpers.
    character(len=8) :: closure_geometry_cache = 'OFF'
    ! Round 16 (opt-in, EXPERIMENTAL): 'FIXED' (default) keeps one closure per section.
    ! 'DYNAMIC_BURR': every pipe cell uses the stratified closure while the stratified candidate of
    ! its conservative state exists and is stable (burr_criterion: 'TAITEL_DUKLER', 'BURR53' or
    ! 'PRINTED'), and the drift-flux closure closure_pipe_drift otherwise. The conservative state is
    ! never altered by a change of closure. regime_max_updates: re-solves of a step with the regimes
    ! of its converged state before an inconsistent step is accepted and counted.
    ! Round 17 (opt-in, EXPERIMENTAL): 'AT_FACE' (default) keeps the H7 accumulation front at the
    ! junction face with the cell average of the last pipe cell as its left state. 'SUBCELL': while
    ! the junction is sealed, the last pipe cell is reconstructed as a stratified part (void fraction
    ! of the upstream neighbour at the last accepted state) and a pure-liquid part, with the mixture
    ! momentum split by the Rankine-Hugoniot conditions of the front; H7 uses the stratified part.
    character(len=16) :: junction_front = 'AT_FACE'
    ! Round 27.7 (opt-in, EXPERIMENTAL; needs closure_selection='DYNAMIC_BURR' and junction_transmission='T1'):
    ! 'OFF' (default) the pipe side of the junction face uses the closure of the last pipe cell. 'BURR_TD': it uses
    ! the closure that the Burr criterion (burr_criterion) chooses for the stratified candidate of the pipe-side
    ! TRACE U* = ((1-a*) rho_l(p*), a* rho_g(p*), G_l* + G_g*) of the junction solution, frozen within a step, taken
    ! from the accepted state at the step start and confirmed by the converged state (same re-solve rule as
    ! regime_max_updates); a rejected step is retried once at the same dt with the other trace closure.
    character(len=14) :: junction_trace_regime = 'OFF'
    ! Round 27.8 (opt-in, EXPERIMENTAL; closure_selection='DYNAMIC_BURR'): junction_trace_regime also accepts
    ! 'ADJACENT_CELL' (explicit name of OFF: the trace uses the DYNAMIC_BURR closure of the last pipe cell, or of the
    ! two-phase part of the front cell) and 'CHARACTERISTIC' (the trace takes the regime of the adjacent pipe cell while
    ! the kinematic eigenvalue lambda_2 of the pipe-side trace is positive, and its own decision otherwise).
    ! burr_probe_basis: 'STATE' (default, round 16): the Burr criterion is applied to the stratified candidate of the
    ! conservative state. 'FLOW_RATES': for a cell (or trace) in the drift closure it is applied to the stratified
    ! equilibrium that carries the same phase mass fluxes at the same pressure (Taitel-Dukler flow-map coordinates);
    ! cells in the stratified closure are unchanged (their state is that equilibrium). burr_probe_diagnostics: write
    ! regime_flow_rates.csv (both bases evaluated, decisions unchanged when the basis is STATE).
    character(len=12) :: burr_probe_basis = 'STATE'
    logical :: burr_probe_diagnostics = .false.
    ! Restart of a tracked front (SUBCELL only): 0 = detect (pipe cells with U2 = 0 next to the
    ! junction are liquid cells); k >= 1 = the front is in the k-th pipe cell counted from the
    ! junction, with the given offset of the stratified void fraction.
    integer :: front_init_cell = 0
    real(wp) :: front_init_offset = 0.0_wp
    ! Round 18 (SUBCELL only, opt-in): 'NONE' = round 17 reconstruction, both parts of the front
    ! cell at the cell pressure. 'RANKINE_HUGONIOT' = the liquid part carries the dynamic pressure
    ! jump of the front, so that the three jump conditions hold (mass of each phase and momentum).
    character(len=20) :: front_momentum_jump = 'NONE'
    ! Round 18 (opt-in): gas flux of the Roe faces limited to the donor-cell bound
    ! -beta U2_R <= F2 <= beta U2_L (beta = spectral radius of the face). 'OFF' (default): Roe.
    ! 'PROBE': Roe, the limiter is only evaluated and reported. 'LIMITED': convex combination
    ! of the Roe gas flux and the upwind gas flux with the largest admissible Roe weight.
    character(len=12) :: gas_flux_positivity = 'OFF'
    ! Round 18 (opt-in): Newton update of the gas mass. 'LINEAR' (default): U2 + lambda dU2 with the
    ! whole step shortened so that no phase mass loses more than 90 %. 'EXPONENTIAL': a decreasing gas
    ! mass is updated as U2 exp(lambda dU2/U2) (same first-order update, positive for any step), so
    ! that an evanescent gas mass does not shorten the Newton step of the whole domain.
    character(len=12) :: newton_gas_update = 'LINEAR'
    ! Round 18 (opt-in): difference Jacobian of the boundary flux with respect to the gas mass.
    ! 'CENTERED' (default): step limited to 0.2 U2 (fails, status 3090, once U2 < ~4e-22).
    ! 'FORWARD': for U2 < 1e-12 the second-order one-sided stencil towards MORE gas, with the
    ! step of a gas mass of 1e-5 (always admissible; the state is not changed).
    character(len=12) :: boundary_jacobian_u2 = 'CENTERED'
    ! Round 20 (opt-in): native restart. restart_write: OFF (default), LAST (restart.dat rewritten at
    ! every checkpoint time and at termination), ALL (also restart_step<step>.dat kept).
    ! restart_file: complete state of an accepted step (fronts, DELTA words, controller, ledgers);
    ! the run continues from it. Incompatible files are refused.
    character(len=8) :: restart_write = 'OFF'
    character(len=512) :: restart_file = ''
    ! Round 20 (opt-in): CELL (default: the outlet boundary uses the average of the last cell) or
    ! TRACE (with riser_front='HEAD': the liquid part of the cell while the head is tracked in it).
    character(len=8) :: riser_head_outlet = 'CELL'
    ! Round 20 (opt-in): OFF (default) | NO_LIQUID (dissolve the head when the cell it enters has no liquid part)
    ! Round 22: NO_JUMP = NO_LIQUID plus: a converged state whose head reconstruction needs phi <= -1 (the
    ! reference mixture alpha_B cannot hold the gas of the cell even with the whole next cell) although the
    ! head moved less than one cell in the step (s dt < dx) has no jump (alpha_B | liquid) with that reference:
    ! the reference fell below the content (decaying gas trickle at the junction), it was not a crossing.
    ! The head is no longer tracked; no state is changed. Without it the step is refused (6200) at any dt.
    character(len=12) :: riser_head_dissolve = 'OFF'
    ! Round 20 (opt-in): LIST (default: 0.1, then the round-19 candidates) | FIXED_POINT
    character(len=12) :: riser_head_start = 'LIST'
    ! Round 22 (opt-in, needs riser_head_outlet='TRACE'): NONE (default) | REMAP. During the step in which the
    ! head leaves through the outlet face the residual uses the liquid trace for the whole step; the head
    ! overshoots the face by |phi| dx. REMAP is the outlet analogue of the conservative remap of an interior
    ! face crossing: the cell becomes the mixture part and the difference |phi| dx (U_L - U_B), which by the
    ! Rankine-Hugoniot conditions is (dt - tau)(F_L - F_B), is booked as a correction of the time-integrated
    ! outlet flux (riser_head_exit.csv, global balance column of the bookkeeping).
    character(len=8) :: riser_head_exit = 'NONE'
    ! Round 22 (opt-in): LAPACK (default) | STRUCTURED. See module_lapack_small: the gas component of the
    ! acoustic eigenvectors from the gas row of A, and the left eigenvectors by cofactors, so that the gas
    ! row of |A| and the acoustic curves of the junction keep an error proportional to the gas mass.
    character(len=12) :: eigen_gas_row = 'LAPACK'
    ! Round 22 (opt-in, EXPERIMENTAL): REFUSE (default: an outlet state with two incoming characteristics is a
    ! data error, status BC_DATA_REQUIRED) | RESERVOIR. With RESERVOIR the void wave entering through the outlet
    ! brings the composition of the external reservoir, outlet_reservoir_alpha in (0,1), which MUST be given
    ! (physical datum of the separator; there is no default). Face state: p = Ps, alpha = alpha_reservoir, and
    ! the total volumetric flux j of the outflow candidate (interior alpha and momentum at Ps), so that the two
    ! phase mass fluxes are continuous where the void wave stops (j_g = 0). The state is used only when its own
    ! spectrum also has two incoming characteristics; otherwise the data are still insufficient and refused.
    character(len=16) :: outlet_backflow = 'REFUSE'
    ! round 27.2: GAS_RESERVOIR (connection exposed to the separator gas, needs a gas limit of the riser drift relation)
    ! and LIQUID_RESERVOIR (submerged connection, ideal liquid reservoir; pressure = separator pressure + the liquid
    ! head outlet_liquid_head_m above the connection): kinematic Godunov coupling, module_boundary_conditions
    real(wp) :: outlet_liquid_head_m = 0.0_wp
    ! round 27.2: 'REFUSE' (default) | 'REPLAY': restart from a state generated with another riser drift relation
    character(len=8) :: restart_closure_change = 'REFUSE'
    ! round 27.2: 'LINEAR' (default) | 'EXPONENTIAL': Newton update of a decreasing liquid mass (evanescent liquid)
    character(len=12) :: newton_liquid_update = 'LINEAR'
    ! round 27.2: 'OFF' (default) | 'LIMITED': donor-cell bound of the liquid flux at interior faces (evanescent liquid)
    character(len=8) :: liquid_flux_positivity = 'OFF'
    ! Round 27.3 (opt-in, EXPERIMENTAL): 'OFF' (default) | 'MIRROR_SLUG'. Junction faces whose riser trace carries
    ! gas DOWN (u_g(U_M) < 0) transmit it into the pipe (reverse of H4, t1s_reverse); the sealed configurations are
    ! admissible while u_g(U_M) >= 0 (shock speed of the kinematic wave) instead of lambda2(U_M) > 0. A single-phase
    ! liquid pipe state receives the gas with the mirrored Bendiksen relation (closure BENDIKSEN_MIRROR).
    character(len=12) :: junction_gas_reversal = 'OFF'
    ! Round 27.5: scale of the gas rows of the H7R solve. 'GAS' (default): max(|Fg|); 'MIXTURE': max(|Fg|, |F1|)
    character(len=8) :: junction_h7r_scale = 'GAS'
    ! Round 27.6 (diagnostic, opt-in): 'OFF' (default) | 'BARNEA1991'. Every junction wave-curve state with a complex
    ! spectrum (code -7) is classified with the interfacial-stability criteria of the stratified equilibrium (inviscid and
    ! viscous Kelvin-Helmholtz, Barnea & Taitel 1992 eqs. [12]-[14]; Taitel & Dukler 1976 eq. [25]) and written to
    ! stratified_stability_events.csv. The solution is not changed.
    character(len=16) :: stratified_stability = 'OFF'
    ! Round 27.6 (opt-in, EXPERIMENTAL): 'LINEAR' (default) | 'MONOTONE' interfacial-velocity transition of the
    ! stratified closure (module_closure_law, ui_transition_id). Changes the closure: not a numerical option.
    character(len=16) :: interfacial_velocity_transition = 'LINEAR'
    ! Round 22 (opt-in): CELL (default) | ROBUST. The Rankine-Hugoniot reconstruction of a tracked cell solves
    ! one scalar equation g(m_S) = 0 for the momentum of the two-phase part by secant iterations started at
    ! the momentum of the cell average. That starting value is not a state of the two-phase part: for a
    ! mostly liquid cell it gives the two-phase part (about half the density) twice the velocity, which can
    ! fall in the gap of a discontinuous closure (Bendiksen at Fr_j = 3.5: no velocity pair satisfies either
    ! branch), and the reconstruction was reported as non-existent (status 6204) although its root exists.
    ! ROBUST: when the start is not evaluable the next evaluable one of (1-alpha) m, (1-alpha) m/2, 0 is used
    ! (the two-phase part with the liquid velocity of the cell, half of it, at rest); an iterate that is not
    ! evaluable is halved towards the last evaluable one (at most 40 times). The equation, its tolerance
    ! and the accepted root are unchanged; a failure is still reported when no evaluable path reaches it.
    character(len=8) :: front_split_start = 'CELL'
    ! Round 23 (opt-in, BDF2 with tracked fronts): NONE (default) | RESTART. The conservative remap at a face crossing
    ! corrects, in one step, the flux error of the step in which the front crossed the face: an impulse, not a rate.
    ! The BDF2 history g (U^n - U^{n-1}) extrapolates it into the next steps (non-monotone void peak behind the riser
    ! head, growing with the number of crossings). RESTART takes the next step with backward Euler after any crossing.
    ! (Round-23 variant SHIFT, the remap added to U^{n-1}, made the peak worse and was removed.)
    character(len=8) :: bdf2_remap_history = 'NONE'
    ! Round 23 (opt-in): PSI (default) | EXACT: derivative of the LIMITED gas flux (see module_simulate_pipe_riser)
    character(len=8) :: gas_flux_jacobian = 'PSI'
    ! Round 23 (opt-in): tabulated inlet gas mass flow (s, kg/s) and separator pressure (s, Pa); '' = constant deck values
    character(len=512) :: inlet_gas_table = ''
    character(len=512) :: separator_pressure_table = ''
    ! Round 23 (opt-in): NONE (default) | EQUILIBRATED: diagonal row/column scaling of the Newton linear system
    character(len=12) :: newton_linear_scaling = 'NONE'
    ! Round 24 (opt-in): lumped equipment at the domain boundaries, coupled implicitly through the boundary fluxes
    ! (see module_feed_contracts). separator_model: CONSTANT (default, prescribed nPs) | DYNAMIC (rigid vessel,
    ! isothermal ideal gas, gas valve to separator_downstream_Pa, liquid level control with time constant
    ! separator_level_tau_s; 0 = ideal level control). gas_feed_model: CONSTANT (default, prescribed mug) | VALVE
    ! (restriction from a reservoir at constant feed_pressure_Pa) | VOLUME_VALVE (volume feed_volume_m3 filled at the
    ! constant supply mass flow of the deck, emptied through the restriction). Valve coefficients follow from the
    ! equilibrium of the deck (mean gas mass flow at Ps and at the reference inlet pressure); SI units.
    ! Round 24 (opt-in): WAVE (default: bound speed max(wave speed, |u_g|)) | GAS (max |u_g| of the two face states)
    character(len=8) :: gas_flux_bound_speed = 'WAVE'
    character(len=12) :: separator_model = 'CONSTANT'
    real(wp) :: separator_volume_m3 = 0.0_wp, separator_liquid_m3 = 0.0_wp, separator_level_tau_s = 0.0_wp
    real(wp) :: separator_downstream_Pa = 101325.0_wp, separator_temperature_K = -1.0_wp
    character(len=12) :: gas_feed_model = 'CONSTANT'
    real(wp) :: feed_pressure_Pa = 0.0_wp, feed_volume_m3 = 0.0_wp, feed_temperature_K = -1.0_wp
    real(wp) :: feed_ref_inlet_Pa = -1.0_wp, valve_gamma = 1.4_wp
    ! Round 25 (opt-in, separator_model='CRANFIELD'): top separator S104 (vertical cylinder with semi-ellipsoidal ends,
    ! Montgomery 2002 p. 53) with PID level control of the liquid valve V126, gas line S104 -> S101 and the three-phase
    ! separator S101 (gas inventory, PI pressure control of the vent valve to separator_downstream_Pa). Geometry defaults
    ! = Montgomery 2002; every control/valve/volume parameter has no default (unset = -1 or -huge: refused by main).
    real(wp) :: cran_s104_diameter_m = 0.5_wp, cran_s104_height_m = 0.5_wp, cran_s104_head_m = 0.0762_wp
    real(wp) :: cran_level_zero_m = -1.0_wp, cran_level_span_m = 0.5_wp, cran_level_sp = -1.0_wp
    real(wp) :: cran_lc_kp = -1.0_wp, cran_lc_ti_s = 0.0_wp, cran_lc_td_s = 0.0_wp, cran_lc_tf_s = 0.0_wp
    real(wp) :: cran_lc_tt_s = 0.0_wp, cran_lv_tau_s = 0.0_wp, cran_lv_open_eq = -1.0_wp, cran_ret_dz_m = -huge(1.0_wp)
    real(wp) :: cran_gasline_dp_Pa = -1.0_wp, cran_s101_gas_m3 = -1.0_wp, cran_pc_kc_perbar = -1.0_wp
    real(wp) :: cran_pc_ti_s = 0.0_wp, cran_pc_tt_s = 0.0_wp, cran_pc_tau_s = 0.0_wp, cran_pc_open_eq = -1.0_wp
    ! dimensional data of the deck used by the lumped models (set by main)
    real(wp) :: eq_Rg = 0.0_wp, eq_Tgas = 0.0_wp, eq_pin_steady = 0.0_wp
    real(wp) :: outlet_reservoir_alpha = -1.0_wp
    ! Round 20 (opt-in): FLOOR (default: gas residual over max(U2_old,1e-7)) | FLUX (over the gas
    ! content and throughput of the cell in the step, no floor)
    character(len=12) :: gas_residual_scale = 'FLOOR'
    ! Round 20 (opt-in, write-only): global_balance.csv, independent balance of liquid mass, gas
    ! mass and momentum per accepted step (inventories, boundary fluxes, sources, bookkeeping).
    logical :: global_balance = .false.
    ! Round 18 (opt-in; needs junction_front='SUBCELL', gas_flux_positivity='LIMITED' and the
    ! Bendiksen riser closure, whose void wave is a contact discontinuity): 'HEAD' follows, inside
    ! the riser, the gas penetration front of the blowout (mixture below, liquid above) with the
    ! same sub-cell reconstruction and conservative remap as the pipe front. The gas tail left by
    ! the seal is NOT tracked: it is a continuous ramp, not a discontinuity.
    character(len=12) :: riser_front = 'OFF'
    ! Round 18 (opt-in): start of the root search of the gas-transmitting junction solution (H4).
    ! 'CELL' (default): z = sqrt(alpha) of the riser cell; if that inner problem is not solvable the
    ! face fails. 'EXPAND': when it is not solvable and alpha of the riser cell is below 1e-6
    ! (evanescent gas), the search starts from the first solvable z of 1e-3 * 4**k. Same equations.
    character(len=12) :: junction_h4_start = 'CELL'
    character(len=16) :: closure_selection = 'FIXED'
    character(len=16) :: burr_criterion = 'TAITEL_DUKLER'
    integer(i4) :: closure_pipe_drift = 3
    integer(i4) :: regime_max_updates = 4
    ! Round 13 (experimental): time discretisation. 'BE' (legacy backward Euler) or 'BDF2'
    ! (variable-step BDF2; first step, restarts and changes of junction configuration use BE).
    character(len=8) :: time_scheme = 'BE'
    ! Round 13 (experimental, BDF2 with a frozen dissipation only): state at which the frozen
    ! dissipation is evaluated. 'EXTRAPOLATED' = U^n + r (U^n - U^{n-1}) (second order);
    ! 'OLD' = U^n (first-order lag, as in BE).
    character(len=16) :: bdf2_dissipation = 'EXTRAPOLATED'
    ! Round 21 (opt-in): EXTRAPOLATION (default: BDF2 when U^n + r(U^n-U^{n-1}) > 0 for both masses)
    ! or HISTORY (BDF2 when the history term (1+g)U^n - g U^{n-1} >= 0, exact zeros allowed)
    character(len=16) :: bdf2_admissibility = 'EXTRAPOLATION'
    ! Round 21 (opt-in): NONE (default, first-order Roe) | MUSCL (limited linear reconstruction of the
    ! conservative variables on regular faces) and its limiter MINMOD (default) | VANLEER | MC
    character(len=8) :: spatial_reconstruction = 'NONE'
    character(len=8) :: muscl_limiter = 'MINMOD'
    ! Round 13: low-order words of U1 read from a 4-column initial_u_file (u1_storage='DELTA').
    real(wp), allocatable :: u1_lo_init(:)
    real(wp) :: junction_seal_alpha0_threshold = 1e-10_wp
    ! Opt-in integral momentum balance output (momentum_ledger.csv), round 20261122.
    logical :: momentum_ledger = .false.
    character(len=20) :: dissipation_mode = 'LAGGED'
    character(len=16) :: newton_globalization = 'LINE_SEARCH'
    real(wp) :: output_interval_s = 1.0_wp
    real(wp) :: field_interval_s = 30.0_wp
    real(wp) :: perturbation_amplitude = 0.01_wp

    ! Reduced absent-inventory operator is opt-in; historical mixed path is unchanged.
    real(wp)::checkpoint_interval_s=60._wp
    character(16)::boundary_method='LEGACY'
    character(16)::single_phase_mode='STRICT',source_scheme='POINT'
    integer::outlet_reservoir_phase=0 ! 0 unspecified; 1 liquid; 2 gas (pure reduced model only)
    real(wp)::CA=0
    real(wp),allocatable::z_faces(:),z_quadrature(:,:) ! SI geometry, not a pressure correction

    ! --- geometry/physics
    real(wp) :: Lr = 0.0_wp
    real(wp) :: Lp = 0.0_wp
    real(wp) :: D_H = 0.0_wp
    real(wp) :: AREA = 0.0_wp
    real(wp) :: eps = 0.0_wp
    real(wp) :: G = 0.0_wp
    real(wp) :: beta = 0.0_wp

    ! --- dimensional material props used in closure/source
    real(wp) :: mu_g = 0.0_wp
    real(wp) :: mu_l = 0.0_wp
    real(wp) :: sigma = 0.0_wp

    ! --- nondimensional sound speeds and reference states
    real(wp) :: nCg = 0.0_wp
    real(wp) :: nCl = 0.0_wp
    real(wp) :: nrho_l0 = 0.0_wp
    real(wp) :: nP_l0   = 0.0_wp
    real(wp) :: nPs     = 0.0_wp
    real(wp) :: nPb     = 0.0_wp

    ! Explicit resolved inlet contracts; historical objects retain mass mode.
    character(len=16)::liquid_inlet_basis='MASS',gas_inlet_basis='MASS'

    ! --- nondimensional inlet mass flows
    real(wp) :: mul = 0.0_wp
    real(wp) :: mug = 0.0_wp

    ! --- nondimensional superficial velocities (for logging / BC reference)
    ! These are returned by adimensionalizar() in module_solver_utils.
    real(wp) :: njl = 0.0_wp
    real(wp) :: njg = 0.0_wp

    ! --- scaling factors (Python: omega_*)
    real(wp) :: omega_u   = 1.0_wp
    real(wp) :: omega_rho = 1.0_wp
    real(wp) :: omega_P   = 1.0_wp
    real(wp) :: omega_t = 1.0_wp     ! time scale [s] (dim -> nd: t_nd = t_dim/omega_t)

    ! --- time integration
    real(wp) :: CFL = 0.95_wp
    real(wp) :: T   = 0.0_wp
    real(wp) :: dt_min    = 1.0e-9_wp   ! hard floor (machine/robustness)
    real(wp) :: dt_max    = -1.0_wp     ! computed from T (suggested: T/10)
    real(wp) :: dt_start  = -1.0_wp     ! initial guess (suggested: 0.01*T)
    real(wp) :: cfl_target = 5.0_wp     ! default implicit CFL if CFL<=0
    integer(i4) :: iter_cfl_switch = 900000

    ! --- Jacobian quality / Newton robustness
    logical :: jac_dissipation_fd = .false.   ! include FD d|A|/dU * dU correction in Roe flux Jacobian
    real(wp) :: jac_dissipation_fd_eps = 1.0e-6_wp
    logical :: debug_dfduj_check = .false.
    integer(i4) :: debug_dfduj_cell = 0
    real(wp) :: debug_dfduj_eps = 1.0e-6_wp


    ! --- Roe/quad
    integer(i4) :: quad_points = 3
    integer(i4) :: interface_buffer_cells = 2


    ! --- reconstruction control
    logical :: use_muscl = .false.
    ! --- boundary condition safety
    real(wp) :: bc_min_value = 1.0e-12_wp

    ! --- initial conditions (extended with ghosts)
    real(wp), allocatable :: U0(:,:)     ! (N,3)
    real(wp), allocatable :: vns(:)      ! (N)
    real(wp), allocatable :: thetav(:)   ! (N)
    real(wp), allocatable :: cell_width(:) ! (N), dimensionless TRUE FV widths
    real(wp), allocatable :: face_positions(:) ! physical faces, 0..nphysical
  end type sim_config_t

  public :: first_physical_cell, last_physical_cell

contains

  pure integer(i4) function first_physical_cell(cfg) result(k)
    type(sim_config_t), intent(in) :: cfg
    k = cfg%num_dummy_cells + 1
  end function first_physical_cell

  pure integer(i4) function last_physical_cell(cfg) result(k)
    type(sim_config_t), intent(in) :: cfg
    k = cfg%nCells - cfg%num_dummy_cells
  end function last_physical_cell

end module module_config
