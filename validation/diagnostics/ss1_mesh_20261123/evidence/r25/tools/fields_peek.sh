#!/bin/bash
f=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/runs/E6_LCPC/fields.csv
head -1 $f; sed -n 2,3p $f | cut -c1-300; wc -l < $f; cut -d, -f1 $f | uniq | sed -n '2,5p'
ls ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/*.py | xargs -n1 basename | tr '\n' ' '
