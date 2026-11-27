#!/bin/bash
# R24 P1.1 (3625/9625 of the FLUX residual): frozen-state analysis of the accepted state at 66.5668 s and
# reproduction from the 60 s restart. Diagnostic runs go through slot.sh (global limit of 4 runs).
exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r24
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R=$RES/r23/runs/P11V_FEE_SGR
BIN=$RES/bin/prims_f_r24a; O=$Q/analysis/p11; mkdir -p $O; cd $O
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
python3 $D/ckpt_to_u.py $R/checkpoint.dat U_acc.txt 2>&1 | tail -2
python3 $D/rejected_to_u.py $R/last_rejected_state.dat U_old.txt U_trial.txt 2>&1 | tail -2
for which in acc old trial; do
  python3 $D/make_deck.py $Q/../r23/decks/P11V_FEE_SGR.nml $O/scan_$which.nml "regime='scan_$which'" "out_dir='$O/out_$which'" \
    initial_u_file="'$O/U_$which.txt'" time_dim=1.0e-6 "restart_write='OFF'" 2>&1 | tail -1
done
PRIMS_FACE_SCAN_OUT=$O/scan_acc.csv bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/jobs/slotd.sh $BIN $O/scan_acc.nml > $O/scan_acc.stdout 2>&1
PRIMS_FACE_SCAN_OUT=$O/scan_old.csv PRIMS_FACE_SEGMENT_U=$O/U_trial.txt bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/jobs/slotd.sh $BIN $O/scan_old.nml > $O/scan_old.stdout 2>&1
PRIMS_FACE_SCAN_OUT=$O/scan_trial.csv bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/jobs/slotd.sh $BIN $O/scan_trial.nml > $O/scan_trial.stdout 2>&1
tail -3 $O/scan_acc.stdout
python3 - $O <<'EOF'
import csv, sys, math
o = sys.argv[1]
for f in ('scan_acc.csv', 'scan_old.csv', 'scan_trial.csv'):
    try: rows = list(csv.DictReader(open(o + '/' + f)))
    except Exception as e: print(f, 'missing', e); continue
    bad = [r for r in rows if r['kind'] == 'FACE' and int(r['status']) != 0]
    print(f, 'faces', sum(r['kind'] == 'FACE' for r in rows), 'with status != 0:', [(r['face_left_cell'], r['status']) for r in bad][:10])
    jn = [r for r in rows if r['kind'] == 'FACE' and 'NaN' not in r['config']]
    for r in jn[:2]:
        print('   junction face', r['face_left_cell'], 'status', r['status'], 'F*', r['FP1'], r['FP2'], r['FP3'], 'config', r['config'], 'g0', r['g0'])
    seg = [r for r in rows if r['kind'] == 'SEGMENT']
    if seg:
        st = [int(r['status']) for r in seg]
        print('   segment old->trial points', len(seg), 'statuses', sorted(set(st)), 'first failure at theta', next((r['theta'] for r in seg if int(r['status']) != 0), None))
EOF
# junction pair of the accepted state (cells 53|54 of the extended array)
python3 - $O/U_acc.txt $O/gscan_in.txt <<'EOF'
import sys
rows = [l.split() for l in open(sys.argv[1]) if l.strip() and not l.startswith('#')]
print('U rows', len(rows))
L, Rr = rows[50], rows[51]   # last pipe cell | first riser cell (physical cells of N51)
open(sys.argv[2], 'w').write(' '.join(L[:3] + Rr[:3]) + '\n')
print('pair', L[:3], Rr[:3])
EOF
PRIMS_GSCAN_IN=$O/gscan_in.txt PRIMS_GSCAN_OUT=$O/gscan_acc.csv bash /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r24/jobs/slotd.sh $BIN $O/scan_acc.nml > $O/gscan.stdout 2>&1
head -3 $O/gscan_acc.csv; wc -l $O/gscan_acc.csv
