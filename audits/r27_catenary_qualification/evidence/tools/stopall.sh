#!/bin/bash
# stop every R27 job (queued launchers, sequential scripts) and its solvers; the guard keeps running
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
for pat in '[j]obs/B27_' '[p]1_fixB.sh' '[p]0_rst3.sh' '[c]heck_restart_determinism.sh' '[s]lot27.sh' '[r]erun27.sh' '[r]un_preflight.sh'; do
  for p in $(pgrep -f "$pat"); do kill $p 2>/dev/null && echo "killed $pat $p"; done
done
sleep 2
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do tr '\0' ' ' < /proc/$p/cmdline | grep -q '/r27/' && kill $p && echo "killed solver $p"; done
sleep 2; echo "solvers left: $(pgrep -c -f '^[^ ]*bin/prims_f')"; pgrep -af '[g]uard27' | head -2
for d in $Q/runs/B27_*; do [ -d $d ] && mv $d $Q/runs/killed_$(basename $d)_$(date +%H%M%S); done
for f in $Q/decks/B27_*; do [ -f $f ] && mv $f $Q/decks/killed_$(basename $f); done
mv $Q/p0_restart $Q/p0_restart_try2 2>/dev/null; rm -f $Q/guard/running/*.est_mb
ls $Q/runs | grep -c killed_
