#!/bin/bash
# classify the partial R27/B27 runs with the frozen classifier (read-only) + last domain events + R26 comparison
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
C=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools
cd $C && prlimit --as=3221225472 -- python3 r26_classify.py $Q/analysis/partial_cls.json $Q/runs/R27_T3C03 $Q/runs/R27_T3C12 $Q/runs/B27_T4C09 $Q/runs/B27_T3C04 $Q/runs/B27_T4C02 2>&1 | tail -8
python3 - $Q/analysis/partial_cls.json <<'EOF'
import json,sys
d=json.load(open(sys.argv[1]))
for r in d['results']:
    cy=r.get('cycles',[])
    print(r['run'], r.get('category'), 't_end', round(r.get('t_end_s',0),1), 'n_cycles', r.get('n_cycles'), 'est', r.get('n_established_tail'))
    for c in cy[-4:]:
        print('   cycle t0 %.1f T %.2f A %.3f pmin %.3f blocked %.1f s L_s %.2f m lost %.2f' % (c['t0'],c['T'],c['A'],c['pmin'],c['t_blocked'],c['L_s'],c['riser_liquid_lost_frac']))
EOF
for d in R27_T3C03 R27_T3C12 B27_T4C09; do echo "== $d events"; cat $Q/runs/$d/domain_events.csv 2>/dev/null | cut -d, -f1-9 | tail -6; done
