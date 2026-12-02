#!/bin/bash
# install slot27b + launch27b (launch27 with slot27b) + seq27 (sequential job holding one token)
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
cp $S/slot27b.sh $Q/slot27b.sh
sed 's#slot27.sh#slot27b.sh#' $Q/launch27.sh > $Q/launch27b.sh
cat > $Q/seq27.sh <<'EOF'
#!/bin/bash
# usage: seq27.sh NAME script.sh [args]  -> detached sequential job occupying ONE semaphore token for its lifetime
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; n=$1; shift
setsid nohup bash $Q/slot27b.sh SEQ 200 bash "$@" > $Q/logs/$n.bg.log 2>&1 < /dev/null &
sleep 4; echo "seq job $n queued: $(pgrep -af "[s]lot27b.sh SEQ 200 bash $1" | head -1 | cut -c1-120)"
EOF
chmod +x $Q/*.sh; grep -n slot27b $Q/launch27b.sh
