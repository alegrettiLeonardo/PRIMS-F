#!/bin/bash
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
NAT="junction_t1_frozen_recovery='NATURAL'"
st(){ echo "$1: $(grep -hE '^status|^reached_time|^wall_seconds|frozen_recovery' $Q/runs/$1/run_status.txt 2>/dev/null | tr -s ' ' | tr '\n' ' ') last_t=$(tail -1 $Q/runs/$1/steps.csv 2>/dev/null | cut -d, -f2)"; }
# (1) FE2K
BINX=prims_f_r278_k bash $Q/logs/do_k8rep.sh RP_K8_T3C11_FE2K "junction_t1_curve_events='FROZEN' junction_t1_acoustic_substeps=2 restart_closure_change='REPLAY'"
bad=""; for f in monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv front.csv riser_front.csv global_balance.csv; do
  [ -f $Q/runs/RP_K8_T3C11_FE2G/$f ] || continue; cmp -s $Q/runs/RP_K8_T3C11_FE2G/$f $Q/runs/RP_K8_T3C11_FE2K/$f || bad="$bad $f"; done
echo "FE2G (r278_g) vs FE2K (r278_k OFF): ${bad:-IDENTICAL}"
# (2) T4C18 from t=0 with NATURAL
python3 - $Q/decks/KG_T4C18_N51.nml $Q/decks/T18_S7_NATURAL.nml KG_T4C18_N51 T18_S7_NATURAL "$NAT" <<'PY'
import sys
s, d, a, b, ex = sys.argv[1:]
t = open(s).read().replace('/runs/' + a + "'", '/runs/' + b + "'").replace("regime='" + a + "'", "regime='" + b + "'")
k = t.rstrip().rfind('/')
t = "! R27.8 T4C18 startup variant of %s with: %s\n" % (a, ex) + t.rstrip()[:k] + "  restart_write='OFF'\n  time_dim=1.0\n  %s\n/\n" % ex
open(d, 'w').write(t)
PY
rm -rf $Q/runs/T18_S7_NATURAL; mkdir -p $Q/runs/T18_S7_NATURAL
(cd $Q/runs && timeout 1500 nice -n 5 $RES/bin/prims_f_r278_k $Q/decks/T18_S7_NATURAL.nml > $Q/runs/T18_S7_NATURAL.stdout 2>&1); st T18_S7_NATURAL
# (3) T3C17_N101 from its last accepted state
REPWALL=2400 bash $TT/rep8r.sh KG_T3C17_N101 restart.dat RKK_17N101_OFF prims_f_r278_k 260.0 ""; st RKK_17N101_OFF
REPWALL=2400 bash $TT/rep8r.sh KG_T3C17_N101 restart.dat RKK_17N101_NAT prims_f_r278_k 260.0 "$NAT"; st RKK_17N101_NAT
# (4) T3C11 97.10
REPWALL=3600 bash $TT/rep8.sh KG_T3C11 1566 RKK_A_1566 prims_f_r278_k 110.0 "$NAT"; st RKK_A_1566
# (5) make test
cd /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123 && nice -n 10 make test > $Q/logs/maketest_r278k.log 2>&1; echo "make test rc=$? $(grep -cE 'PASS' $Q/logs/maketest_r278k.log) PASS lines, $(grep -cE 'FAIL' $Q/logs/maketest_r278k.log) FAIL lines"
echo T18K.DONE
