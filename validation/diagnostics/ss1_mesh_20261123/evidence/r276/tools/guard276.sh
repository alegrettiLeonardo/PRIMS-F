#!/bin/bash
# R27.6 copy of r26/tools/guard26.sh: floor taken from FLOOR_MB (env276.sh); launches are additionally gated by
# env276.sh may_launch (supervisor alive, no stop file, C: >= ALERT_MB, MAXHEAVY >= 1, no other solver running).
# R26 P-1.3/P-1.6 disk/memory guard. usage: guard26.sh STATE_DIR [KILL_PATTERN]
# Same sampling as guard25 (C: avail, ext4 used, VHDX size, Windows commit/limit, pagefile, WSL MemAvailable; 30 s).
# Budget model per ACTIVITY (R26): what the campaign itself can take from C: is budgeted; what external Windows
# processes take cannot be budgeted and is handled by the preventive stop (solver restart files are atomic, a killed
# run resumes bitwise from its last restart.dat).
#   budget = C_avail - FLOOR - CKPT - EXT_RESERVE - PF_need - C_growth
#   PF_need  = max(0, commit + CAMPAIGN_MEM - commit_limit)   pagefile growth the campaign's memory would force
#   C_growth = max(0, ext4_used + raw_estimates - VHDX + 2048) + VHDX growth since guard start
#   EXT_RESERVE = 4096 MB: margin for an external surge between two samples before the preventive stop acts
# Caps: MAXRUN 4 (budget >= 0) / 2 (-2048 <= budget < 0) / 0; MAXHEAVY 1 if budget >= HEAVY_MB (one heavy campaign
# at a time, user rule) else 0; MAXLIGHT 2 while C_avail > FLOOR + CKPT + 2048. PREVENTIVE stop when C_avail minus the
# drop predicted over T_REACT at the current 2-min rate falls below FLOOR + CKPT; EMERGENCY below FLOOR.
# Test mode: STATE_DIR/fake_avail_mb replaces the measured C: value (the real disk is never filled).
G=$1; PAT=${2:-bin/prims_f}; mkdir -p $G/running
FLOOR=${FLOOR_MB:-5120}; CKPT=512; T_REACT=60; EXT_RESERVE=${EXT_RESERVE:-4096}; HEAVY_MB=${HEAVY_MB:-1024}
VHDX=/mnt/c/Users/leonardoab/AppData/Local/wsl/{f05b2a5a-4ddc-4f93-8204-2d4dc7a38740}/ext4.vhdx
PS=/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
vh0=$(( $(stat -c %s "$VHDX" 2>/dev/null || echo 0) / 1048576 ))
[ -f $G/samples.tsv ] || echo -e "time\tC_avail_MB\text4_used_MB\tvhdx_MB\tcommit_MB\tcommit_limit_MB\tpagefile_MB\twsl_memavail_MB\trate2min_MBps\tPF_need_MB\tC_growth_MB\tbudget_MB\tstate\tmaxrun\tmaxheavy\tnrun" > $G/samples.tsv
k=0; pf=0; cm=0; cl=0; declare -a hist_t hist_a
killsolvers() { for p in $(pgrep -f "^[^ ]*bin/prims_f"); do
  tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null | grep -q -- "$PAT" && kill $p && printf '%s ' $p; done; }
while true; do
  now=$(date +%s)
  if [ -f $G/fake_avail_mb ]; then a=$(cat $G/fake_avail_mb); else a=$(df --output=avail -BM /mnt/c | tail -1 | tr -dc 0-9); fi
  e4=$(df --output=used -BM / | tail -1 | tr -dc 0-9); vh=$(( $(stat -c %s "$VHDX" 2>/dev/null || echo 0) / 1048576 ))
  if [ $((k % 2)) = 0 ]; then
    read -r tv fv pa < <($PS -NoProfile -NonInteractive -Command '$o=Get-CimInstance Win32_OperatingSystem; $p=Get-CimInstance Win32_PageFileUsage; "{0} {1} {2}" -f $o.TotalVirtualMemorySize,$o.FreeVirtualMemory,$p.AllocatedBaseSize' 2>/dev/null | tr -d '\r')
    [ -n "$tv" ] && { cl=$((tv/1024)); cm=$(((tv-fv)/1024)); pf=$pa; }
  fi
  ma=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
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
  echo $mx > $G/MAXRUN; echo $mh > $G/MAXHEAVY; echo $ml > $G/MAXLIGHT
  pred=$((a - rate * T_REACT))
  if [ $a -lt $FLOOR ]; then st=EMERGENCY; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB killed: $ks" > $G/STOP_EMERGENCY
  elif [ $pred -lt $((FLOOR + CKPT)) ]; then st=PREVENTIVE; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB rate ${rate} MB/s predicted ${pred} MB killed: $ks" > $G/STOP_PREVENTIVE
  fi
  echo -e "$(date +%H:%M:%S)\t$a\t$e4\t$vh\t$cm\t$cl\t$pf\t$ma\t$rate\t$pfn\t$cg\t$budget\t$st\t$mx\t$mh\t$nrun" >> $G/samples.tsv
  [ "$st" = EMERGENCY ] || [ "$st" = PREVENTIVE ] && exit 1
  [ -f $G/GUARD_EXIT ] && exit 0
  k=$((k+1)); sleep ${GUARD_PERIOD:-30}
done
