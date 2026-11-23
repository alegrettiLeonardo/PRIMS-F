# ss1_mesh_20261123: tools and evidence for round 7 (SS1 mesh, seed, H7 floor)

Report: [docs/PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md](../../../docs/PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md).
Raw data: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/` (`RES`), on machine `BRJGSD461043`.

| File | Use |
|---|---|
| `make_deck.py BASE OUT k=v ...` | Derives a deck by explicit overrides and records them in a header comment |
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
| `collect_evidence.sh` | Copies light evidence from `RES` into `evidence/` |
| `evidence/` | Decks, statuses, guard records, compressed monitors, analyses, spectra and environment |

Runs prefixed `INVALID_` or `ABANDONED_` are not evidence. Their notes say why.
