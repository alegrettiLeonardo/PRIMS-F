#!/bin/bash
# R27.8 T4C18 stall, stage 2 (pre-declared before results):
#  P : K_E from t=0 to 0.0724 s with restart_write='ALL' (state just before the stall steps)
#  FD: fdiag binary (r278_j sources, FIXED = r278_g bitwise) from P/restart.dat to 0.08 s, H4 scan + first-failure dump
#  S5: K_E with junction_t1_curve_events='LEGACY' (INTEGRAL kept), from t=0, 1 s
#  S6: K_E with junction_t1_curve_step='REFINE' (r278_j), from t=0, 1 s
exec < /dev/null
T=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $T/env278.sh
src=KG_T4C18_N51
run0(){ id=$1; b=$2; ex=$3; w=$4
python3 - $Q/decks/$src.nml $Q/decks/$id.nml $src $id "$ex" <<'PY'
import sys
s, d, a, b, ex = sys.argv[1:]
t = open(s).read().replace('/runs/' + a + "'", '/runs/' + b + "'").replace("regime='" + a + "'", "regime='" + b + "'")
k = t.rstrip().rfind('/')
t = "! R27.8 T4C18 startup variant of %s with: %s\n" % (a, ex) + t.rstrip()[:k] + \
    "  restart_write='OFF'\n  time_dim=1.0\n  %s\n/\n" % ex
open(d, 'w').write(t)
PY
rm -rf $Q/runs/$id; mkdir -p $Q/runs/$id
(cd $Q/runs && timeout $w nice -n 5 $RES/bin/$b $Q/decks/$id.nml > $Q/runs/$id.stdout 2>&1)
echo "$id rc=$? $(grep -E '^status=|reached_time_s|termination_reason|refine_raises' $Q/runs/$id/run_status.txt 2>/dev/null | tr -s ' ' | tr '\n' ' ') last_t=$(tail -1 $Q/runs/$id/steps.csv | cut -d, -f2)"
}
run0 T18_P_0724 prims_f_r278_g "restart_write='ALL' time_dim=0.0724" 1500
ls $Q/runs/T18_P_0724 | grep -i restart | tail -3
O=$Q/fdiag_t18; mkdir -p $O
PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=3000 bash $T/rep8r.sh T18_P_0724 restart.dat T18_FD prims_f_r278_fdiag 0.08 ""
grep -hE "^status|^reached" $Q/runs/T18_FD/run_status.txt
head -3 $O/asfail.txt | cut -c1-400; tail -1 $O/asfail.txt | cut -c1-400
run0 T18_S5_LEGACYEV prims_f_r278_g "junction_t1_curve_events='LEGACY'" 1500
run0 T18_S6_REFINE prims_f_r278_j "junction_t1_curve_step='REFINE'" 1500
echo T18B.DONE
