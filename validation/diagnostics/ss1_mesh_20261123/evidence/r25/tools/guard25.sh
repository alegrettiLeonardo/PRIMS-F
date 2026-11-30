#!/bin/bash
# R25 P-1.4 disk/memory guard (R24 guard24d logic + heavy-campaign cap). usage: guard25.sh STATE_DIR [KILL_PATTERN]
# Samples every 30 s: C: available (df /mnt/c), ext4 used, weg-linux VHDX size, Windows commit charge/limit and pagefile
# allocation (powershell.exe, every 60 s), WSL MemAvailable.
#   budget = C_avail - FLOOR - CKPT_RESERVE - R_ext - C_growth
#   R_ext    = max(PF_PEAK - PF_alloc_now, WORST_RATE * T_REACT)   external consumption the guard cannot prevent
#   C_growth = max(0, ext4_used + running_estimates - VHDX_size + 2048)   campaign bytes that would enlarge the VHDX
# Published caps: MAXRUN (all solver processes: 4 no risk, MAXRUN_RISK=2 when only the pagefile term makes the budget
# negative, 0 when even the worst observed rate does not fit) and MAXHEAVY (heavy campaigns: MAXHEAVY_OK=1, 0 when
# the worst-rate budget is negative). PREVENTIVE stop when C_avail minus the drop predicted over T_REACT at the current
# 2-min rate falls below FLOOR + CKPT_RESERVE: solver processes matching KILL_PATTERN are killed (their restart files
# are atomic) and STOP_PREVENTIVE is written; EMERGENCY below FLOOR. Test mode: STATE_DIR/fake_avail_mb replaces the
# measured C: value (the real disk is never filled).
G=$1; PAT=${2:-bin/prims_f}; mkdir -p $G
FLOOR=5120; CKPT=512; T_REACT=60
PF_PEAK=${PF_PEAK:-27808}          # MB, NTFS event 141 of 2026-11-26 15:51:43 (pagefile 27 807 973 376 B)
VHDX=/mnt/c/Users/leonardoab/AppData/Local/wsl/{f05b2a5a-4ddc-4f93-8204-2d4dc7a38740}/ext4.vhdx
PS=/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
[ -f $G/worst_rate_mbps ] || echo 280 > $G/worst_rate_mbps   # R24 13:37: 16.8 -> 7.1 GB in ~35 s
[ -f $G/samples.tsv ] || echo -e "time\tC_avail_MB\text4_used_MB\tvhdx_MB\tcommit_MB\tcommit_limit_MB\tpagefile_MB\twsl_memavail_MB\trate2min_MBps\tR_ext_MB\tC_growth_MB\tbudget_MB\tstate\tmaxrun\tmaxheavy" > $G/samples.tsv
k=0; pf=0; cm=0; cl=0; declare -a hist_t hist_a
# kill only processes whose EXECUTABLE is a PRIMS-F solver and whose command line contains the pattern (a plain
# pkill -f would also match this guard, whose own arguments contain the pattern: found by the R24 test)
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
  worst=$(cat $G/worst_rate_mbps); [ $rate -gt $worst ] && { worst=$rate; echo $worst > $G/worst_rate_mbps; }
  pfh=$((PF_PEAK - pf)); [ $pf = 0 ] && pfh=$PF_PEAK; [ $pfh -lt 0 ] && pfh=0
  rext=$((worst * T_REACT)); [ $pfh -gt $rext ] && rext=$pfh
  est=0; for f in $G/running/*.est_mb; do [ -f "$f" ] && est=$((est + $(cat $f))); done
  cg=$((e4 + est - vh + 2048)); [ $vh = 0 ] && cg=$est; [ $cg -lt 0 ] && cg=0
  budget=$((a - FLOOR - CKPT - rext - cg)); echo $budget > $G/LAUNCH_BUDGET_MB
  st=OK
  brate=$((a - FLOOR - CKPT - worst * T_REACT - cg)); nrun=$(pgrep -c -f "^[^ ]*bin/prims_f")
  if [ $brate -lt 0 ]; then touch $G/PAUSE; st=PAUSE; mx=0; mh=0
  elif [ $budget -lt 0 ]; then rm -f $G/PAUSE; st=REDUCED; mx=${MAXRUN_RISK:-2}; mh=${MAXHEAVY_OK:-1}
  else rm -f $G/PAUSE; mx=4; mh=${MAXHEAVY_OK:-1}; fi
  # light fixtures (seconds to minutes, < 50 MB, written into the VHDX slack): up to 2 while C: stays above
  # FLOOR + CKPT + 2048 MB, even when heavy campaigns are paused by the worst-rate criterion
  ml=0; [ $a -gt $((FLOOR + CKPT + 2048)) ] && ml=2; [ $mx -gt $ml ] && ml=$mx
  echo $mx > $G/MAXRUN; echo $mh > $G/MAXHEAVY; echo $ml > $G/MAXLIGHT
  pred=$((a - rate * T_REACT))
  if [ $a -lt $FLOOR ]; then st=EMERGENCY; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB killed: $ks" > $G/STOP_EMERGENCY
  elif [ $pred -lt $((FLOOR + CKPT)) ]; then st=PREVENTIVE; ks=$(killsolvers); echo "$(date -Is) C_avail ${a} MB rate ${rate} MB/s predicted ${pred} MB killed: $ks" > $G/STOP_PREVENTIVE
  fi
  echo -e "$(date +%H:%M:%S)\t$a\t$e4\t$vh\t$cm\t$cl\t$pf\t$ma\t$rate\t$rext\t$cg\t$budget\t$st\t$mx\t$mh" >> $G/samples.tsv
  [ "$st" = EMERGENCY ] || [ "$st" = PREVENTIVE ] && exit 1
  [ -f $G/GUARD_EXIT ] && exit 0
  k=$((k+1)); sleep ${GUARD_PERIOD:-30}
done
