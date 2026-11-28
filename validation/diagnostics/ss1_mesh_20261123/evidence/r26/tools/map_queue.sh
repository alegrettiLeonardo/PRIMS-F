#!/bin/bash
# R26 P4/P5: freeze the classification criteria, then queue the BBN 2010 Table 3 (pilot map at ~2 bar a) and Table 4
# cases (MEDIUM jobs behind the guard). time_dim fixed a priori from the PUBLISHED periods: clip(10*max(T_exp,T_bbn)+300,
# 1200, 6000) s; stable/unknown-period cases 1200 s. Nothing depends on R26 results.
set -u; exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
mkdir -p $A/criteria; cp $S/r26_cases.py $S/r26_classify.py $S/r26_io.py $A/
python3 $A/r26_cases.py $A/case_matrix.json > /dev/null
python3 - "$A" <<'EOF'
import json, sys, hashlib, datetime, importlib.util
A = sys.argv[1]
spec = importlib.util.spec_from_file_location('c', A + '/r26_classify.py'); c = importlib.util.module_from_spec(spec); spec.loader.exec_module(c)
src = open(A + '/r26_classify.py', 'rb').read()
json.dump(dict(frozen_utc=datetime.datetime.utcnow().isoformat() + 'Z', criteria=c.CRIT, criteria_sha256=c.crit_hash(),
               classifier_source_sha256=hashlib.sha256(src).hexdigest(),
               note='frozen before any R26 map/case result was inspected'), open(A + '/criteria/CRITERIA_R26.json', 'w'), indent=1)
print('criteria', c.crit_hash()[:16], 'source', hashlib.sha256(src).hexdigest()[:16])
m = json.load(open(A + '/case_matrix.json'))
order = [r for r in m if r['table'] == 'T3'] + [r for r in m if r['table'] == 'T4' and r['type_exp'] == 'SS2'] + \
        [r for r in m if r['table'] == 'T4' and r['type_exp'] == 'SS3'] + [r for r in m if r['table'] == 'T4' and r['type_exp'] == 'SS1']
with open(A + '/map_queue.txt', 'w') as f:
    for r in order:
        Tref = max([x for x in (r['T_exp_s'], r['T_bbn_s']) if x] or [0])
        if r['T_exp_range_s']: Tref = max(Tref, r['T_exp_range_s'][1])
        td = 1200.0 if Tref == 0 else min(6000.0, max(1200.0, 10 * Tref + 300))
        est = int(0.07 * td) + 20
        f.write(f"{r['id']} {est} {' '.join(r['overrides'])} time_dim={td:.1f}\n")
print(len(order), 'cases queued in map_queue.txt')
EOF
while read -r id est ov; do
  read -r -a O <<< "$ov"
  bash $Q/launch26.sh MEDIUM $est rerun $RES/r23/runs/BCREF_E_N51 $id "${O[@]}" "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=50.0 | grep -v '^queued' || true
done < $A/map_queue.txt
ls $Q/jobs/M26_*.sh | wc -l; head -3 $A/map_queue.txt; cat $A/criteria/CRITERIA_R26.json | head -5
