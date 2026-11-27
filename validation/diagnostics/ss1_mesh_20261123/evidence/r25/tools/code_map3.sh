#!/bin/bash
F=~/Documentos/PRIMS-F-ss1-mesh-20261123/scr/module_simulate_pipe_riser.f90
for r in 10,22 3325,3375 3600,3612 4195,4226 5410,5420 5574,5592; do echo "=== $r"; sed -n "${r}p" $F; done
