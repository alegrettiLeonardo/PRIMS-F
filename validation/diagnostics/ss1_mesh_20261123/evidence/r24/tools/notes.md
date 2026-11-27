# R24 working notes (do not lose after compaction)

## Operations
- WSL rebooted 06:25 27/11; C: 24 GiB free (pagefile back to 11.4 GB); VHDX weg-linux 247 837 229 056 B = 230.8 GiB
  (unchanged since R23 -> compaction NOT executed); ext4 used 189-194 GiB -> ~42 GiB VHDX slack (writes reuse it).
- Windows commit charge ~40-42 GB of 43.5 GB limit at 06:50 (little commit headroom: new commit grows pagefile).
- P-1.1 backup: artifacts/primsf-r24-20261127/backup (214 MB): all-refs bundle (16 refs, 23 worktree HEADs all
  restorable), r23-essential.tar.gz (2680 files, members verified streamed vs sources), scratchpad r22-r24,
  reference PDF hashes, UNPROTECTED_RAW lists (r23 1.63 GB in 159 files; older rounds listed). verify log PASS
  (logs/verify-20261127T063909.log). Restore test repo: RES/r24/restore_test/repo.git (kept, ~130 MB).
- P-1.2 incident 26/11: NTFS Operational events: 14:53 summary pagefile 11.18 GB, free 23.14-23.82 GB;
  15:51:43 event 141 disk full, Process rustc.exe, free 5 432 614 912 B = reserved storage 5 428 375 552 B (user
  free 0), pagefile 27 807 973 376 B; 15:52:34 event 141 Process System; 15:53:14 summary free 0..23.16 GB, pagefile
  25.90 GB; 16:53 pagefile 20.56; 18:53 11.18 GB. => PROVEN: pagefile +16.6 GB (11.18 -> 27.81 GB) within 14:53-15:51;
  rustc.exe (another session's Rust/Tauri build, artifacts/sbcalc-020/frontend/desktop/src-tauri/target: 1.76 GB
  written in the 16h hour = rebuild after the incident; 15:xx outputs overwritten -> amount not recoverable) was
  writing at the failure. R23 record: weg-linux VHDX +32 MB only; git pack 560 MB (other session); Ubuntu-24.04 VHDX
  13.7 GB then (14.35 GB now). Same pattern in the morning: 10:52 pagefile 26.02 GB, free down to 4.69 GB, chrome
  failed 10:58 (2 GB request). BITS/edge update jobs at 15:49-15:50 (small installers). Commit consumer not logged
  (no Resource-Exhaustion event) -> hypothesis: commit spike from concurrent Rust build + WSL VM + browsers.
- Montgomery 2002 thesis (Cranfield dspace) returned 403 to the fetch agent; direct download denied by the
  permission classifier -> NOT consulted (user may download it).
- OPERATIONAL DEVIATION: 10:01 smoke test (SM_SEP, SM_FEED; SM_C1 refused by preflight) ran 2 short runs with the 3
  campaign runs = 5 simultaneous runs for ~2 min (> limit 4). Afterwards slot.sh enforces the global limit.

## Facility (BBN 2010 section 6, p.650-653; data of Wordsworth et al. 1998, Cranfield riser test facility)
- water: 10 m3 storage tank (also receiver of return water); PD pump 35 m3/h, 6 bar max; centrifugal pump
  200 gpm, 15.2 bar max; magnetic flowmeters (between P1 and P3?). Case 2 Ql = 1.145 L/s (4.1 m3/h).
- air: reciprocating compressor 350 ft3/min FAD at 18 bar -> 2.57 m3 buffer vessel (air receiver, smooths compressor
  fluctuations) -> needle valve (controls gas flow) -> metering section (one of two turbine meters; P1,P2,T1,T2,FG1,
  FG2 in Fig. 9) -> mixing chamber -> loop.
- loop: 57.4 m pipeline, 2 in., inclined -2 deg; 9.9 m high 2 in. catenary riser; carbon steel sch 40 class 300.
- separator at the top of the riser: gas exits at the top of the vessel and is metered (FG3); liquid exits through
  an actuated valve at the base -> storage tank; level controlled by a DP sensor -> process controller -> actuator.
