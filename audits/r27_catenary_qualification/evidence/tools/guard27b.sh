#!/bin/bash
# R27 guard27b (MAXCAP, commit-pressure pause) - derived from guard27. usage: guard27.sh STATE_DIR [KILL_PATTERN]
# = guard26 (C: avail, ext4, VHDX, Windows commit/limit, pagefile, WSL MemAvailable; budget per activity; PREVENTIVE /
# EMERGENCY stops; caps MAXRUN 4/2/0, MAXHEAVY, MAXLIGHT) PLUS the R26 incident mitigation (P-1.3):
#  * auxiliary WSL processes (anything that is not a solver) with RSS > AUX_MAX_MB are killed and logged (aux_kills.log);
#  * auxiliary Windows text tools (grep/sed/awk/head/tail/cat/sort/python/bash under Git Bash) with working set >
#    WIN_AUX_MAX_MB are stopped and logged (the R26 12:52 emergency was a 15 GB Git-Bash grep.exe);
#  * pagefile growth > PF_ALARM_MB above the value at guard start is logged (pf_alarm.log);
#  * solver peak RSS (VmHWM) is sampled per pid into rss/<pid>.tsv (cmdline id + max VmHWM) for the baseline records;
#    solvers above SOLVER_MAX_MB are killed and logged as RESOURCE_LIMIT.
G=$1; PAT=${2:-bin/prims_f}; mkdir -p $G/running $G/rss
FLOOR=5120; CKPT=512; T_REACT=60; EXT_RESERVE=${EXT_RESERVE:-4096}; HEAVY_MB=${HEAVY_MB:-1024}
AUX_MAX_MB=${AUX_MAX_MB:-3072}; WIN_AUX_MAX_MB=${WIN_AUX_MAX_MB:-2048}; SOLVER_MAX_MB=${SOLVER_MAX_MB:-4096}; PF_ALARM_MB=${PF_ALARM_MB:-2048}
VHDX=/mnt/c/Users/leonardoab/AppData/Local/wsl/{f05b2a5a-4ddc-4f93-8204-2d4dc7a38740}/ext4.vhdx
PS=/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
vh0=$(( $(stat -c %s "$VHDX" 2>/dev/null || echo 0) / 1048576 ))
[ -f $G/samples.tsv ] || echo -e "time\tC_avail_MB\text4_used_MB\tvhdx_MB\tcommit_MB\tcommit_limit_MB\tpagefile_MB\twsl_memavail_MB\trate2min_MBps\tPF_need_MB\tC_growth_MB\tbudget_MB\tstate\tmaxrun\tmaxheavy\tnrun\tmax_solver_rss_MB\tmax_aux_rss_MB" > $G/samples.tsv
k=0; pf=0; pf0=-1; cm=0; cl=0; declare -a hist_t hist_a
killsolvers() { for p in $(pgrep -f "^[^ ]*bin/prims_f"); do
  tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null | grep -q -- "$PAT" && kill $p && printf '%s ' $p; done; }
