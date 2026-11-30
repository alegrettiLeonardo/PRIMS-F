#!/bin/bash
# Incident 2026-11-28 12:52 (EMERGENCY): record, re-arm the guard (it starts in PAUSE while the budget is negative),
# queue checkpoint resumes of the 4 killed runs (they wait for the guard caps like every job).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; G=$Q/guard; I=$Q/incidents
F=$I/EMERGENCY_20261128T1252.txt
{
echo "EMERGENCY 2026-11-28T12:52:09-03:00 -- C_avail 4124 MB < FLOOR 5120 MB; guard killed the 4 solvers and exited (as designed)."
echo "guard STOP file: $(cat $G/STOP_EMERGENCY)"
echo "Cause (identified on the Windows side, not the campaign): an operator command (Git-Bash grep -o with a bounded"
echo "repetition .{0,30000} over the 212 MB session transcript) built a huge regex automaton: grep.exe PID 4712 reached"
echo "15.0 GB private memory (7.4 GB working set); Windows extended pagefile.sys 14.3 -> 25.0 GB; C: free fell to 0.3 GB"
echo "at 12:55. The Windows task stop did not terminate the Git-Bash pipeline children; grep/head/sed were killed by PID at"
echo "12:57 (Stop-Process). Pagefile released 25.0 -> 19.6 GB (12:57) and stayed there (alloc 20112 MB, used 3532 MB);"
echo "C: free 5.68 GB at 12:59 (11.7 GB before the incident). The remaining ~5.3 GB pagefile extension is released by"
echo "Windows when no longer in use or at a reboot (user decision; no administrative action taken)."
echo "WSL/ext4 safety: VHDX 236356 MB unchanged throughout, ext4 used 204.4 GB (no VHDX growth needed, no I/O error)."
echo "Killed runs (checkpoint/restart files 12:48-12:51, end marker checked by resume26): G26_E_N51, P3T_E51_dt015,"
echo "M26_T4C07, M26_T3C19 -> resumed as *_R (time series stitched for the analysis, r26_stitch.py). No result lost."
echo "Lesson: never run grep -o with large bounded repetitions on big files; long Git-Bash pipelines must be killed by PID."
} > $F
mv $G/STOP_EMERGENCY $I/STOP_EMERGENCY_20261128T1252.txt
cd $Q && setsid nohup bash $Q/guard26.sh $Q/guard bin/prims_f >> $Q/guard/guard.out 2>&1 < /dev/null &
sleep 40; tail -2 $G/samples.tsv | cut -f1,2,7,12-16; cat $G/MAXRUN $G/MAXLIGHT $G/MAXHEAVY | tr '\n' ' '; echo
for p in "G26_E_N51 MEDIUM 60" "P3T_E51_dt015 MEDIUM 30" "M26_T4C07 MEDIUM 90" "M26_T3C19 MEDIUM 60"; do
  set -- $p; [ -e $Q/runs/${1}_R ] && continue
  bash $Q/launch26.sh $2 $3 resume $Q/runs/$1 ${1}_R | grep -v '^queued' || true
done
ls $Q/jobs/*_R.sh; cat $F | head -3
