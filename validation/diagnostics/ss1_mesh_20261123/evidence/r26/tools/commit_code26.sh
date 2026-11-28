#!/bin/bash
# R26: local commit of the opt-in Bendiksen transition (no push)
set -eu; exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; O=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/regression
cd $W
grep -a -E 'SKIP|skipped' $O/pytest.log | head -5
echo "identity: $(git config user.name) <$(git config user.email)>"
git add scr/main.f90 scr/module_closure_law.f90 scripts/run_unit_tests.py tests/test_bendiksen_transition.f90
git commit -q -F - <<'EOF'
feat(closure): round 26 — Bendiksen Fr_j transition of the original code (bendiksen_transition='LINEAR', opt-in)

The printed Balino, Burr & Nemoto (2010) eqs. 32-36 switch C0/Vgj abruptly at Fr_j = 3.5, which leaves a band of
mixture momentum with no conservative recovery: H(j) jumps up by alpha (rho_l - rho_g) sqrt(gD)
[0.54 cos th - 0.525 (1 - sin th)] >= 0 (R26 map cases T3C11 and T4C05 stop exactly at Fr_out = 3.5000).
bendiksen_transition='LINEAR' interpolates C0 and Vgj in Fr_j between 3.495 and 3.505, as routine CDUD_DRIFT of the
original code of the published model (Nemoto 2008, App. B); H' > 0 for alpha < alpha_c, so the recovery is unique.
Exact derivatives inside the band in Dlei_fechamento_or_ndim_simp; the two kinks refuse (CLOSURE_DERIVATIVE) as
the original jump did. Default 'STEP' unchanged (r25 vs r26 binaries: SS1 outputs and restart states bitwise).
New test test_bendiksen_transition (320 checks); unit tests 41/41, pytest 123 + 21 (1 skipped).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -3; git status --short | wc -l
