#!/bin/bash
# R27 commit 1 (P0.2): the P0-only module (HEAD + three edits) through the index; working tree untouched
set -e
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
P0=$Q/p0_restart_final/module_simulate_pipe_riser.P0.f90
cd $W
git branch --show-current
git diff --cached --quiet || { echo "index not clean"; exit 1; }
blob=$(git hash-object -w $P0)
git update-index --cacheinfo 100644,$blob,scr/module_simulate_pipe_riser.f90
git add validation/diagnostics/ss1_mesh_20261123/baselines/check_restart_determinism.sh
git update-index --chmod=+x validation/diagnostics/ss1_mesh_20261123/baselines/check_restart_determinism.sh
git diff --cached --stat
# the committed module must build to the tested binary r27p0
T=$Q/build_c1; rm -rf $T; mkdir -p $T; git archive $(git write-tree) scr Makefile | tar -x -C $T
(cd $T && make -s > build.log 2>&1); a=$(sha256sum $T/bin/prims_f | cut -c1-64); b=$(sha256sum $RES/bin/prims_f_r27p0 | cut -c1-64)
echo "index tree binary $a"; echo "tested r27p0      $b"; [ "$a" = "$b" ] || { echo "MISMATCH: not committing"; git reset -q; exit 2; }
git commit -q -F - <<'EOF'
fix(restart): round 27 — deterministic, readable step-0 restart; NaN for failed diagnostic junction records

P0.2 of round 27 (restart audit):
- restart_step0.dat was written by the step-0 checkpoint BEFORE the time-scheme memory was initialised:
  have_hist, have_cfg, retry_be, inc_out and inc_base carried uninitialised stack bytes (29-67 bytes differed
  between identical runs) and a restart from step 0 restored them. They are now initialised before.
- the step-0 checkpoint/restart was also written before the DELTA words of U1, the BDF2 history, the initial
  tracked front and the lumped equipment existed: a DELTA run refused its own restart_step0.dat ('DELTA storage
  differs from this run'). The step-0 checkpoint is now written once that state exists. checkpoint.dat and
  restart.dat of step 0 are overwritten later, so no final output of a run changes.
- write_monitor: when the diagnostic re-evaluation of the junction face fails, baseplus was undefined and its F3
  column reached junction_transmission.csv as uninitialised memory (differed between identical BDF2 runs). A
  failed record is now NaN.
- validation/.../baselines/check_restart_determinism.sh: contract D1-D6 fixed before running (independent runs,
  restart from step 0, intermediate restart, three chained restarts, fill-pattern builds -finit-*=snan/zero,
  debug -O0 -fcheck=all build), all bit for bit; CPU/wall columns excluded; chained segments continue from a
  checkpoint, not from the shortened termination step.

Defaults: every output of a run byte-identical (restart_step0.dat, written only with restart_write='ALL', now
deterministic and readable).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -1; git status --porcelain | head
