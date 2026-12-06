#!/bin/bash
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
NR="junction_t1_frozen_recovery='NATURAL' junction_t1_curve_step='REFINE'"
st(){ echo "$1: $(grep -hE '^status|^reached_time|^wall_seconds|frozen_recovery|refine_raises' $Q/runs/$1/run_status.txt 2>/dev/null | tr -s ' ' | tr '\n' ' ') last_t=$(tail -1 $Q/runs/$1/steps.csv 2>/dev/null | cut -d, -f2)"; }
REPWALL=2400 bash $TT/rep8r.sh KG_T3C17_N101 restart.dat RKK_17N101_NR prims_f_r278_k 260.0 "$NR"; st RKK_17N101_NR
python3 - $Q/decks/KG_T4C18_N51.nml $Q/decks/T18_S8_NR.nml KG_T4C18_N51 T18_S8_NR "$NR" <<'PY'
import sys
s, d, a, b, ex = sys.argv[1:]
t = open(s).read().replace('/runs/' + a + "'", '/runs/' + b + "'").replace("regime='" + a + "'", "regime='" + b + "'")
k = t.rstrip().rfind('/')
t = "! R27.8 T4C18 startup variant of %s with: %s\n" % (a, ex) + t.rstrip()[:k] + "  restart_write='OFF'\n  time_dim=1.0\n  %s\n/\n" % ex
open(d, 'w').write(t)
PY
rm -rf $Q/runs/T18_S8_NR; mkdir -p $Q/runs/T18_S8_NR
(cd $Q/runs && timeout 1500 nice -n 5 $RES/bin/prims_f_r278_k $Q/decks/T18_S8_NR.nml > $Q/runs/T18_S8_NR.stdout 2>&1); st T18_S8_NR
REPWALL=3600 bash $TT/rep8.sh KE_T3C11 738 RKK_E_738_NR prims_f_r278_k 60.0 "$NR"; st RKK_E_738_NR
echo T17R.DONE
