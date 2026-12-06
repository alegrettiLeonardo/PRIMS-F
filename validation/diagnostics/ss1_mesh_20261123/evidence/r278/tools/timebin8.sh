#!/bin/bash
# R27.8 P6.6: wrapper used as BIN by q16. Runs the real binary ($REALBIN) under /usr/bin/time -v; the report goes to
# <runs>/<deck name>.time (deck = $1, as passed by run_guarded.py).
d=$(basename "${1%.nml}")
exec /usr/bin/time -v -o /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278/runs/$d.time "${REALBIN:?}" "$@"