while true; do
  now=$(date +%s)
  if [ -f $G/fake_avail_mb ]; then a=$(cat $G/fake_avail_mb); else a=$(df --output=avail -BM /mnt/c | tail -1 | tr -dc 0-9); fi
  e4=$(df --output=used -BM / | tail -1 | tr -dc 0-9); vh=$(( $(stat -c %s "$VHDX" 2>/dev/null || echo 0) / 1048576 ))
  if [ $((k % 2)) = 0 ]; then
    out=$($PS -NoProfile -NonInteractive -Command '$o=Get-CimInstance Win32_OperatingSystem; $p=Get-CimInstance Win32_PageFileUsage; "{0} {1} {2}" -f $o.TotalVirtualMemorySize,$o.FreeVirtualMemory,$p.AllocatedBaseSize; Get-Process grep,sed,awk,gawk,head,tail,cat,sort,uniq,python,python3,bash,find,xargs -ErrorAction SilentlyContinue | Where-Object { $_.WorkingSet64 -gt '$((WIN_AUX_MAX_MB*1048576))' -and $_.Path -like "*Git*" } | ForEach-Object { "KILL {0} {1} {2}" -f $_.Id,$_.ProcessName,[int]($_.WorkingSet64/1MB); Stop-Process -Id $_.Id -Force }' 2>/dev/null | tr -d '\r')
    read -r tv fv pa <<< "$(echo "$out" | head -1)"
    [ -n "$tv" ] && { cl=$((tv/1024)); cm=$(((tv-fv)/1024)); pf=$pa; [ $pf0 -lt 0 ] && pf0=$pf; }
    echo "$out" | grep '^KILL' | while read -r _ id nm ws; do echo "$(date -Is) windows aux $nm pid $id ws ${ws} MB stopped" >> $G/aux_kills.log; done
    [ $pf0 -ge 0 ] && [ $((pf - pf0)) -gt $PF_ALARM_MB ] && echo "$(date -Is) pagefile ${pf} MB (start ${pf0})" >> $G/pf_alarm.log
  fi
  ma=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
  # memory of WSL processes: solvers (peak tracking, hard cap) and auxiliary tools (hard cap)
  msr=0; mar=0
  for p in $(ps -u $(id -u) -o pid=,rss= --sort=-rss | awk -v m=256000 '$2>m{print $1}'); do   # own processes only (never system services)
    cmd=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null) || continue; rss=$(awk '/VmRSS/{print int($2/1024)}' /proc/$p/status 2>/dev/null); [ -z "$rss" ] && continue
    case "$cmd" in
      */bin/prims_f*) hwm=$(awk '/VmHWM/{print int($2/1024)}' /proc/$p/status); echo -e "$(date +%s)\t$hwm\t$cmd" > $G/rss/$p.last
                      [ $hwm -gt $msr ] && msr=$hwm
                      [ $rss -gt $SOLVER_MAX_MB ] && { kill $p; echo "$(date -Is) RESOURCE_LIMIT solver pid $p rss ${rss} MB: $cmd" >> $G/aux_kills.log; } ;;
      *) [ $rss -gt $mar ] && mar=$rss
         [ $rss -gt $AUX_MAX_MB ] && { kill $p; echo "$(date -Is) wsl aux pid $p rss ${rss} MB killed: ${cmd:0:200}" >> $G/aux_kills.log; } ;;
    esac
  done
  hist_t+=($now); hist_a+=($a)
  while [ ${#hist_t[@]} -gt 1 ] && [ $((now - hist_t[0])) -gt 120 ]; do hist_t=("${hist_t[@]:1}"); hist_a=("${hist_a[@]:1}"); done
  dtw=$((now - hist_t[0])); rate=0; [ $dtw -gt 0 ] && rate=$(( (hist_a[0] - a) / dtw )); [ $rate -lt 0 ] && rate=0
  est=0; mem=1024; nrun=$(pgrep -c -f "^[^ ]*bin/prims_f")
  for f in $G/running/*.est_mb; do [ -f "$f" ] && est=$((est + $(cat $f))); done
  mem=$((mem + 300 * nrun))
  pfn=0; [ $cl -gt 0 ] && pfn=$((cm + mem - cl)); [ $pfn -lt 0 ] && pfn=0
  cg=$((e4 + est - vh + 2048)); [ $cg -lt 0 ] && cg=0; gv=$((vh - vh0)); [ $gv -gt 0 ] && cg=$((cg + gv))
  budget=$((a - FLOOR - CKPT - EXT_RESERVE - pfn - cg)); echo $budget > $G/LAUNCH_BUDGET_MB
  st=OK
  if [ $budget -ge 0 ]; then mx=4; elif [ $budget -ge -2048 ]; then mx=2; st=REDUCED; else mx=0; st=PAUSE; fi
  mh=0; [ $budget -ge $HEAVY_MB ] && mh=1
  ml=0; [ $a -gt $((FLOOR + CKPT + 2048)) ] && ml=2; [ $mx -gt $ml ] && ml=$mx
  cap=${MAXCAP:-4}; [ $mx -gt $cap ] && mx=$cap; [ $ml -gt $cap ] && ml=$cap
  if [ $cl -gt 0 ] && [ $((cl - cm)) -lt ${COMMIT_MARGIN_MB:-6144} ]; then mx=0; ml=0; mh=0; st=COMMIT_PAUSE; fi
  echo $mx > $G/MAXRUN; echo $mh > $G/MAXHEAVY; echo $ml > $G/MAXLIGHT
  pred=$((a - rate * T_REACT))
  if [ $a -lt $FLOOR ]; then st=EMERGENCY; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB killed: $ks" > $G/STOP_EMERGENCY
  elif [ $pred -lt $((FLOOR + CKPT)) ]; then st=PREVENTIVE; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB rate ${rate} MB/s predicted ${pred} MB killed: $ks" > $G/STOP_PREVENTIVE
  fi
  echo -e "$(date +%H:%M:%S)\t$a\t$e4\t$vh\t$cm\t$cl\t$pf\t$ma\t$rate\t$pfn\t$cg\t$budget\t$st\t$mx\t$mh\t$nrun\t$msr\t$mar" >> $G/samples.tsv
  [ "$st" = EMERGENCY ] || [ "$st" = PREVENTIVE ] && exit 1
  [ -f $G/GUARD_EXIT ] && exit 0
  k=$((k+1)); sleep ${GUARD_PERIOD:-30}
done
