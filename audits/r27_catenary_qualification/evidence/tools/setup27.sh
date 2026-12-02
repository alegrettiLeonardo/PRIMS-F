#!/bin/bash
# R27 infrastructure: launchers derived from R26 (paths/names 26 -> 27), guard27, aux memory wrapper; guard test
set -u
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27; S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
mkdir -p $Q/{runs,decks,logs,jobs,guard,incidents,analysis}
for f in slot priority launch rerun resume compact; do
  sed -e 's/r26/r27/g; s/guard26/guard27/g; s/G26/G27/g; s/slot26/slot27/g; s/26\.sh/27.sh/g; s/BIN26/BIN27/g; s/round 26/round 27/g; s/R26/R27/g' $RES/r26/${f}26.sh > $Q/${f}27.sh
done
# rerun27: default binary stays the R26 final (defaults byte-identical) unless BIN27 is given
sed -i 's#prims_f_r25_final#prims_f_r26_final#' $Q/rerun27.sh
cp $S/guard27.sh $Q/guard27.sh
cat > $Q/aux27.sh <<'EOF'
#!/bin/bash
# usage: aux27.sh command...   auxiliary analysis process with a hard address-space cap (P-1.3), default 3 GiB
exec prlimit --as=$(( ${AUX_AS_MB:-3072} * 1048576 )) -- "$@"
EOF
chmod +x $Q/*.sh
grep -n 'r26\|26\.sh' $Q/*27.sh | grep -v '^.*#' | head
ls /usr/bin/time 2>&1; which prlimit; nproc; grep -c processor /proc/cpuinfo
# --- guard test (fake C: values; real disk never filled) ---
T=$Q/guard_test; rm -rf $T; mkdir -p $T
GUARD_PERIOD=2 AUX_MAX_MB=200 setsid nohup bash $Q/guard27.sh $T > $T/guard.log 2>&1 < /dev/null &
gp=$!; sleep 6
python3 -c "import time; a=bytearray(300*1024*1024); time.sleep(30)" &
pp=$!; sleep 8
kill -0 $pp 2>/dev/null && echo "AUX TEST FAIL: python still alive" || echo "AUX TEST PASS: python killed"
cat $T/aux_kills.log 2>/dev/null
echo 9000 > $T/fake_avail_mb; sleep 5; echo "fake 9000 -> state $(tail -1 $T/samples.tsv | cut -f13) maxrun $(cat $T/MAXRUN)"
echo 4000 > $T/fake_avail_mb; sleep 6; kill -0 $gp 2>/dev/null && echo "guard alive (unexpected)" || echo "guard exited on fake 4000 MB"; ls $T/STOP_* 2>&1; tail -3 $T/samples.tsv | cut -f1,2,12,13,14,17,18
# windows-side query dry run (no kill): list Git-Bash tool processes with ws > 1 MB
/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -Command 'Get-Process grep,sed,awk,gawk,head,tail,cat,sort,uniq,python,python3,bash,find,xargs -ErrorAction SilentlyContinue | Where-Object { $_.WorkingSet64 -gt 1048576 -and $_.Path -like "*Git*" } | ForEach-Object { "SEEN {0} {1} {2}" -f $_.Id,$_.ProcessName,[int]($_.WorkingSet64/1MB) }' | tr -d '\r' | head -5
