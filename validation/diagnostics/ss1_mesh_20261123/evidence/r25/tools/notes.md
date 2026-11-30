# R25 working notes (read first after compaction)

Worktree ~/Documentos/PRIMS-F-ss1-mesh-20261123, branch implementation/ss1-mesh-muscl-countercurrent-20261123, HEAD ce88f12.
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123, Q=$RES/r25 (to create). Scratch: scratchpad/r25 (this dir).
R24 tools in scratchpad/r24 (guard24.sh = guard24d logic, slot3.sh, job.sh/rerun.sh/resume.sh in RES/r24).

## Montgomery 2002 (PDF)
- C:\Users\leonardoab\Downloads\Montgomery_Thesis_2002.pdf (and identical "(1)"), sha256 d5a5db2f701e28437cd67a4571d8f5b338b8f3d358dc350d082bbbb3105aaaf0,
  270 PDF pages; printed page = PDF index − 18 (p.47 = PDF 65). Text: scratchpad/r25/montgomery_txt/page_NNN.txt (pypdf), ch3.txt, sel1.txt.
- Rig = LAZY-S (not catenary): pipeline 57.4 m at −2°, 2" sch40 (ID 52.5018 mm App F), riser total height 9.982 m, length 18 m,
  coordinates Table 3.2 (p.53) / App F; top: 90° bend + 3 m horizontal → S104.
- S104 (p.53): vertical cylinder ID 0.5 m, main height 0.5 m, semi-ellipsoidal dished ends 0.0762 m each; level control
  Control and Readout 452+ PID, level from dP over separator height (dP1 IDP10, 0–4.905 kPa), manipulates outlet liquid
  via Masoneilan 35002 Camflex (V126); FL4 upstream of V126. Gas exits top (FG3 turbine 6–60 m3/h), liquid bottom;
  recombined post-metering, returned to S101. P9 separator pressure (0–13 barg), T4.
- Gas-space eq. 3.30: V_GS = A_s (h_LSMAX − h_LS) + V_EG (excess gas volume above level taps) — V_EG not given.
- S101 (p.48–49): three-phase separator, air separated, filtered, vented to atmosphere; pressure by Masoneilan 2700
  pressure controller + Masoneilan 35002 Camflex on outlet AIR flow; "controls the pressure of the Three Phase Facility
  and Test Section as a whole". Levels: two Masoneilan 12000 level controllers (interface + total level, weir) with
  Camflex valves. Min 0.5 barg needed in S101 (p.50). Volume NOT given in text (check Fig 3.2 image).
- p.59–60: P_S varied during bubble penetration and blowdown, caused by rapid liquid/gas deliveries + dynamic response of
  S104 level control and S101 pressure control; Fig 3.9: variation ≈ −0.1 bar, 5 % of mean P_S during SS1.
- p.72 step 7: S101 pressure controller "slow response"; setting adjusted to a gas flow close to expected to minimise it.
  Step 8: gas stopped, pressure held 10 min (controller test).
- Gas supply p.47–48: C101 Atlas Copco DR4, 600 m3/h FAD, 18 barg; T103 receiver 2.54 m3 (Montgomery); V113 needle valve
  chokes flow to the metering station (FG1 1–8 m3/h, FG2 6–60 m3/h; P1/P2, T1/T2 references); metering → mixing point.
  Buffer configuration: receiver reconnected AFTER the metering station (compressor → needle valve → meter → buffer).
- Eq. 3.32 (p.73): P_REC = 2 (P_S + 1.2) bar(a) — choked by ratio 0.5 of max downstream (meter station = P_S + 1.2 bar).
- Eq. 3.12 (p.63): inlet gas mass assumes NO accumulation between metering and test-section entrance.
- p.73–74: above 15 barg S101 level-valve action induced S104 pressure fluctuations large enough to cause blowdown →
  max operating 6 barg. Test pressures 2, 4, 7 bar(a); 140 tests.
- p.186 rec. 3: outlet BC in his code runs was constant pressure; actual = separator with PID level control → recommends
  separator models. p.192–193: model full system (supply + processing + controls).
- App C (p.226–228): operation documented by Das (2001) and Wordsworth (1998) → same Three Phase Facility.
- App F (p.250–252): Case A generic model: N2/water, ID 52.5018 mm, wall 10 mm, roughness 0.1 mm, liquid 0.422 kg/s,
  gas 7.423e-4 kg/s, 20.77 °C, outlet 2.064 bar(a) at riser outlet (x=10.02, y=9.982).

