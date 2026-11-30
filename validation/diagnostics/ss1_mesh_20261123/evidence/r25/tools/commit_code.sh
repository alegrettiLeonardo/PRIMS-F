#!/bin/bash
set -eu; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
cd $W
B=validation/diagnostics/ss1_mesh_20261123/baselines
cp $RES/r25/analysis/R24_SS1_BASELINE.json $B/R24_SS1_BASELINE.json
git status --short
git add scr/main.f90 scr/module_config.f90 scr/module_feed_contracts.f90 scr/module_simulate_pipe_riser.f90 \
  scripts/run_unit_tests.py tests/test_cranfield_equipment.f90 $B/R24_SS1_BASELINE.json
cat > /tmp/r25_msg.txt <<'EOF'
feat(equipment): round 25 — Cranfield S104 + S101 with level/pressure control (separator_model='CRANFIELD', opt-in)

S104 top separator with the geometry of Montgomery (2002, p. 53): vertical cylinder (D 0.5 m, H 0.5 m) with
semi-ellipsoidal ends (0.0762 m), exact level-volume relation; PID level control of V126 (derivative filter,
back-calculation anti-windup, valve travel [0,1], first-order actuator); gas line S104 -> S101 (isentropic
restriction); S101 gas inventory with P/PI pressure control of the vent (same controller model). Equilibrium of the
deck fixes Kv, Cg, Cv and the S101 set point; every control/valve/volume parameter must be given explicitly (no
defaults). Coupled implicitly inside the outlet boundary flux (nested monotone scalar solves for p_S101 and the S104
liquid mass), same time scheme as the step (Euler/BDF2), restart record CRANv001, cranfield.csv. System inventory and
discharges keep the coupled balance of the pipe-riser solver unchanged. Defaults byte-identical.

New test test_cranfield_equipment (geometry, controller branches, equilibrium fixed point, conservation, order 1/2,
anti-windup, flooding, exit remap); 40/40 Fortran tests. Baseline record R24_SS1_BASELINE.json (R25 P0.1).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git commit -q -F /tmp/r25_msg.txt; rm -f /tmp/r25_msg.txt
git log --oneline -2; git status --short | wc -l