- instruments: 9 pressure transducers (2 air metering, 2 horizontal pipeline, 5 riser), gamma densitometer at riser
  base, 14 conductance probes, temperatures (4 riser, 2 gas metering, 1 pipeline, 1 top of separator); 1500 s at 10 Hz.
- nominal separator pressures 1/2/3 bar g; SS1 = Table 3 case 2: Ps 2.08 +- 0.03 bar a, T 19.7 +- 0.1 C,
  jg0 0.11 +- 0.01 m/s (standard), jl0 0.528 +- 0.008 m/s, SS1, dPexp 0.51 bar, alpha_p,exp max 0.55, Texp 85.6 s
  (FFT of P_b, MATLAB); sim BBN 80.4 s (-6 %), 0.22 bar, alpha_p 0.56, x_max 2.92 m.
- text p.653: "due to actuation of the control system, there were some fluctuations around the mean value of pressure
  at the separator ... the pressure oscillations at the pipeline interacted with the inlet flow systems, causing
  oscillations in the flowrate of air and water."
- BBN simulation inputs (p.654): mu_l 1e-3, mu_g 1.8e-5, rho_l 1000, Rg 287; L 57.4 m, **L_e = 0 m** (no buffer
  volume), beta 2 deg; Z 9.886 m, X 6.435 m, s_t 12.5463 m; D 5.25018e-2 m; eps 4.6e-5 m; N 51; 1000 s simulated.
  BBN model: separator pressure constant (boundary condition), gas mass flow constant.
- UNKNOWN (not in BBN; Wordsworth 1998 and Montgomery 2002 not available): separator volume/geometry, liquid level
  set-point, gas outlet restriction / pressure control, level controller type/gains, receiver pressure, needle valve
  opening, line volume valve->mixing chamber, mixing chamber volume, second-pump use.

## Digitized Fig. 10 (R23)
- Pb mean 2.999 min 2.601 max 3.134 p-p 0.533 bar a; Ps mean 2.074 min 2.019 max 2.131 p-p 0.112; Qg0 (std L/s)
  mean 0.246 min 0.201 max 0.348 (jg0 0.1135 m/s; Table 0.11+-0.01); Ql0 1.145 L/s. Qg0 peaks at Pb minima.
- 3 intervals between minima 80.2/83.4/84.0 (mean 82.5) vs FFT 85.6: FFT bin spacing 1/1500 Hz -> periods 1500/k:
  k=17 88.2 s, k=18 83.3 s; 85.6 not a bin of a 1500 s record (=> record ~1455 s with 17 cycles, or interpolation);
  half-bin uncertainty +-2.4 s. 3 intervals of a window are not the FFT of the whole record.
- Ps std 0.03 bar (Table) vs p-p 0.112 (window) consistent.

## R24 code (worktree, uncommitted so far)
- module_config: separator_model/gas_feed_model + params; main: namelist, validation, cfg, equipment_init, contract.
- module_feed_contracts: equipment state, nozzle_flow, separator_residual, feed_inlet_gas (in inlet_mass_fluxes),
  begin_step/set_attempt/snapshot/commit; separator_np returns sep_p_try when DYNAMIC.
- module_simulate_pipe_riser: bflux wrapper (secant on p_s, static condensation), set_attempt in assemble, snapshot
  after unperturbed boundary flux, begin_step before Newton, commit + coupled balance + equipment.csv after
  mass_inventory, restart block 'EQUIPv01', run_status lines. Codes 9712 no root, 9713 flooded, 9714 invalid,
  9721 feed reverse, 9722 feed no root (+3000 at the boundary stage).
- tests/test_equipment_lumped.f90 PASS 1605 checks: BE order 0.993, BDF2 2.012 (separator gas), level 0.993, feed 0.993.
- binary prims_f_r24a 2382f17b...
- smoke 414->440 s: SM_SEP balance max 3.4e-13 (l) 1.4e-15 kg (g); SM_FEED 2.5e-13 / 4.2e-16.

