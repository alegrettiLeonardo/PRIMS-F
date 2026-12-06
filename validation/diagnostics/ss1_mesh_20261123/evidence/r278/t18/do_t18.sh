#!/bin/bash
# R27.8 T4C18 startup stall: pre-declared variant matrix (from t=0, time_dim=1.0 s, wall cap 1500 s each)
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
src=KG_T4C18_N51
run0(){ id=$1; ex=$2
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
(cd $Q/runs && timeout 1500 nice -n 5 $RES/bin/prims_f_r278_g $Q/decks/$id.nml > $Q/runs/$id.stdout 2>&1)
echo "$id rc=$? $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$id/run_status.txt 2>/dev/null | tr -s ' ' | tr '\n' ' ') last_t=$(tail -1 $Q/runs/$id/steps.csv | cut -d, -f2)"
}
run0 T18_S1_LINEAR "junction_t1_acoustic_curve='LINEAR' junction_t1_curve_events='LEGACY'"
run0 T18_S2_BURRTD "junction_trace_regime='BURR_TD' burr_probe_basis='STATE'"
run0 T18_S3_R277 "junction_trace_regime='BURR_TD' burr_probe_basis='STATE' junction_t1_acoustic_curve='LINEAR' junction_t1_curve_events='LEGACY'"
run0 T18_S4_TRACEOFF "junction_trace_regime='OFF' burr_probe_basis='STATE'"
echo T18.DONE
