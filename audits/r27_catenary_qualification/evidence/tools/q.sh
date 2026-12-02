#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27
ls -d $Q/build_recdiag 2>/dev/null; cat $Q/logs/fixA.bg.log 2>/dev/null | grep -v '^ *[0-9]* |' | tail -5
ls $Q/guard/seq; for f in $Q/guard/seq/*; do cat $f | cut -c1-150; done
pgrep -af 'slot27b.sh' | cut -c1-160
