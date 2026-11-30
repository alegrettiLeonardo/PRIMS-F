#!/bin/bash
# usage: launch27.sh CLASS EST_MB rerun|resume SRC NEW_ID overrides...
# background chain: slot27 (guard caps) -> rerun26/resume26 -> verified lossless compaction of the finished run
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; cls=$1; est=$2; kind=$3; src=$4; id=$5; shift 5
[ -e $Q/runs/$id ] && { echo "run $id exists"; exit 2; }
if [ $# -gt 0 ]; then printf '%q ' "$@" > $Q/jobs/$id.args; else : > $Q/jobs/$id.args; fi; echo "$cls $est $kind $src $id" > $Q/jobs/$id.job
cat > $Q/jobs/$id.sh <<EOS
#!/bin/bash
cd $Q
bash $Q/slot27b.sh $cls $est bash $Q/${kind}27.sh $src $id $(cat $Q/jobs/$id.args)
rc=\$?; echo "\$(date -Is) $id exit \$rc" >> $Q/logs/finished.log
[ -d $Q/runs/$id ] && bash $Q/compact27.sh $Q/runs/$id >> $Q/logs/$id.compact.log 2>&1
EOS
setsid nohup bash $Q/jobs/$id.sh > $Q/logs/$id.launch.log 2>&1 < /dev/null &
sleep 3; pgrep -af "[j]obs/$id.sh" > /dev/null && echo "queued $id ($cls, $est MB)" || echo "LAUNCH FAILED $id"
