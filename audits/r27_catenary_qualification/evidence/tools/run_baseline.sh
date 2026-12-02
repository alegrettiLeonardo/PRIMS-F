#!/bin/bash
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; A=$W/audits/r27_catenary_qualification
prlimit --as=3221225472 -- python3 $S/r27_baseline.py $W/validation/diagnostics/ss1_mesh_20261123/evidence/r26 ~/Documentos/PRIMS-F-ss1-mesh-results-20261123 $A/R26_CATENARY_BASELINE.json
python3 - $A/R26_CATENARY_BASELINE.json <<'EOF'
import json,sys
d=json.load(open(sys.argv[1]))
for c in d['cases'][:3]+d['cases'][-2:]:
    r=c.get('result_r26',{}); k=c['classification_r26']; m=c.get('monitor_window',{})
    print(c['case_id'],c['experiment']['regime'],k['category'],k['family'],r.get('status'),r.get('reached_time_s'),r.get('cpu_seconds'),m.get('Pb_mean_bar'),c.get('configuration',{}).get('closure_riser'),c.get('provenance',{}).get('binary_sha256','')[:12])
missing=[c['case_id'] for c in d['cases'] if 'result_r26' not in c]; print('missing run dirs',missing)
EOF
