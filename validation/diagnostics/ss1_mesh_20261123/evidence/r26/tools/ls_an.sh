#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26
ls -la $Q/analysis | awk '{print $5, $9}' | column -c 200
ls $Q/linmap | grep -v '\.lin\.bin\|spec.json\|\.npz' | head -30
ls $Q/incidents
python3 -c "import json; m=json.load(open('$Q/analysis/case_matrix.json')); print(list(m[0].keys())); print(m[0])"