## Results so far (R24)
- P2.5 r24a: JA audit at 436 s: max rel 8.3e-7 (SEP) vs 1.4e-6 (C1); boundary cells 5.2e-9 (SEP) vs 7.9e-10 (C1), ref err
  1.8e-5 -> consistent. At 415 s the evanescent-gas column (U2 3e-22) of the outlet cell is at the FD reference floor
  in ALL cases (C1 2.8e-2, FEED 0.27, SEP 0.51 vs ref err 3-6e7) -> inconclusive there. Separator root tightened
  (4 eps / step stagnation; stalled secant > 64 eps refused) -> binary r24b 04f11881.
- P0.1 baselines/R23_SS1_BASELINE.json written (commits, binary hash, toolchain, option sets, fixtures, decks,
  tables, reference-run manifests).
- P4.1 (r24/analysis/p41/chexal_recovery.json/png): fixture 1071 state (alpha 0.4296, 16.85 deg from vertical,
  j 0.445): Chexal pclv: 47/73 evaluable, U3(jl) non-monotone (2 slope sign changes, slope -2.3e10 ... 9.1e26),
  3 roots at the fixture U3, void-wave speed 1.6e-6 ... 1.54 m/s -> recovery not a function. Bendiksen (BBN 2010
  eqs 32-36) and Montgomery (2002 p.151): monotone, 1 root, c_k 0.48-0.97 m/s. Wallis CCFL: sqrt(jg*)+sqrt(jl*) =
  0.164 << 0.7-1.0 -> far from flooding (refusal is constitutive, not physical). Literature: Ghiaasiaan et al. 1995
  NSE 119 (countercurrent air-water, 19 mm, 0-60 deg; coefficients not retrieved), Kobe 40 mm vertical CCFL,
  Bhagwat-Ghajar 2014 (cocurrent only), Kinoshita 2019 (rod bundles, jf >= 0). riser_front=HEAD requires
  closure_riser=2 -> Montgomery not usable with the working option set without new qualification.
- P0.2/P1.5 (r24/analysis/p15/bdf2_events.json): N51 BDF2+RESTART: BE steps 14.0/6.5/3.8 % (dt .125/.0625/.03125),
  EVENT restarts 399 per run = 66.5 per cycle independent of dt (head_cross_up 58.3/cycle, front cross 2.33+2.33,
  formation/vanish/head creation/exit 1.17); N101: head crossings 125/cycle, BE 10.1 % time; balance at event steps
  Ml <= 1.7e-13, Mg <= 7e-16 kg, momentum rel <= 1.3e-12 (all event types).
- commit 9046dd2 (code of r24c 6c5eb1a9); r24b 04f11881 (DOE binary; differs only in the BDF2 balance init).
- q25b (r24b): restart BITWISE BE and BDF2 (monitor, equipment, conservation, fields, boundary, junction_transmission,
  checkpoint); JA 436 s boundary 3.3e-10/3.9e-9, ref err <= 4.7e-4; coupled balance BE 5e-12/5e-15 kg; BDF2 from an
  R23 file without equipment block: constant bookkeeping offset 1.27e-3 kg (fixed in r24c, check cRS_F).
- unit suite (r24c sources): 38/39, test_junction_seal TIMEOUT (180 s, loaded machine) -> final run with --timeout 1500.
- P-1.4 guard test 1: interruption + resume BITWISE (monitor/conservation/fields/boundary/junction/checkpoint) but
  guard killed ITSELF (pkill -f matched its own args) before writing STOP -> guard24b.sh (kill only solver
  executables), production guard restarted with guard24b; test 2 (P14_GUARD_A2/B2) queued.
- P0.4: P04_9621_EXT (barotropic R22 robust + RESTART, BDF2 dt 0.015625) 130 -> 650 s COMPLETED, 15 rejections,
  6 cycles T 72.403 +- 0.004 s, 5 established (Poincare 3.4e-4), x_max 3.39 m, dP 0.267 bar, alpha_B 0.079,
  mass balance max 3.1e-10 / 2.6e-12 kg, per-step 1.7e-13 kg; BE 2.8 % of steps (EVENT 415, POSITIVITY 516).
- P3: F_N201 (BDF2/Roe RESTART N201) 78.488 +- 0.081, alpha_B 0.043 (Euler N201 0.041) -> no void peak;
  BDF2/Roe mesh 77.905/78.258/78.488 (order ~0.6). E_N51 dt .015625 partial 77.77.
