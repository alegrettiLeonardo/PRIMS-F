#!/bin/bash
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r275
E=$W/audits/r27_5_stratified_closure_acoustic_wave/evidence/regression; mkdir -p $E
cd $W && nice -n 5 python3 scripts/run_unit_tests.py --build-dir $Q/ut_official --timeout 900 > $E/unit_tests_official.log 2>&1; echo "rc=$?" >> $E/unit_tests_official.log
( cd $W && echo "== tests (PYTHONPATH=scripts)"; PYTHONPATH=scripts timeout 900 python3 -m pytest -q tests 2>&1 | tail -3
  cd validation/diagnostics/ss1_mesh_20261123 && echo "== diagnostics (PRIMS_BIN, PRIMS_BASE)"
  PRIMS_BIN=$RES/bin/prims_f_r275_h PRIMS_BASE=$RES/r26/decks/M26_T3C02.nml timeout 900 python3 -m pytest -q -rs . 2>&1 | tail -3 ) > $E/pytest.log 2>&1
date > $Q/logs/ut.DONE
