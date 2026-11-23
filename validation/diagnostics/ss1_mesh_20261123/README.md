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
| `collect_evidence.sh` | Copies light evidence from `RES` into `evidence/` |
| `evidence/` | Decks, statuses, guard records, compressed monitors, analyses, spectra and environment |

Runs prefixed `INVALID_` or `ABANDONED_` are not evidence. Their notes say why.
