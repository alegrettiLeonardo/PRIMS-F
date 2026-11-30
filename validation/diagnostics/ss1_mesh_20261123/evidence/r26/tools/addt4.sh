#!/bin/bash
# add BBN 2010 Table 4 cases 13-20: case matrix, linear points (lin_map2 skips done points), nonlinear jobs (MEDIUM)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis; L=$Q/linmap
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
cp $A/case_matrix.json $A/case_matrix_v1_33cases.json
cp $S/r26_cases.py $S/r26_lintab.py $A/
python3 $A/r26_cases.py $A/case_matrix.json | grep 'T4C1[3-9]\|T4C20'
python3 - $A $L <<'PY'
import json, sys
A, L = sys.argv[1:3]
m = json.load(open(A + '/case_matrix.json'))
have = {l.split()[0] for l in open(L + '/points.txt') if l.strip()}
with open(L + '/points.txt', 'a') as f, open(A + '/map_queue_t4b.txt', 'w') as g:
    for r in m:
        if r['table'] == 'T4' and r['case'] >= 13:
            pid = 'L_' + r['id'].replace('M26_', '')
            if pid not in have: f.write(f"{pid} {r['Ps_bar_a']} {r['T_C']} {r['jg0']} {r['jl0']}\n")
            Tref = max([x for x in (r['T_exp_s'], r['T_bbn_s']) if x] or [0])
            td = 1200.0 if Tref == 0 else min(6000.0, max(1200.0, 10 * Tref + 300))
            g.write(f"{r['id']} {int(0.07 * td) + 20} {' '.join(r['overrides'])} time_dim={td:.1f}\n")
print(open(L + '/points.txt').read().count('\n'), 'points')
PY
tail -9 $L/points.txt; cat $A/map_queue_t4b.txt
setsid nohup bash $S/lin_map2.sh > $Q/logs/lin_map2_t4b.log 2>&1 < /dev/null &
sleep 2
while read -r id est ov; do
  read -r -a O <<< "$ov"
  bash $Q/launch26.sh MEDIUM $est rerun $RES/r23/runs/BCREF_E_N51 $id "${O[@]}" "initial_u_file=''" "restart_write='LAST'" checkpoint_interval_s=50.0 | grep -v '^queued' || true
done < $A/map_queue_t4b.txt
ls $Q/jobs/M26_T4C1[3-9].sh $Q/jobs/M26_T4C20.sh 2>/dev/null | wc -l
