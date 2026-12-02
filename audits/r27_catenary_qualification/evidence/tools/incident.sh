#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; F=$Q/incidents/EMERGENCY_20261130T0838.txt; mkdir -p $Q/incidents
{
echo "R27 disk EMERGENCY 2026-11-30 08:38:53 (-03)"
echo "guard27: C_avail 9945 MB at 08:38:21 -> 2541 MB at 08:38:53 (-7.4 GB in 32 s); floor 5120 MB -> EMERGENCY"
echo "killed (atomic restart files kept): R27_T3C03 (t 1619.5 s), R27_T3C12 (803.8 s), R27_T3C18 (19.1 s), B27_T4C09 (2131.1 s)"
echo "WSL VHDX unchanged (236356 MB); R27 results directory 578 MB; pagefile 14177 -> 15208 MB"
echo "writes on C: in the 30 min before 08:41 (Windows scan of recently modified files, any size):"
echo "  C:\\Users\\leonardoab\\Documents\\rotordin_frontend\\.git  1931 MB (4803 files; another session's git objects, 08:21-08:40)"
echo "  C:\\Users\\leonardoab\\Documents\\rotordin_frontend\\artifacts  494 MB"
echo "  C:\\Users\\leonardoab\\AppData\\Local\\Microsoft  2187 MB"
echo "the 7.4 GB burst of 08:38:21-53 is not fully explained by files visible to a user scan (system areas need elevation)"
echo "nothing of R27 was deleted; no administrative action; queue paused (STOP_EMERGENCY kept) until C: recovers"
echo "--- guard samples 08:30-08:39"
awk -F'\t' 'NR>1' $Q/guard/samples.tsv | tail -20 | cut -f1-13
} > $F
cat $F | head -12
for d in R27_T3C03 R27_T3C12 R27_T3C18 B27_T4C09; do ls -la --time-style=+%H:%M:%S $Q/runs/$d/restart.dat 2>/dev/null | awk '{print $6, $7, $5}'; done