- BBN/Wordsworth catenary (R24 part_p21): SAME 57.4 m pipeline at −2°, ID 52.5018 mm; separator description (FG3, dP level,
  actuated valve) matches S104 → TRANSFER_HYPOTHESIS; T103 2.54 (Mont.) vs 2.57 m3 (BBN); BBN: inlet flows OSCILLATED
  ("pressure oscillations interacted with the inlet flow systems") → V113 NOT choked in Wordsworth tests, whereas
  Montgomery IMPOSED choking by Eq. 3.32 (his procedure) → feed NOT transferable.
- Fig 3.6 (PDF 70): riser enters S104 side near top; gas top → FG3 → joins liquid line below V126 → return to S101
  (via V117, Fig 3.1). S101 PC on vent V118 (+ manual V119); LCs on V120/V121. NRV103/104 check valves at mixing point.
- dP1 range 0–4.905 kPa = ρ g 0.5 m → level span = cylindrical 0.5 m (DERIVED).

## Plan / status
- P−1.1 PASS: artifacts/primsf-r25-20261127/backup (241 MB: incremental bundle over R24 bundle, r25-essential 4997
  members incl. all 119 binaries + R19–R22/R24 states, toolchain.txt, UNPROTECTED_RAW_r19_r24.tsv classified 12.2 GB);
  verify log PASS (restore R24+R25 bundles, fsck, 16 refs, 22 worktree HEADs, members identical).
- X: = \\brjgs090\development$ (corporate dev share: APPS/BACKUP/ORACLE…), Q: = DFS corporate → NOT used (no personal
  folder; needs user authorization). Independent physical medium = BLOCKED.
- P−1.2: C: 10.8–11.6 GB, pagefile alloc 17.9 GB (peak 27.8), commit 41/50 GB, VHDX 236356 MB vs ext4 199228 MB
  (slack ≈ 37 GB, VHDX unchanged through R24). Guard criterion → heavy campaigns PAUSED until C: ≥ ≈ 12 GB
  (worst 2-min rate 106 MB/s × 60 s + floor 5120 + 512).
- P−1.4 PASS: guard25.sh (MAXRUN/MAXHEAVY=1/MAXLIGHT=2) + slot25.sh HEAVY|LIGHT; test 5: simulated drop → PREVENTIVE,
  killed only test pid 358197, production guard alive, resume restart_step6709 → BITWISE vs r24 P14_GUARD_REF.
  Pitfall: wsl.exe call that starts a setsid daemon may not return → wrap in `timeout 100` or run_in_background.
  Pitfall: `echo ... (text)` inside $(...) = syntax error that aborts the script mid-way.
- P0.1 PASS: RES/r25/analysis/R24_SS1_BASELINE.json (7 groups, 38 runs, all manifests) → copy to baselines/ at commit.
- P2 IMPLEMENTED (uncommitted until unit suite passes): separator_model='CRANFIELD' — module_config (cran_* fields),
  main.f90 (namelist, defaults, validation: every control/valve/volume param required, contract lines incl. cran_coef),
  module_feed_contracts (s104_vol/area/level, ctrl_step PID back-calc+travel+actuator, cran_r/cran_root Illinois,
  cran_init equilibrium Kv/Cg/Cv/psp, cran_residual nested S101 p1 → S104 Ml → S104 gas residual; aggregates
  sep_Mg=Mg4+Mg1, sep_Ml=Ml4; acc_sep(7)=vent, (8)=V126), simulate (imports, cranfield.csv 26 cols, exit-remap
  liquid stays in S104, restart record 'CRANv001' after EQUIPv01, run_status cranfield_final). Binaries: r25a
  (c9df82cd, cranfield.csv format bug 24 vs 25 reals), r25b 5dc7636c (fixed) = current.
- tests/test_cranfield_equipment.f90 PASS 136417 checks (geometry V=0.11812, ctrl branches, equilibrium fixed point,
  conservation 3e-16/7e-16, order BE 1.00 / BDF2 2.00-2.03 (non-reversing forcing), anti-windup v 1.025 vs 1.020,
  flooding EQ_SEP_FLOODED, exit remap). FINDING: gas line S104->S101 REVERSES (p1>p4) when level falls; orifice law
  sqrt(dp) non-differentiable at zero flow → order loss on gas-side variables (physical, not regularized).
