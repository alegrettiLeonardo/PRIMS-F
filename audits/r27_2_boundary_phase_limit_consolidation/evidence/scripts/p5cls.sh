#!/bin/bash
# classify own runs from t = 0 with the frozen R26 classifier and measure the outlet ledger. usage: p5cls.sh RUN...
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r272
T=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r271
mkdir -p $Q/p5
runs=""; for r in "$@"; do if [ -d $Q/runs/$r ]; then runs="$runs $Q/runs/$r"; else runs="$runs $RES/r26/runs/$r"; fi; done
nice -n 10 python3 $T/r26_classify.py $Q/p5/classify.json $runs > $Q/p5/classify.out 2>&1
echo "classifier rc=$?"; tail -3 $Q/p5/classify.out | cut -c1-200
python3 - $Q/p5/classify.json <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
items = d if isinstance(d, list) else next((v for v in d.values() if isinstance(v, (list, dict)) and v), d)
if isinstance(items, dict): items = list(items.values())
for it in items:
    if isinstance(it, dict):
        print({k: (round(v, 4) if isinstance(v, float) else v) for k, v in it.items() if not isinstance(v, (list, dict))})
PY
rm -f $Q/p5/outlet_ledger.csv
for r in "$@"; do d=$Q/runs/$r; [ -d $d ] || d=$RES/r26/runs/$r; nice -n 10 python3 $S/outlet_ledger.py $d $Q/p5/outlet_ledger.csv > /dev/null 2>&1; done
python3 - $Q/p5/outlet_ledger.csv <<'PY'
import csv, sys
for r in csv.DictReader(open(sys.argv[1])):
    print('%s: inlet liquid %.1f kg, out top %.1f kg, ENTERING top %.2f kg (%.1f s)' % (r['run'], float(r['liquid_in_inlet_kg']), float(r['liquid_out_top_kg']), float(r['liquid_entering_top_kg']), float(r['time_liquid_entering_s'])))
PY
