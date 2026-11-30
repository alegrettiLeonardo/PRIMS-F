#!/bin/bash
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; O=$Q/final_r27
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
(cd $W && PYTHONPATH=scripts timeout 1800 prlimit --as=4294967296 -- python3 -m pytest -q -p no:cacheprovider tests/ > $O/pytest.log 2>&1; echo "tests rc=$?" >> $O/pytest.log
 cd $D && PRIMS_BIN=$RES/bin/prims_f_r27_final PRIMS_BASE=$W/validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/T95_dt0.125_j2/T95_dt0.125_j2.nml PYTHONPATH=$W/scripts:$D \
   timeout 1800 python3 -m pytest -q -p no:cacheprovider -rs $D/test_preflight.py $D/test_make_deck.py >> $O/pytest.log 2>&1; echo "diag rc=$?" >> $O/pytest.log)
sed -i '/^NOT RUN (stopped by the 11:31/d' $O/summary.txt
grep -E 'passed|failed|skipped|rc=' $O/pytest.log | tr '\n' ' ' | sed 's/^/pytest: /' >> $O/summary.txt; echo >> $O/summary.txt
tail -2 $O/summary.txt; grep -E 'FAILED|ERROR' $O/pytest.log | head -10
