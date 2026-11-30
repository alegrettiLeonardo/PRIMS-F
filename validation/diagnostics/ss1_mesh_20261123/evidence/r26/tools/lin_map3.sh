#!/bin/bash
# R26 linear map N101 (mesh sensitivity of the boundary points, P5.4), from lin_map2: holds the launch lock for the whole map (queued jobs wait) and runs the short points in parallel
# in every free slot, never above the cap (solvers < MAXLIGHT <= 4). Same steps as lin_map.sh; done points skipped.
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; L=$Q/linmap; G=$Q/guard
D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
SRC=$RES/r23/runs/BCREF_E_N51; export BIN26=${BIN26:-$RES/bin/prims_f_r26a}
point() {   # id Ps T jg jl
  local id=$1 Ps=$2 T=$3 jg=$4 jl=$5
  local ov=(Ps=$(python3 -c "print($Ps*1e5)") Tgas=$(python3 -c "print($T+273.15)") jl=$jl jg=$jg mul=$(python3 -c "print(997.05*$jl)") mug=$(python3 -c "print(0.08428216637615807/0.07*$jg)") time_dim=1.0 nodes=101 n_riser=101)
  [ -s $L/$id.ss.u ] || { rm -rf $Q/runs/${id}_S $Q/decks/${id}_S.*; PRIMS_STEADY_NEWTON_OUT=$L/$id.ss.u bash $Q/rerun26.sh $SRC ${id}_S "${ov[@]}" "initial_u_file=''"; }
  if [ -s $L/$id.ss.u ]; then
    rm -rf $Q/runs/${id}_L $Q/decks/${id}_L.*
    PRIMS_LINEARIZATION_OUT=$L/$id.lin.bin bash $Q/rerun26.sh $SRC ${id}_L "${ov[@]}" "initial_u_file='$L/$id.ss.u'"
    [ -s $L/$id.lin.bin ] && python3 $D/linear_spectrum.py $L/$id.spec.json $L/$id.lin.bin > $L/$id.spec.txt 2>&1
    rm -f $L/$id.lin.bin
  fi
  echo "$id $Ps $T $jg $jl ss=$( [ -s $L/$id.ss.u ] && echo ok || echo FAIL ) $(grep -m1 'JFULL' $L/$id.spec.txt 2>/dev/null)" >> $L/progress.txt
  rm -f $Q/runs/${id}_S/fields.csv $Q/runs/${id}_L/fields.csv
}
exec 9> $G/launch.lock; flock 9
echo "lin_map3 (N101) holds the launch lock from $(date -Is)" >> $L/progress.txt
while read -r id Ps T jg jl; do
  [ -f $L/$id.spec.json ] && continue
  grep -q "^$id .*ss=FAIL" $L/progress.txt && continue
  while true; do
    # count running solvers AND this script's own points still in their preflight (not yet visible to pgrep): the
    # 2026-11-28 13:04 release from PAUSE launched 6 points at once because only solvers were counted
    n=$(( $(pgrep -c -f "^[^ ]*bin/prims_f") + $(jobs -rp | wc -l) )); mx=$(cat $G/MAXLIGHT 2>/dev/null || echo 0); [ "$mx" -gt 4 ] && mx=4
    { [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ]; } && { sleep 30; continue; }
    [ "$n" -lt "$mx" ] && break; sleep 5
  done
  ( point $id $Ps $T $jg $jl ) 9>&- &
  sleep 4
done < $L/points_n101.txt
wait
echo "LINMAP N101 DONE $(date -Is)" >> $L/progress.txt
flock -u 9
