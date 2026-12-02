#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r275
BINTAG=g WINS=" " bash $Q/q275.sh
bash $Q/win.sh g I2M "A:T3C05 A:T4C01 B:T4C06 A:T3C12"
bash $Q/win.sh g IMM "A:T3C05 A:T4C01 B:T4C06 A:T3C12"
