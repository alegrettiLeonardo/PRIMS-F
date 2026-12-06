#!/bin/bash
# R27.8 P6.3: bitwise restart test of a finished run that kept restart_step<k>.dat files (restart_write='ALL').
# usage: rst8.sh RUN TMIN     (RUN = run id under $Q/runs with deck $Q/decks/RUN.nml)
# Restart R = same deck, restart_file = first restart_step file with t >= TMIN, restart_write='LAST', same binary
# (taken from the run's MANIFEST/BIN env). Method of baselines/check_restart.sh: every output after the restart step and
# the final checkpoint must be identical bit for bit. restart.dat is also compared and reported separately: its
# next_checkpoint_s may differ by one step (R20 scheduling: the restart file is written before next_checkpoint_s is
# advanced), which is I/O scheduling, not solution state.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
id=$1; tmin=$2; C=$Q/runs/$id; R=${id}_RST; RR=$Q/runs/$R
BINR=${RSTBIN:-$RES/bin/prims_f_r278_e}
set -- $(awk -F, -v t=$tmin 'NR>1&&$2>=t{print $1,$2}' $C/steps.csv | while read s tm; do [ -f $C/restart_step$s.dat ] && { echo "$s $tm"; break; }; done)
k=$1; tk=$2
[ -n "$k" ] || { echo "$(date +%T) rst8 $id: no restart_step file with t >= $tmin: NOT_RUN"; exit 2; }
python3 - $Q/decks/$id.nml $Q/decks/$R.nml $id $R $C/restart_step$k.dat <<'PY'
import sys
src, dst, a, b, rf = sys.argv[1:]
s = open(src).read().replace('/runs/' + a + "'", '/runs/' + b + "'").replace("regime='" + a + "'", "regime='" + b + "'")
k = s.rstrip().rfind('/')
s = s.rstrip()[:k] + "  restart_file='%s'\n  restart_write='LAST'\n  initial_u_file=''\n/\n" % rf
open(dst, 'w').write(s)
PY
rm -rf $RR; mkdir -p $RR
(cd $Q/runs && timeout ${RSTWALL:-7200} nice -n 5 $BINR $Q/decks/$R.nml > $RR.stdout 2>&1)
bad=""
for f in front.csv riser_front.csv gas_flux_limiter.csv conservation.csv boundary_conditions.csv momentum_ledger.csv; do
  [ -f $C/$f ] || continue
  a=$(awk -F, -v k=$k 'NR>1&&$1>k' $C/$f | sha256sum); b=$(awk 'NR>1' $RR/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
for f in monitor.csv fields.csv junction_transmission.csv; do
  a=$(awk -F, -v t=$tk 'NR>1&&$1+0>t+1e-12' $C/$f | sha256sum); b=$(awk 'NR>1' $RR/$f 2>/dev/null | sha256sum); [ "$a" = "$b" ] || bad="$bad $f"; done
cmp -s $C/checkpoint.dat $RR/checkpoint.dat || bad="$bad checkpoint.dat"
rs=$(cmp -l $C/restart.dat $RR/restart.dat 2>/dev/null | wc -l)
cur=$(grep -h acoustic_integral_curves_and_located_switches $RR/run_status.txt)
echo "$(date +%T) rst8 $id: restart after step $k (t = $tk s) -> $(grep -E '^status=|reached_time_s' $RR/run_status.txt | tr -s ' ' | tr '\n' ' ') [$cur]"
if [ -z "$bad" ]; then echo "$(date +%T) rst8 $id: PASS outputs after the restart step and final checkpoint identical bit for bit; restart.dat differing bytes: $rs"
else echo "$(date +%T) rst8 $id: FAIL differs in$bad; restart.dat differing bytes: $rs"; fi
