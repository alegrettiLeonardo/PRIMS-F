#!/bin/bash
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25; G=$Q/guard
date -Is; df -m --output=avail /mnt/c | tail -1 | sed 's/^/C: avail MB /'
ls $G; cat $G/STOP_* 2>/dev/null
awk -F'\t' 'NR==1 || ($1>="16:34:00" && $1<="16:38:00")' $G/samples.tsv | cut -f1-13
pgrep -af '^[^ ]*bin/prims_f|guard25' | grep -v pgrep | cut -c1-120
ls -la --time-style=+%H:%M:%S $Q/runs | tail -5
/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -Command '$p=Get-CimInstance Win32_PageFileUsage; "pagefile alloc {0} MB cur {1} peak {2}" -f $p.AllocatedBaseSize,$p.CurrentUsage,$p.PeakUsage; Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 6 Name,Id,@{n="WS_MB";e={[int]($_.WorkingSet64/1MB)}},@{n="PM_MB";e={[int]($_.PagedMemorySize64/1MB)}} | Format-Table -AutoSize | Out-String -Width 200' 2>/dev/null | tr -d '\r'
