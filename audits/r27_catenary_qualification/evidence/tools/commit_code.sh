#!/bin/bash
# R27 code commits through the index (working tree untouched), each tree built and checked before committing:
#  C1 P0.2 restart determinism; C2 P1/P2 numerical corrections (opt-in); C3 P4.4/P4.5 domain guards (+P0.4 tests)
set -e
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
P0=$Q/p0_restart_final2/module_simulate_pipe_riser.P0.f90
TR=Co-Authored-By
cd $W; git branch --show-current; git diff --cached --quiet || { echo "index not clean"; exit 1; }
treebuild() { # name -> builds the index tree, prints binary sha
  local T=$Q/build_commit_$1; rm -rf $T; mkdir -p $T; git archive $(git write-tree) scr Makefile tests scripts | tar -x -C $T
  (cd $T && make -s > build.log 2>&1) || { echo "BUILD FAIL $1"; tail -20 $T/build.log; return 1; }
  sha256sum $T/bin/prims_f | cut -c1-64; }
utest() { # name test... -> compile the listed unit tests of the index tree with debug flags and run them
  local T=$Q/build_commit_$1 UT=$Q/build_commit_$1/ut; shift; mkdir -p $UT
  local FL="-std=f2018 -O0 -g3 -Wall -Wextra -fimplicit-none -ffree-line-length-none -fopenmp -fcheck=all -fbacktrace -ffpe-trap=invalid,zero,overflow -finit-real=snan -finit-integer=-999 -J$UT -I$UT"
  local SRC=$(grep -A30 '^SRC :=' $T/Makefile | grep -o 'mod[a-z_0-9]*\.f90\|module_[a-z_0-9]*\.f90')
  (cd $T && for f in $SRC; do gfortran $FL -c scr/$f -o $UT/${f%.f90}.o 2>>$UT/b.log || exit 1; done) || { echo "UT compile fail"; return 1; }
  for t in "$@"; do (cd $T && gfortran $FL tests/$t.f90 $(ls $UT/*.o | grep -v /test_) -o $UT/$t -llapack -lblas 2>>$UT/b.log && cd $UT && ./$t | tail -1) || return 1; done; }

# ---------------- C1
git update-index --cacheinfo 100644,$(git hash-object -w $P0),scr/module_simulate_pipe_riser.f90
git add validation/diagnostics/ss1_mesh_20261123/baselines/check_restart_determinism.sh
git update-index --chmod=+x validation/diagnostics/ss1_mesh_20261123/baselines/check_restart_determinism.sh
a=$(treebuild c1); b=$(sha256sum $RES/bin/prims_f_r27p0b | cut -c1-64); echo "C1 tree $a / tested r27p0b $b"
[ "$a" = "$b" ] || { echo "C1 MISMATCH"; git reset -q; exit 2; }
git commit -q -F $S/msg_c1.txt; git log --oneline -1
# ---------------- C2
I=$Q/c2_files; rm -rf $I; python3 $S/strip_dommon.py $W $I
for f in main.f90 module_config.f90 module_simulate_pipe_riser.f90; do git update-index --cacheinfo 100644,$(git hash-object -w $I/$f),scr/$f; done
git add scr/module_find.f90 tests/test_junction_seal_flux_scale.f90 tests/test_recovery_bracket.f90 scripts/run_unit_tests.py
a=$(treebuild c2) || { git reset -q; exit 3; }; echo "C2 tree $a"
utest c2 test_junction_seal_flux_scale test_recovery_bracket test_bendiksen_transition test_junction_seal || { echo "C2 UNIT FAIL"; git reset -q; exit 4; }
git commit -q -F $S/msg_c2.txt; git log --oneline -1
# ---------------- C3
git add scr/main.f90 scr/module_config.f90 scr/module_simulate_pipe_riser.f90 scripts/domain_guard.py validation/domain/CATENARY_V1_DOMAIN.json \
  tests/test_domain_guard.py tests/fixtures/domain_guard/M26_T3C02.nml tests/test_regime_classifier.py
a=$(treebuild c3) || { git reset -q; exit 5; }; b=$(sha256sum $W/bin/prims_f | cut -c1-64); echo "C3 tree $a / working-tree binary $b"
(cd $W && timeout 600 python3 -m pytest -q -p no:cacheprovider tests/test_domain_guard.py tests/test_regime_classifier.py 2>&1 | tail -2)
git commit -q -F $S/msg_c3.txt; git log --oneline -4; git status --porcelain | head -20
