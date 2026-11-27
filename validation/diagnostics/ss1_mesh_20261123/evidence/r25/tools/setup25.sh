#!/bin/bash
# R25 infrastructure in RES/r25 (no deletion; refuses to overwrite existing scripts)
set -u; exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25
mkdir -p $Q/runs $Q/decks $Q/logs $Q/jobs $Q/analysis $Q/guard/running $Q/guard_test $Q/incidents
for f in job.sh rerun.sh resume.sh guard25.sh; do [ -e $Q/$f ] && { echo "exists $Q/$f"; exit 1; }; done
sed -e 's#Q=$RES/r24#Q=$RES/r25#' -e 's#BIN24:?BIN24#BIN25:?BIN25#' -e 's#round 24#round 25#' -e 's#(binary BIN24)#(binary BIN25)#' $RES/r24/job.sh > $Q/job.sh
sed -e 's#Q=$RES/r24#Q=$RES/r25#' -e 's#BIN24:?BIN24#BIN25:?BIN25#' -e 's#round 24#round 25#' -e 's#binary BIN24#binary BIN25#' $RES/r24/rerun.sh > $Q/rerun.sh
cat > $Q/resume.sh <<'EOF'
#!/bin/bash
# usage: resume.sh RUN_DIR NEW_ID [overrides...]  continue a killed run of ANY round from its newest complete restart
# file (atomic writes: restart.dat / restart_stepN.dat are never partial). Binary BIN25.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; r=$1; id=$2; shift 2
f=$(ls -t $r/restart_step*.dat 2>/dev/null | head -1); [ -z "$f" ] && f=$r/restart.dat
[ -f "$f" ] || { echo "no restart file in $r"; exit 2; }
tail -c 8 "$f" | grep -q ENDPRIMS || { echo "restart file without end marker: $f"; exit 3; }
echo "resume $r from $f"
bash $Q/rerun.sh $r $id "restart_file='$f'" "initial_u_file=''" "$@"
EOF
cp $S/guard25.sh $S/slot25.sh $Q/; cp $S/slot25.sh $Q/jobs/
grep -n 'r24\|BIN24' $Q/job.sh $Q/rerun.sh $Q/resume.sh || echo "no r24 references left"
ls -la $Q
