# ss1_mesh_20261123: tools and evidence for round 7 (SS1 mesh, seed, H7 floor)

Report: [docs/PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md](../../../docs/PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md).
Raw data: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/` (`RES`), on machine `BRJGSD461043`.

| File | Use |
|---|---|
| `make_deck.py BASE OUT k=v ...` | Derives a deck by explicit overrides and records them in a header comment. Round 10 fix: comment lines are never edited. Before it, re-deriving a derived deck put `out_dir`/`initial_u_file`/`time_dim` into the provenance comment and kept the old body values. Audit: round-10 report §11 |
| `run_case.sh NAME WALL k=v ...` | Case derived from the round-6 deck `T95_dt0.125_j2` (T1 + LIQUID_BRIDGE + IMPLICIT), run under `run_guarded.py`; refuses existing run folders |
| `after.sh PATTERN CMD...` | Runs CMD after no process matches PATTERN (use `[d]ecks/...` so it does not match itself) |
| `chain_n401.sh` | N401 chain (steady state → IC → transient); stopped for cost this round |
| `ckpt_to_u.py CKPT OUT` | Physical-cell U of a checkpoint as `initial_u_file` (bitwise round trip) |
| `prolong_u.py` | Interpolated starting guess for a finer steady state (not used by any result) |
| `lin_case.sh N` | Semi-discrete linearization around the N-mesh discrete steady state (`PRIMS_LINEARIZATION_OUT`) |
| `linear_spectrum.py OUT bin...` | Eigenvalues of J_LAG and J_FULL in 1/s, rightmost modes, steadiness |
| `monitor_compare.py` | Compares monitors at equal physical times; first seal, minima of the base gas flow |
| `interval_metrics.py` | SEAL→SEAL intervals; Δp at the riser base (B_SS1 definition) and at the inlet |
| `geometry_audit.py` | Widths, inclinations and catenary angle per mesh |
| `repro_compare.py` | Cross-machine reproducibility of a monitor |
| `h7_floor_prototype.py` | Independent prototype of the H7 residual floor (unknowns ρ, ρ − ρ_ref, p) |
| `steady_case.sh N` | Round 8: discrete steady state by Newton on L(U) = 0 (`PRIMS_STEADY_NEWTON_OUT`) and the analytic linearization (`PRIMS_LINEARIZATION_KIND=ANALYTIC`) |
| `spectral_audit.py` | Round 8 P0.1: σ_max(h), bands, hyperbolicity, frozen-coefficient σ_∞, spectrum without sources, mode tracking by shape (MAC), FD validation |
| `modal_projection.py` | Round 8 P0.4: projection of the physical seed on the unstable modes (left eigenvectors) |
| `rejected_to_u.py`, `face_failure_case.sh` | Round 8 P0.2: face scan of the accepted state and the rejected proposal (`PRIMS_FACE_SCAN_OUT`) |
| `newton_probe_case.sh` | Round 8 P0.2: Newton of the rejected step, junction face per iterate and along x + λ dx (`PRIMS_NEWTON_PROBE_*`) |
| `gscan_case.py` | Round 8 P0.2: picks state pairs and summarizes g(z) scans with the failing elementary stage/code (`PRIMS_GSCAN_*`) |
| `plot_temporal_pyvista.py` | Round 8: PyVista time series (Chart2D + Matplotlib), 3-D view of the 1-D model, GIF/MP4, events CSV/JSON |
| `chexal_alpha_scan.f90` | Round 9 P0.1: log-alpha scan of point_state, A, curve field phi, Chexal C0/Vgj and the closure derivative status at real junction states |
| `chexal_asymptotic_check.py` | Round 9 P0.1: 60-digit mpmath comparison (independent transcription), exponents, derivative-test failure rate per decade |
| `alpha0_fixture_tests.sh` | Round 9 P0.2: frozen failure fixtures with junction_seal_alpha0 DIRECT vs ASYMPTOTIC |
| `muscl_prototype.py` | Round 9 P1.1: isolated implicit MUSCL prototype (order, conservation, hydrostatic catenary, shock) |
| `cs_fixture_tests.sh` | Round 10 P0.1–P0.3: frozen failure fixtures with `chexal_derivative` FD/COMPLEX_STEP × `junction_seal_alpha0` DIRECT/ASYMPTOTIC (α\* 1e-8…1e-14) |
| `fanning_audit.py` | Round 10 P0.4: 50-digit side limits, derivatives and log-slope of the implemented Fanning law at Re = 2000 and 2300 |
| `piecewise_fixture_tests.sh` | Round 10 P0.5: H4 fixture with `junction_t1_acoustic_curve` LINEAR vs PIECEWISE (81-state family and Newton probe) |
| `PRIMS_ASSEMBLY_FAIL_OUT=FILE` (solver env) | Round 10 P0.3: appends every `assemble` failure (status, index, stage, last face-difference attempt `face_diff_last`). Write-only diagnostic |
| `deck_audit.py [--all] BIN OUT ROOT...` | Round 11 P0.1 (`--all`, round 12: every derived deck, also single-derived): every re-derived deck read by the SOLVER (`PRIMS_PARSE_ONLY_OUT`): requested vs effective values, lost keys, sha256 |
| `test_make_deck.py` | Round 11 P0.1: derivation tests (re-derivation, duplicates, manifest) and, with a built binary, the values the solver reads and `PRIMS_REFUSE_EXISTING_OUT` |
| `chexal_cs_branch_test.f90` + `.py` | Round 11 P0.2: complex-step Chexal derivative branch by branch (both sides of every switch, α → 0⁺, inclinations, extremes, directions) against 60-digit `coeff`, plus the solver path `chexal_derivatives_si` (CS and FD) |
| `roe_audit.py` | Round 11 P0.3: 50-digit eigendecomposition, R\|Λ\|R⁻¹ vs the solver's \|A\|, scaled cond(R), secant defect (`PRIMS_ROE_AUDIT_OUT`) |
| Solver env hooks (round 11) | `PRIMS_PARSE_ONLY_OUT` (effective namelist, no run); `PRIMS_REFUSE_EXISTING_OUT=1`; `PRIMS_JACOBIAN_CHECK_OUT` (+`_CELLS`, `_REL2`, with `PRIMS_NEWTON_PROBE_OLD/DT`); `PRIMS_ROE_AUDIT_OUT`; `PRIMS_PIECEWISE_EVENTS_OUT` (+`_ALL=1`) |
| `dt_delay_analysis.py LINA.bin OUT L=RUN...` | Round 12 P0.3: modal amplitude of the dominant unstable mode from field snapshots, backward-Euler factors with the accepted step history, first trough of G_g\*, first SEAL |
| `pressure_delta_test.f90` + `.py` | Round 12 P0.4: pressure recovery with U1 as one double vs hi + lo against a 60-digit reference |
| `muscl_flow_equilibrium.py` | Round 12 P1.2: isolated prototype, steady NON-ZERO flow on the catenary (truncation order, discrete equilibrium, limit m → 0) |
| `preflight.py`, `run_preflight.sh`, `test_preflight.py` | Round 13 P0.4: mandatory preflight (intended vs solver-read values, duplicated fields, overwrite risk) and JSON manifest of every run; the only launcher of new runs; 16 tests |
| `picard_operator.py DUMP U OUT dt...` | Round 13 P0.3: iteration matrix B = -J_lag^-1 G of the Picard dissipation update from `PRIMS_PICARD_OPERATOR_OUT` (spectral radius, norms, conditioning, non-normality, any dt) |
| `delta_pressure_chain_check.py OUT` | Round 13 P0.1: 60-digit checks of the DELTA storage (two-sum, dU1 vs d rho_l, pressure) and of the chain rule behind `junction_seal_ijac_u2='PRESSURE'` |
| `countercurrent_mechanistic.py OUT [PNG]` | Round 13 P1.3: prototype of the relative-motion equilibrium closure (separated flow) and of the Bendiksen drift flux at the state where CHEXAL_1992 refuses |
| `muscl_equilibrium_flow.py OUT` | Round 13 P1.4: isolated prototype; equilibrium-compatible MUSCL reconstruction with flow, gravity and friction (MEQ) |
| `plot_velocity_maps.py OUTDIR L=RUN...` | Round 13: space-time maps of u_l and u_g and the approach to liquid flow reversal |
| `binary_audit.py R13_DECKS R13_RUNS R14_RUNS OUT` | Round 14 P0.1: executable behind every manifest (hash -> development stage), bitwise comparison with the re-runs of the final binary, classification VALID / REPRODUCED / EQUIVALENT / INVALID / NOT_VERIFIED |
| `bendiksen_limits.py OUT.json [RUN]` | Round 14 P0.3 / P1.1: 40-digit limits of the Bendiksen drift flux (alpha -> 0, singular alpha_c, eigen-structure, Froude switch gap, liquid-reversal line, countercurrent states) and closure residual of the solver states of a run |
| `plot_lax_margin.py OUT.png OUT.json L=LOG...` | Round 14 P0.5: Lax margin lambda_2(U_L1) - s of the H7 front from `PRIMS_SEAL_LAX_OUT` logs |
| `reseal_analysis.py OUT.json OUT.png L=RUN...` | Round 14 P1.2 / P1.3: junction events, re-seal after the first penetration, cycle measures, mass balance, backward-Euler steps of the hybrid BDF2 by reason / configuration / phase (`bdf2_steps.csv`) |
| Solver env hooks (round 14, write-only) | `PRIMS_SEAL_WAVE_OUT` (every 1621 refusal of the seal face: test site, front speed, eigenvalues of the star states, both face states); `PRIMS_SEAL_LAX_OUT` (per accepted step: configuration, front speed, Lax margin of the H7 front, alpha and u_g of U_L1); `bdf2_steps.csv` (written by every BDF2 run: method of each accepted step and why) |
| Solver env hooks (round 12) | `PRIMS_JACOBIAN_FWD_OUT` (+`_U2MAX`; forward differences h ≫ U2 and J·v actions, with `PRIMS_NEWTON_PROBE_OLD/DT`); `PRIMS_FULL_RESIDUAL_OUT` (fully implicit residual of each accepted state) |
| Solver options (round 12, all opt-in) | `u1_storage='DELTA'`; `dissipation_mode='PICARD'` (needs `newton_jacobian='ASSEMBLED'`, raise `newton_max`); `junction_seal_ijac_u2='PRESSURE'`; `junction_t1_acoustic_substeps<0` (RK4 cross-check, diagnostic) |
| `chexal_ref.py` | Round 15 P0.1: two independent references of Chexal-Lellouche (air-water): `paper_eval` (1992 article, equation numbers in comments) and `pclv_nemoto` (port of the EPRI-PCLV listing of Nemoto 2008, App. C); float or 40 digits |
| `chexal_probe.f90` | Round 15: read-only stdin driver of `module_chexal_1992` (coefficients, velocity recovery, CCFL) |
| `chexal_reference_compare.py PROBE OUT.json [DIR]` | Round 15 P0.1: 34 244 states, module against both references, with the classification of every disagreement |
| `chexal_reversal.py PROBE OUT.json OUT.png [DIR]` | Round 15 P0.2: liquid reversal at the frozen state of the 1071 refusal (C3 layer, recovery band, solver status against U3) |
| `chexal_qualification.py FIELDS OUT.json OUT.png [DIR]` | Round 15 P0.4 / P0.5: dH/dj identity, uniqueness, phase limits, hyperbolicity and kinks; riser-averaged coefficients (Nemoto) on a frozen state and at steady state |
| `front_analysis.py R14_DIR OUT.json OUT.png` | Round 15 P1.1: flooded length of the last pipe cell from `PRIMS_SEAL_LAX_OUT` logs (N51 against N101), Burr Eq. (15) margin |
| `burr_criterion_geometry.py OUT.json [OUT.png]` | Round 16 P0.1 / P0.2: circular stratified geometry against direct integration (40 digits) and the three variants of the stratified -> non-stratified criterion (PRINTED, BURR53, TAITEL_DUKLER) |
| `regime_analysis.py OUT.json OUT.png L=RUN...` | Round 16: junction events, base pressure, gas flux through the junction face and extent of the non-stratified pipe zone (`regime.csv`) |
| `regime_animation.py RUN OUT.gif T0 T1 DT [CONS.json]` | Round 16: animation of alpha along pipe and riser with the closure of every pipe cell; optional mass-balance check from `conservation.csv` |
| Solver option (round 16, opt-in) | `closure_selection='DYNAMIC_BURR'` with `burr_criterion` (`TAITEL_DUKLER`, `BURR53`, `PRINTED`), `closure_pipe_drift` (2..7) and `regime_max_updates`; writes `regime.csv` |
| `subcell_front_analysis.py OUT.json OUT.png RUNS [REF=RUN] LABEL=ID...` | Round 17: events of the tracked pipe front, position against the Rankine-Hugoniot integral and the liquid balance of Balino (2010), jump residuals, Lax margin, junction gas flux, mass balance (`front.csv`, `monitor.csv`) |
| Solver option (round 17, opt-in, experimental) | `junction_front='SUBCELL'`: sharp liquid front tracked inside the pipe (sub-cell reconstruction, liquid cells, conservative remap at face crossings); `front_init_cell`, `front_init_offset` for restarts; writes `front.csv` |
| `cycle_analysis.py OUT.json OUT.png RUNS LABEL=ID...` | Round 18: severe-slugging cycles from `front.csv` and `monitor.csv` (period, sealed time, maximum liquid penetration, pressure amplitude, mass balance), against the published references (reported, never fitted) |
| `tail_wave_structure.f90` | Round 18: characteristic structure of the riser void wave with the Jacobian of the solver (nonlinearity of every field, integral curve to pure liquid, Rankine-Hugoniot liquid state); link against the unit-test objects |
| Solver options (round 18, opt-in) | `front_momentum_jump='RANKINE_HUGONIOT'`, `gas_flux_positivity='PROBE'|'LIMITED'` (writes `gas_flux_limiter.csv`), `newton_gas_update='EXPONENTIAL'`, `boundary_jacobian_u2='FORWARD'`, `riser_front='HEAD'` (writes `riser_front.csv`), `junction_h4_start='EXPAND'` |
| `collect_evidence.sh` | Copies light evidence from `RES` into `evidence/` |
| `evidence/` | Decks, statuses, guard records, compressed monitors, analyses, spectra and environment |

Runs prefixed `INVALID_` or `ABANDONED_` are not evidence. Their notes say why. The same holds for
`runs/CSPWA_P250_N201.overwritten_by_probe_20261123`: only its `run_status.txt` and `GUARD_STATUS.json`
are original (see its README).
