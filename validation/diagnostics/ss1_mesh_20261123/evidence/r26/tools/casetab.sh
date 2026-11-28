#!/bin/bash
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
python3 -c "import json; m=json.load(open('$A/case_matrix.json')); print(json.dumps(m[0])[:900])"
ls $Q/linmap/*.spec.json | head -3; python3 -c "import json,glob; f=sorted(glob.glob('$Q/linmap/L_T3C04*.spec.json'))[0]; s=json.load(open(f)); print({k:(v if not isinstance(v,list) else str(v)[:120]) for k,v in s.items()})"
python3 $S/r26_casetab.py $A $Q/linmap $A/case_table.json
