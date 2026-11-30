#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123
cd $W && timeout 900 prlimit --as=3221225472 -- python3 -m pytest -q -p no:cacheprovider tests/test_regime_classifier.py 2>&1 | tail -25
