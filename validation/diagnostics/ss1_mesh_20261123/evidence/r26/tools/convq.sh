#!/bin/bash
exec < /dev/null
A=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26/analysis
python3 - $A <<'EOF'
import json, sys
A = sys.argv[1]
for f in ('conv_p3a.json', 'conv_p3b.json', 'conv_p16.json', 'conv_test.json'):
    d = json.load(open(f'{A}/{f}'))
    res = d.get('results', d) if isinstance(d, dict) else d
    items = res.items() if isinstance(res, dict) else [(r.get('run', r.get('label')), r) for r in res]
    for k, r in items:
        if not isinstance(r, dict): continue
        print(f, k, {x: (round(r[x], 4) if isinstance(r.get(x), float) else r.get(x)) for x in ('termination', 't_end_s', 'n_cycles', 'n_established', 'T_mean', 'T_std', 'A_mean', 'pmin_mean', 'x_max_mean', 'lost_mean', 'src') if x in r})
EOF
head -c 600 $A/conv_r26.json; echo
