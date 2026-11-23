#!/bin/bash
# Round 10 P0.1-P0.3: frozen failure fixtures (round 8/9) with
#   FD+DIRECT (baseline), CS+DIRECT (complex-step derivatives only),
#   FD+ASYMPTOTIC(alpha*), CS+ASYMPTOTIC(alpha*), alpha* in {1e-8,1e-10,1e-12,1e-14}.
# Per mode: g(z) inner failures at z=0, face statuses of the picked pairs, Newton of the
# rejected step (statuses/norms), and face flux differences w.r.t. CS+DIRECT.
set -u
W=$(cd "$(dirname "$0")/../../.." && pwd)
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
BIN=${BIN:-$RES/bin/prims_f_r10a}
D=$W/validation/diagnostics/ss1_mesh_20261123
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
MODES="FD:DIRECT:1e-10 CS:DIRECT:1e-10 FD:ASYMPTOTIC:1e-10 CS:ASYMPTOTIC:1e-8 CS:ASYMPTOTIC:1e-10 CS:ASYMPTOTIC:1e-12 CS:ASYMPTOTIC:1e-14"
for c in "P250_N201 201" "P250_N101_dt0.25 101" "P250_N51 51"; do
  set -- $c; NAME=$1; F=$RES/r8/p02/$NAME; O=$RES/r10/p02/$NAME; mkdir -p $O
  DT=$(awk 'NR==2{print $2}' $RES/runs/$NAME/last_rejected_state.dat)
  for m in $MODES; do IFS=: read der a0 thr <<< "$m"; tag=${der}_${a0}_${thr}
    dk=COMPLEX_STEP; [ $der = FD ] && dk=FD
    python3 $D/make_deck.py $F/probe.nml $O/probe_$tag.nml "out_dir='$O/out_$tag'" "junction_seal_alpha0='$a0'" \
      junction_seal_alpha0_threshold=$thr "chexal_derivative='$dk'"
    PRIMS_GSCAN_IN=$F/pairs.txt PRIMS_GSCAN_OUT=$O/gscan_$tag.csv $BIN $O/probe_$tag.nml > /dev/null 2>&1
    PRIMS_NEWTON_PROBE_OUT=$O/newton_$tag.csv PRIMS_NEWTON_PROBE_OLD=$F/U_old.txt PRIMS_NEWTON_PROBE_DT=$DT \
      $BIN $O/probe_$tag.nml > /dev/null 2>&1
  done
  python3 - $O "$MODES" <<'EOF'
import csv, sys, math
o, modes = sys.argv[1], sys.argv[2].split()
def rows(f):
    try: return list(csv.DictReader(open(o + '/' + f)))
    except FileNotFoundError: return []
ref = {r['pair']: r for r in rows('gscan_CS_DIRECT_1e-10.csv') if float(r['z']) == 0.0}
print('==', o.split('/')[-1])
for m in modes:
    tag = m.replace(':', '_')
    g = rows('gscan_%s.csv' % tag); z0 = [r for r in g if float(r['z']) == 0.0]
    nz0 = sum(int(r['inner_status']) != 0 for r in z0)
    faces = [(r['pair'], r['status']) for r in z0]
    dmax = 0.0
    for r in z0:
        q = ref.get(r['pair'])
        if q and r['status'] == '0' and q['status'] == '0':
            for c in ('F1', 'F2', 'F3'):
                x, y = float(r[c]), float(q[c]); dmax = max(dmax, abs(x - y) / max(abs(y), 1e-300))
    n = rows('newton_%s.csv' % tag)
    it = [(r['status'], r['scaled_norm'].strip()[:9]) for r in n if r['kind'] == 'ITER'][:5]
    ls = sorted(set(r['status'] for r in n if r['kind'] == 'LINE'))
    print(' %-22s z=0 fails %d/%d faces %s | max rel dF vs CS+DIRECT %.2e | Newton %s | line %s' % (
        tag, nz0, len(z0), ''.join(s if s != '0' else '.' for _, s in faces), dmax, it, ls))
EOF
done
