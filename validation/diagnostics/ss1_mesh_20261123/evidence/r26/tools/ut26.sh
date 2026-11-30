#!/bin/bash
# R26: full Fortran unit-test suite (debug build, -fcheck=all) + pytest on the worktree WITH the R26 changes
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
O=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/regression; mkdir -p $O
cd $W && nice -n 5 python3 scripts/run_unit_tests.py --timeout 1500 > $O/unit_tests.log 2>&1
python3 -c "import json;s=json.load(open('$W/tmp/unit_tests/summary.json'));print('unit tests', s['status'], sum(1 for t in s['tests'] if t['status']=='PASS'), 'of', len(s['tests']));[print(' ',t['name'],t['status']) for t in s['tests'] if t['status']!='PASS']" | tee $O/unit_summary.txt
grep -a -h 'PASS 320 checks' $W/tmp/unit_tests/logs/*bendiksen* 2>/dev/null | head -1 | tee -a $O/unit_summary.txt
(cd $W && PYTHONPATH=scripts timeout 1800 python3 -m pytest -q -p no:cacheprovider tests/ > $O/pytest.log 2>&1; echo "tests rc=$?" >> $O/pytest.log
 cd $D && PYTHONPATH=$W/scripts:$D timeout 1800 python3 -m pytest -q -p no:cacheprovider -rs $D/test_preflight.py $D/test_make_deck.py >> $O/pytest.log 2>&1; echo "diag rc=$?" >> $O/pytest.log)
grep -E 'passed|failed|rc=' $O/pytest.log | tr '\n' ' ' | tee -a $O/unit_summary.txt; echo
git -C $W status --short | head
