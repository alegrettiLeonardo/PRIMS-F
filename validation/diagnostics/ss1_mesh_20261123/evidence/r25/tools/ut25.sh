#!/bin/bash
# full Fortran unit-test suite (debug build, -fcheck=all), nice; summary to RES/r25/final_r25/unit_tests_pre.log
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; O=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/final_r25; mkdir -p $O
cd $W && nice -n 10 python3 scripts/run_unit_tests.py --timeout 1500 > $O/unit_tests_pre.log 2>&1
python3 -c "import json;s=json.load(open('$W/tmp/unit_tests/summary.json'));print('unit tests', s['status'], sum(1 for t in s['tests'] if t['status']=='PASS'), 'of', len(s['tests']));[print(' ',t['name'],t['status']) for t in s['tests'] if t['status']!='PASS']"
grep -a -h 'PASS .* checks test_cranfield' $W/tmp/unit_tests/*.log 2>/dev/null | head -2
