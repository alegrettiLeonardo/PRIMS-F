#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
mkdir -p $W/tests/fixtures/domain_guard
cp $RES/r26/decks/M26_T3C02.nml $W/tests/fixtures/domain_guard/M26_T3C02.nml
cd $W && timeout 600 python3 -m pytest -q -p no:cacheprovider tests/test_domain_guard.py 2>&1 | tail -15
# all 41 R26 decks through the guard (warn mode): verdict per case
for f in $RES/r26/decks/M26_T[34]C*.nml; do
  c=$(basename $f .nml | sed 's/M26_//'); case $c in *_*) continue;; esac
  v=$(python3 $W/scripts/domain_guard.py $f --mode warn | head -1 | awk '{print $2}'); echo "$c $v"
done | sort | awk '{print}' | column -c 200
