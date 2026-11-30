#!/bin/bash
# R27 P0.2 step 2: diagnostic build that logs the stream position of every restart variable; map differing bytes
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r27
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r27
B=$Q/build_rstdiag; rm -rf $B; mkdir -p $B; cp -r $W/scr $W/Makefile $B/
python3 $S/rst_diag_patch.py $W/scr/module_simulate_pipe_riser.f90 $B/scr/module_simulate_pipe_riser.f90
(cd $B && make -s > build.log 2>&1); echo "build rc=$?"; tail -3 $B/build.log
cp $B/bin/prims_f $RES/bin/prims_f_r27_rstdiag
src=$RES/runs/R0_N51_dt0.125_T20
for id in RSTD_A RSTD_B; do
  rm -rf $Q/runs/$id $Q/decks/$id.*
  BIN27=$RES/bin/prims_f_r27_rstdiag WALL=600 bash $Q/rerun27.sh $src $id "time_dim=0.2" "restart_write='ALL'" "checkpoint_interval_s=0.5"; echo "$id rc=$?"
done
# same layout as the release file?
cmp $Q/runs/RSTD_A/restart_step0.dat $Q/runs/RST0_A/restart_step0.dat | head -2; echo "size diag $(stat -c %s $Q/runs/RSTD_A/restart_step0.dat) release $(stat -c %s $Q/runs/RST0_A/restart_step0.dat)"
cmp -l $Q/runs/RSTD_A/restart_step0.dat $Q/runs/RSTD_B/restart_step0.dat | awk '{print $1}' > $Q/runs/RSTD_A/diffpos.txt
cmp -l $Q/runs/RST0_A/restart_step0.dat $Q/runs/RST0_B/restart_step0.dat | awk '{print $1}' > $Q/runs/RST0_A/diffpos.txt
python3 - $Q <<'EOF'
import sys
Q=sys.argv[1]
lay=[l.split() for l in open(f'{Q}/runs/RSTD_A/restart_layout.txt') if l.strip()]
# restart_layout.txt is rewritten on every restart write: we need the step-0 one -> it is overwritten; use positions only (same layout for all writes of the real/int records)
pos=[(n,int(p)) for n,p in lay]
def owner(b):
    best=None
    for i,(n,p) in enumerate(pos):
        if p<=b: best=(n,p,pos[i+1][1] if i+1<len(pos) else None)
    return best
for tag in ('RST0_A','RSTD_A'):
    d=[int(x) for x in open(f'{Q}/runs/{tag}/diffpos.txt')]
    print(tag,'differing bytes',len(d))
    seen={}
    for b in d:
        o=owner(b); key=o[0] if o else 'header'
        seen.setdefault(key,[]).append(b)
    for k,v in seen.items():
        o=[x for x in pos if x[0]==k]
        print(f'  {k:28s} start {o[0][1] if o else "-"}  bytes {v}')
EOF