- P2.2 fig10 audit: window 1201-1499 s; intervals 80.2/83.4/84.0; FFT bins of 1500 s record 88.2/83.3; Qg max 2.5-5.1 s
  before Pb min; Ps min 8.8-13.3 s after Pb min.
- P1.1 CAUSE (3625/9625 at 66.57 s, P11V FLUX from t=0): accepted state: pipe cells 50-51 liquid (U2 = 0 exactly,
  SUBCELL liquid cells), riser cell 52 U2 = 4.5e-293 (denormal), 53 1.9e-127, 54 9e-25. fields.csv: alpha of the first
  riser cell decays by ~1e21 per 0.5 s (1.3e-14 @59.6 s -> 1.2e-289 @66.57 s) = drain factor 1+beta dt/dx with beta ~
  sp (acoustic) of the LIMITED bound (beta = max(sp,|ug|)); default FLOOR run R0w_LIM18 stalls at alpha 1e-17..1e-32 and
  recovers. -> floating-point representability (underflow) of the evanescent gas tail, numerically drained at c_l by
  the positivity bound and resolved exactly by the FLUX norm; NOT nonexistence, NOT search failure of regular states.
  Frozen-state scans impossible: initial_u_file refuses exact zeros (non-positive phase mass).
  Fix candidate (opt-in, r24d 4daf6171): gas_flux_bound_speed='GAS' (beta = max |u_g| of the face states: still
  contains the upwind flux -> positivity kept; EXACT Jacobian already covers the velocity argument). Test P11W_FLUX_GAS
  (analysis/p11/runs) from t=0 to 130 s.
- P0.3 ablation (from t=0, all others on): -EXACT stops 60.23 s (9625 PREPARE); -FROZEN reaches 66.567 s (same 9625 as all
  four); -EQ 60.08 s NEWTON_GLOBALIZATION_FAILURE.
- P1.1 FIX TEST: P11W_FLUX_GAS (P11V + gas_flux_bound_speed='GAS', r24d) 0 -> 130 s COMPLETED (2419 steps, 112 rej),
  mass balance 3.9e-12 / 6.2e-14 kg; riser-base alpha 3.5e-13 at 30 s then penetration (cycle continues); limiter
  active in every step, 0.153 kg of gas transport altered by the bound (WAVE bound: compare). Qualification queued
  (p11x.sh): P11W_EXT to 650 s, P11X_FG (FLOOR+GAS), P11X_FW (FLOOR+WAVE reference).
- P3: Euler N51 dt 0.125/.0625/.03125/.015625 = 76.430/77.187/77.562/77.738 (order 1.09, Richardson 77.893);
  BDF2 RESTART (4 cycles) 77.702/77.905/77.969 (order 1.67, Richardson 77.998).
- D3_FEED (VALVE 4 bar, r24b): T 77.44 +- 0.06 (9 cycles 600-1414), Pb min 2.853 p2p 0.204, inlet gas p2p 5.3 %,
  gas max +0.4 s after Pb min (exp: 2.5-5 s before), riser liquid lost 19.4 %.
- D2_SEP (V 0.4, Vl 0.2, tau_L 30, choked valve, r24b): T 50.77 +- 0.04 s (15 cycles 600-1414), Pb min 2.935, p2p
  0.117 bar, riser liquid lost 13.3 %, Ps p2p 0.0245 bar, Ps max +0.25 s after Pb min, Ps min +36 s; Vg 0.197-0.202;
  coupled balance max 2.1e-10 / 2.0e-13 kg. -> passive separator compresses at blowout: STABILIZING (shorter, weaker).
- Experiment Ps phase: Ps max 7.6-12.0 s BEFORE Pb min (2.12-2.13 bar), falls during blowdown, min 8.8-13.3 s after
  (2.02-2.04), recovers by +25 s. Pb blowdown from ~-13 s to 0. => Ps falls DURING the blowdown in the experiment
  (deepening, as R23 C3) - incompatible with a passive fixed-restriction separator with slow level control; queued
  fast level control S_SEP_TAU10 (0.4/0.2, tau 10), S_SEP_TAU5_V0.2 (0.2/0.1, tau 5) (phase3.sh).
