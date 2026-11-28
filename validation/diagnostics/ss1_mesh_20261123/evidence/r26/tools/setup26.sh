#!/bin/bash
# R26 infrastructure in RES/r26: guard26 / slot26 / compact26 / r26_io + launchers; start the production guard.
set -u; exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r26
mkdir -p $Q/{runs,decks,logs,guard,guard_test,analysis,jobs,incidents}
for f in guard26.sh slot26.sh compact26.sh r26_io.py; do cp $S/$f $Q/$f; done
cat > $Q/rerun26.sh <<'EOF'
#!/bin/bash
# usage: rerun26.sh SRC_RUN_DIR_OF_ANY_ROUND NEW_ID overrides...   (effective deck of SRC as base; binary BIN26)
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26
src=$1; id=$2; shift 2; deck=$(dirname $(dirname $src))/decks/$(basename $src).nml
export BIN=${BIN26:-$RES/bin/prims_f_r25_final} RUNS=$Q/runs DECKS=$Q/decks WINDOW_S=${WINDOW_S:-3600} MIN_ADVANCE_S=${MIN_ADVANCE_S:-1e-5} BASE=$deck NOTE="round 26 rerun of $src as $id"
$D/run_preflight.sh $id ${WALL:-86000} "$@" > $Q/logs/$id.log 2>&1
EOF
cat > $Q/resume26.sh <<'EOF'
#!/bin/bash
# usage: resume26.sh RUN_DIR NEW_ID [overrides...]  continue a killed run of ANY round from its newest complete restart file
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; r=$1; id=$2; shift 2
f=$(ls -t $r/restart_step*.dat 2>/dev/null | head -1); [ -z "$f" ] && f=$r/restart.dat
[ -f "$f" ] || { echo "no restart file in $r"; exit 2; }
tail -c 8 "$f" | grep -q ENDPRIMS || { echo "restart file without end marker: $f"; exit 3; }
cp "$f" $Q/decks/$id.restart_source.dat; echo "resume $r from $f (copy decks/$id.restart_source.dat)"
bash $Q/rerun26.sh $r $id "restart_file='$Q/decks/$id.restart_source.dat'" "initial_u_file=''" "$@"
EOF
cat > $Q/launch26.sh <<'EOF'
#!/bin/bash
# usage: launch26.sh CLASS EST_MB rerun|resume SRC NEW_ID overrides...
# background chain: slot26 (guard caps) -> rerun26/resume26 -> verified lossless compaction of the finished run
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; cls=$1; est=$2; kind=$3; src=$4; id=$5; shift 5
[ -e $Q/runs/$id ] && { echo "run $id exists"; exit 2; }
printf '%q ' "$@" > $Q/jobs/$id.args; echo "$cls $est $kind $src $id" > $Q/jobs/$id.job
cat > $Q/jobs/$id.sh <<EOS
#!/bin/bash
cd $Q
bash $Q/slot26.sh $cls $est bash $Q/${kind}26.sh $src $id $(cat $Q/jobs/$id.args)
rc=\$?; echo "\$(date -Is) $id exit \$rc" >> $Q/logs/finished.log
[ -d $Q/runs/$id ] && bash $Q/compact26.sh $Q/runs/$id >> $Q/logs/$id.compact.log 2>&1
EOS
setsid nohup bash $Q/jobs/$id.sh > $Q/logs/$id.launch.log 2>&1 < /dev/null &
sleep 3; pgrep -af "[j]obs/$id.sh" > /dev/null && echo "queued $id ($cls, $est MB)" || echo "LAUNCH FAILED $id"
EOF
chmod +x $Q/*.sh
pgrep -f '[g]uard26.sh .*r26/guard ' > /dev/null && echo "guard26 already running" || {
  cd $Q && setsid nohup bash $Q/guard26.sh $Q/guard bin/prims_f > $Q/guard/guard.out 2>&1 < /dev/null &
  sleep 8; }
pgrep -af '[g]uard26.sh'; echo "MAXRUN $(cat $Q/guard/MAXRUN) MAXHEAVY $(cat $Q/guard/MAXHEAVY) MAXLIGHT $(cat $Q/guard/MAXLIGHT) budget $(cat $Q/guard/LAUNCH_BUDGET_MB)"
tail -2 $Q/guard/samples.tsv
ls $RES/bin | tail -8; sha256sum $RES/bin/prims_f_r25_final | cut -c1-16
