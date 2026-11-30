#!/bin/bash
for p in $(pgrep -f '[p]0_rst3.sh') $(pgrep -f '[c]heck_restart_determinism.sh'); do kill $p 2>/dev/null && echo "killed script $p"; done
sleep 1
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do tr '\0' ' ' < /proc/$p/cmdline | grep -q p0_restart && kill $p && echo "killed solver $p"; done
sleep 2; pgrep -af '[p]rims_f' | head
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; mv $Q/p0_restart $Q/p0_restart_try1 && echo "moved first attempt to p0_restart_try1"
