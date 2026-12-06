#!/bin/bash
# R27.8 reproducer from a restart file of a finished run.
# usage: rep8r.sh SRC_RUN RESTART_BASENAME NEW_ID BINARY_NAME TIME_DIM ["extra"]  (restart file = $Q/runs/SRC_RUN/RESTART_BASENAME, read only)
#   deck = $Q/decks/SRC_RUN.nml with out_dir/regime renamed, restart_file = $Q/runs/SRC_RUN/restart_step<STEP>.dat,
#   restart_write='OFF', time_dim=TIME_DIM, then the extra assignments (last assignment wins).
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
src=$1; k=$2; id=$3; b=$4; td=$5; ex=$6
python3 - $Q/decks/$src.nml $Q/decks/$id.nml $src $id $Q/runs/$src/$k "$td" "$ex" <<'PY'
import sys
s, d, a, b, rf, td, ex = sys.argv[1:]
t = open(s).read().replace('/runs/' + a + "'", '/runs/' + b + "'").replace("regime='" + a + "'", "regime='" + b + "'")
k = t.rstrip().rfind('/')
t = "! R27.8 reproducer of %s from %s with: %s\n" % (a, rf, ex) + t.rstrip()[:k] + \
    "  restart_file='%s'\n  restart_write='OFF'\n  initial_u_file=''\n  time_dim=%s\n  %s\n/\n" % (rf, td, ex)
open(d, 'w').write(t)
PY
rm -rf $Q/runs/$id; mkdir -p $Q/runs/$id
(cd $Q/runs && timeout ${REPWALL:-3600} nice -n 5 $RES/bin/$b $Q/decks/$id.nml > $Q/runs/$id.stdout 2>&1)
echo "$id: $(grep -E '^status=|reached_time_s|termination_reason' $Q/runs/$id/run_status.txt 2>/dev/null | tr -s ' ' | tr '\n' ' ') $(grep -h acoustic_integral_curves_and_located_switches $Q/runs/$id/run_status.txt 2>/dev/null)"