- quicktest: scratchpad/r25/quicktest.sh TEST (compiles 3 modules + test with -fcheck=all).
- Fixtures (r25a CF_*, r25b q*): restart bitwise BE/BDF2 from mid state (step 6805) incl cranfield.csv; coupled
  balance 6.8e-13 (BE) 2.6e-12 kg (BDF2); Jacobian audit 436 s: 306 cols, max rel 1.24e-6 (ref err 3.3e-5),
  boundary 4.1e-10 → RES/r25/analysis/q25_summary.txt.
- Incident 16:37: C: 12.9 → 3.3 GB in 34 s (external; VHDX/ext4 unchanged; pagefile 17.9→19.1→22.1 GB later);
  guard EMERGENCY exit (nothing running); recorded RES/r25/incidents/DISK_EMERGENCY_20261127T1637.txt; guard restarted.
- DOE25 launched ~17:20 (RES/r25/jobs/doe25.sh; logs/doe25.out): E3_S104 E4_S101 E5_LC E6_LCPC E7_FULL + S6_V05 S6_V8
  S6_PONLY S6_PCFAST S6_LCKP05 S6_LCKP8 S6_GL50; 414→1014 s, LIGHT class (compact outputs), 2 at a time.
  E1 = r24 D1_CONST, E2 = r24 D2_SEP (reuse). Base synthetic params: sp .5, kp 2, Ti 60, tauL 2, open .5, dz 8,
  gasline 5 Pa, V1 2 m3, Kc 1/bar, TiP 300, tauP 5, openP .4; FEED VOLUME_VALVE 6.56e5 Pa (Eq.3.32), 0.01 m3.
- P0.4: global -ffpe-trap=underflow trips benignly at main.f90:768 (exp(-x^2) of initial perturbation). Second
  attempt p04_uflow2.sh: halting only from the time loop (patched copy RES/r25/uflow_src), runs U2_WAVE / U2_GAS.
  FLUX scale = max(|U2^n|,|U2|,sum dt|F|/dx), no floor → relative test impossible once gas quantities are subnormal.
- P4.1 NEW: critical state has j = 0.445 > 0 (mixture up), only j_l -> 0- (boundary of cocurrent domain). Bhagwat-Ghajar
  2014 (Documents/Leonardo/PRIMS-F/bhagwat2014.pdf, sha db5c3c98…): Eq.11 has (1-x)^1.5 → undefined for x>1 (j_l<0);
  cocurrent side monotone (dU3/djl≈999), C0→1.1671, Ugm 0.2521, c_k 0.439 m/s; at alpha .4296 jg=0.217 (vs state
  0.445); alpha_BG(jg=.445)=0.609. La 0.052 (52.5 mm) and 0.143 (19 mm) both ≥ 0.025 → C3=1 (Froude scaling, no
  diameter correction in B&G); Eo 374 vs 49. scratchpad/r25/r25_bg_recovery.py, bg_recovery.json.
- Montgomery Tab 6.1 Case A SS1 2 bar(a): UGS 0.99, ULS 0.2, T 195.9 [184.2,207.5], blowdown 12.8 s, slug 85.3 L;
  App F gas 7.423e-4 kg/s inconsistent (×7). PRIMS-F geometry = catenary only + one front → Lazy-S NOT_IMPLEMENTED.
- Controller docs: Masoneilan 2700 manual not public (control.com); "Control and Readout 452+" not found.
- Report part written: scratchpad/r25/part_p1.md (P1.1–P1.7 tables).
- 19:15 E7c (V_f 0.01 m3 downstream of choke, 10 kPa) = 82.07 s / 0.207 bar (E6 73.05): inlet gas +42 % at −1.7 s,
  −39 % at +14.1 s (exp Q_g +26..+41 % at −2.5..−5.7 s, −14..−18 % at +12.6..+15.8 s). Mechanism hypothesis: V_f adds
  to pipe gas capacity (≈0.0696 m3 = 57.4 m × A × α 0.56): ratio 1.147 → predicted ≈ +14 % on the build-up.
  PREDICTIONS before running doe25e: E7d (0.02 m3, 10 kPa) T ≈ 90 s; E7e (0.01 m3, 20 kPa) T ≈ 82 s.
- 19:45 RESULTS: E7d 82.96 ± 0.10 s, E7e 77.82 ± 0.04 s → additive-capacity hypothesis REFUTED. Increment tracks
  feed mass exchanged per cycle (V_f/RT)·Δp_f p-p = 5.3/7.1/3.4 s of supply for +9.0/+9.9/+4.8 s. E7e inflow
  +27 %/−16 % (= measured amplitude) but T 77.8 s.