- A_T0_noSTR (FLUX+EXACT+FROZEN+EQ, LAPACK gas row) from t=0: COMPLETED 130 s (slow near 107 s: dt 4e-4, 44 rej) ->
  STRUCTURED (accurate |A| gas row) is what puts the evanescent riser-base gas under the active bound (c_l drainage);
  LAPACK zeroes that row below U2 1e-18 (another artefact). GAS bound removes the root cause.
- P1.1 PASS: P11W_EXT (FLUX + EXACT + FROZEN + EQ + STRUCTURED + GAS bound, Euler dt .0625 N51 barotropic) 0->650 s
  COMPLETED, 689 rej, 5 established cycles (Poincare 9.0e-4), T 72.79 +- 0.06 s (P04 BDF2 dt .015625 WAVE/FLOOR 72.40;
  R0w_LIM18 R18 deck 69.71), dP 0.268 bar, x_max 3.36 m, sealed 54.08 vs dM/mdot 54.02 s, mass balance 6.1e-11 /
  2.0e-13 kg, limiter-altered gas transport 0.886 kg (sum over faces). Bound effect alone: P11X_FG vs P11X_FW pending.
- D4_BOTH (r24b): T 50.91 +- 0.06 (15 cycles), Pb min 2.935, p2p 0.118, liq lost 13.2 %, Ps p2p 0.025, inlet gas p2p 3.3 %;
  ~ D2 (separator dominates; feed valve 4 bar neutral).
- 08:33 second disk drop (external, -5.6 GB, pagefile +1 GB): incidents/DISK_DROP_20261127T0833.txt; guard24c graded
  policy (PAUSE2: <= 2 runs under pagefile risk).
- DOE 2^2 final (600-1414 s): D1 77.19 +- 0.06 (9 cyc), p2p 0.2043, min 2.8530, liq lost 19.4 %; effects A(sep) T -26.48 s,
  p2p -0.0867, Pb min +0.0818, liq lost -6.16 pp, blowdown -0.62 s, Ps p2p +0.0248; B(feed) T +0.19, mg p2p +0.043;
  |AB| <= 0.06 s. D1 (r24b) == BCREF_E_N51 (r23) monitor rows 414-800 s bitwise. r24c vs r24b: solver outputs and
  equipment states bitwise; only cumulative balance columns differ (bookkeeping fix). cRS_F BDF2 coupled balance
  1.7e-11 / 3.7e-15 kg.
- P11X_FG (FLOOR + GAS) 650 s COMPLETED: T 72.789 = FLUX+GAS 72.792 (Pb identical 1e-4); P11X_FW (FLOOR + WAVE, same 4
  corrections) STOPS 69.69 s PREPARE_DISSIPATION -> the c_l drainage failure is not FLUX-specific; GAS fixes both.
  Limiter-altered mass: GAS 0.886 kg / 650 s vs WAVE 2.3e-6 kg / 70 s. A/B on isothermal baseline: G1_BCREF_GAS vs D1.
- P3.2: BDF2 RESTART N51 dt .015625 T 77.957 +- 0.055 (vs .03125 77.969: -0.012 s < dispersion) -> time-converged at N51:
  77.96-78.00 s; Euler 4 levels Richardson 77.893 (order 1.09). Agreement 0.07 s.
