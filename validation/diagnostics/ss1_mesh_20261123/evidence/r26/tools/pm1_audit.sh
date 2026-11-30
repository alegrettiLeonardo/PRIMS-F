#!/bin/bash
# R26 P-1 audit: git state, storage, memory, per-run output cost, output/restart options in the solver source
exec < /dev/null
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; R=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
cd $W || exit 1
echo "== git"; git rev-parse --abbrev-ref HEAD; git log --oneline -4; echo "status lines: $(git status --short | wc -l)"; git status --short | head -5
git stash list | head -3; git worktree list | head -20
echo "== storage"; df -BM / /mnt/c | cat; free -m | cat; nproc
cat /proc/meminfo | grep -E 'MemTotal|MemAvailable|Cached|Dirty' | cat
[ -f /mnt/c/Users/leonardoab/.wslconfig ] && { echo "-- .wslconfig"; cat /mnt/c/Users/leonardoab/.wslconfig; }
echo "== results dirs"; du -sh $R/r2[0-5] 2>/dev/null; du -sh $R 2>/dev/null
echo "== largest files per run type (r24/r25)"
for d in $R/r25/runs/E6 $R/r25/runs/RSC1 $R/r24/runs/* ; do [ -d $d ] || continue; echo "$(du -sm $d | cut -f1) MB $d"; done 2>/dev/null | sort -rn | head -8
d=$(ls -d $R/r24/runs/* | head -1); for d in $R/r25/runs/E6 $(ls -d $R/r24/runs/*N101* 2>/dev/null | head -2); do echo "-- $d"; ls -la $d | sort -k5 -rn | head -8; grep -E 'wall|cpu|t_end|status' $d/run_status.txt 2>/dev/null | head -6; done
echo "== source layout"; ls src | head -60; wc -l src/*.f90 | tail -1
echo "== output/restart options"; grep -n -i -E "restart_write|output_interval|fields_interval|field_output|monitor_interval|write_fields|checkpoint_interval|output_every|restart_interval" src/*.f90 | grep -v '^\s*!' | head -40
ls baselines validation/reference 2>/dev/null | head -40
ls bin | head -40
