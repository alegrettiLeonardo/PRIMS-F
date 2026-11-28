#!/bin/bash
# R26 P5.1-P5.3 LINEAR stability map: for each point, (1) discrete steady state by Newton with dt = infinity
# (PRIMS_STEADY_NEWTON_OUT) from the solver's internal equilibrium, (2) semi-discrete linearization at that exact state
# (PRIMS_LINEARIZATION_OUT, initial_u_file), (3) spectrum (linear_spectrum.py). Base = the map deck (BCREF_E_N51 recipe).
# Points: BBN 2010 Table 3/4 cases (case_matrix.json) + 8x8 grid at Ps = 2.013 bar a, T = 20 C (BBN Fig. 22 conditions).
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; A=$Q/analysis; L=$Q/linmap; mkdir -p $L
D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
SRC=$RES/r23/runs/BCREF_E_N51; export BIN26=${BIN26:-$RES/bin/prims_f_r26a}
python3 - $A/case_matrix.json > $L/points.txt <<'EOF'
import json, sys
RHO_L0, RHO_G = 997.05, 0.08428216637615807 / 0.07
for r in json.load(open(sys.argv[1])):
    print(r['id'].replace('M26_', 'L_'), r['Ps_bar_a'], r['T_C'], r['jg0'], r['jl0'])
for jg in (0.02, 0.05, 0.1, 0.2, 0.5, 1.0, 2.0, 3.0):
    for jl in (0.05, 0.1, 0.2, 0.4, 0.7, 1.0, 1.4, 2.0):
        print(f"L_G_jg{jg}_jl{jl}", 2.013, 20.0, jg, jl)
EOF
while read -r id Ps T jg jl; do
  [ -f $L/$id.spec.json ] && continue
  ov=(Ps=$(python3 -c "print($Ps*1e5)") Tgas=$(python3 -c "print($T+273.15)") jl=$jl jg=$jg mul=$(python3 -c "print(997.05*$jl)") mug=$(python3 -c "print(0.08428216637615807/0.07*$jg)") time_dim=1.0)
  PRIMS_STEADY_NEWTON_OUT=$L/$id.ss.u bash $Q/priority26.sh 2 bash $Q/rerun26.sh $SRC ${id}_S "${ov[@]}" "initial_u_file=''"
  if [ -s $L/$id.ss.u ]; then
    PRIMS_LINEARIZATION_OUT=$L/$id.lin.bin bash $Q/priority26.sh 2 bash $Q/rerun26.sh $SRC ${id}_L "${ov[@]}" "initial_u_file='$L/$id.ss.u'"
    [ -s $L/$id.lin.bin ] && python3 $D/linear_spectrum.py $L/$id.spec.json $L/$id.lin.bin > $L/$id.spec.txt 2>&1
    rm -f $L/$id.lin.bin
  fi
  echo "$id $Ps $T $jg $jl ss=$( [ -s $L/$id.ss.u ] && echo ok || echo FAIL ) $(grep -m2 -E 'JFULL|JLAG' $L/$id.spec.txt 2>/dev/null | tr '\n' ' ')" >> $L/progress.txt
  rm -rf $Q/runs/${id}_S/fields.csv $Q/runs/${id}_L/fields.csv
done < $L/points.txt
echo "LINMAP DONE $(date -Is)" >> $L/progress.txt