- 09:26 preventive stop killed S_SEP_TAU10 (1105 s), IND_T4C8 (249 s), H2_F_N101_dt0.03125 (136 s) [+ P14_GUARD_A3 at start].
  ~09:40 C: back to 18-19 GB (pagefile 15-20 GB), MAXRUN 4; phase5 started: final24 regression first (alone), then G1,
  resumes S_SEP_TAU10_R / IND_T4C8_R, sensitivity, IND_T4C11, S3_H_N201, ablations T100 noEQ/noSTR.
  TODO: H2 must be RESUMED (H2_F_N101_dt0.03125 -> new ID; phase5's plain rerun with the old ID will be refused);
  guard test A3 must be redone (A4). N401 dropped (compute budget). Final binary prims_f_r24_final (39c461a) = r24d.
- GIFs: analysis/fig_r24/ss1_3d_D1cycle_alpha.gif, ss1_3d_D4cycle_alpha.gif (+ timeseries png).
- FINAL REGRESSION (prims_f_r24_final, HEAD 39c461a): ALL PASS (unit 39/39; defaults bitwise 9 outputs; R13-R18 options;
  R18 baseline; Euler/BDF2 restart incl. refusals; ledger 4.2e-12; XF_BDF2_130 == r22f; DOE A/C == r21e; R23 P11V 30 s,
  DOE_C4 tables 444 s, T2_F BDF2 RESTART 60 s bitwise vs R23 runs).
- S_SEP_TAU10_R (tau_L 10, window 1110-1414): T 61.89 +- 0.02, p2p 0.164, min 2.902, Ps p2p 0.017, Ps max -1.1 s, Ps min
  -13.2 s relative to Pb min, liq lost 16 %. Faster level control -> less stabilizing; Ps still does not fall during the
  blowdown. Phase6 launched: H2 resume (H2_F_N101_dt0.03125_R) + guard test 4 (A4/B4 with guard24d).
- A_T100_noEQ: NEWTON_GLOBALIZATION_FAILURE at 100.15 s (EQUILIBRATED needed from 100 s too).
- P4.4 IND_T4C8 (BBN T4 case 8: Ps 2.69 bar, 17.8 C, jg 0.07, jl 0.29; constant BCs, Burr EOS, Euler N51) (resumed run
  249->1000 s): T 142.21 s (4 established cycles; r23_cycles double-counts a secondary dip -> use physics), dP 0.202 bar
  (gravity 0.196), x_max 2.45 m, alpha riser at min 0.19. BBN model: 137 s, 0.19 bar, x_max 2.32 m; experiment 109 s,
  0.68 bar, alpha_p 0.89. -> PRIMS-F == BBN model within 4 %; same experimental gap as SS1 (T +30 %, dP x0.3).
- P-1.4 PASS (test 4, guard24d test instance): simulated drop 20000 -> 5400 MB -> PREVENTIVE, killed only the test solver
  (pid recorded), guard survived and wrote STOP + sample; 3 production runs untouched; resume from restart_step6709 ->
  BITWISE vs uninterrupted reference (monitor, conservation, fields, boundary, junction, checkpoint), COMPLETED.
  Real event 09:26: production preventive stop killed 3 runs; resumed (S_SEP_TAU10_R, IND_T4C8_R, H2 resume).
- P4.4 IND_T4C11: T 146.3 s (5 est.), dP 0.291, x_max 3.46, alpha min 0.27; BBN 143/0.28/3.32; exp 126/0.71/0.71.
- 11:29 fourth external surge -7.7 GB (pagefile +5.4 GB): PAUSE2, no stop. incidents/DISK_DROP_20261127T1129.txt
- SENSITIVITY (window 600-1414 s unless noted): TAU120 T 47.23 p2p 0.109 lost 12.6 %; PR8 (choked) T 77.19 p2p 0.2043 =
  D1 (choked valve == constant flow); VOL (0.05 m3, 4 bar) T 77.50 p2p 0.204 gas p2p 5.4 %; TAU10 (1110-1414) T 61.89
  p2p 0.164; TAU0 (ideal level control, Vg 0.2 const) T 82.54 +- 0.10, p2p 0.296, Pb min 2.814, Ps p2p 0.076, Ps min
  -5.9 s / max +16 s, lost 22.4 % -> DESTABILIZING (towards experiment in T and dP, phase opposite: exp Ps max -8..-12,
  min +9..+13); V2 (2 m3, tau 30) T 69.81 p2p 0.180. => the sign of the separator effect depends on the level-control
  dynamics: slow level control (liquid accumulates, compresses gas at the slug) stabilizes; ideal control (Vg const,
  gas drained during the seal, Ps lower at blowout) destabilizes.
- BDF2/MUSCL RESTART N201 (S3_H_N201): 78.744 +- 0.033 (N101 78.729) -> mesh-converged with MUSCL; T_inf ~ 78.8 +- 0.1.
- G1 A/B: GAS bound T 78.46 vs 77.19 (+1.27 s), p2p 0.208 vs 0.204, 1105 rejections vs 1, 2x wall.
