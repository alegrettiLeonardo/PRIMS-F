#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
for p in $(pgrep -f '[p]0_rst5.sh') $(pgrep -f '[c]heck_restart_determinism.sh'); do kill $p && echo "killed $p"; done
sleep 1
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do tr '\0' ' ' < /proc/$p/cmdline | grep -q 'p0_restart_final/' && kill $p && echo "killed solver $p"; done
sleep 3; for p in $(pgrep -f '[r]un_guarded.py.*p0_restart_final/'); do kill $p; done
cp $S/p0_rst6.sh $Q/; bash $Q/seq27.sh p0rst6 $Q/p0_rst6.sh
