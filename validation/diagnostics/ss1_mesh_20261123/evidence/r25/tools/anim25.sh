#!/bin/bash
# R25: PyVista GIF of one SS1 cycle of E6 (S104 + S101, level and pressure control) on the physical 1D geometry
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; D=~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123
mk(){ src=$1; dst=$Q/anim/$2; t0=$3; t1=$4; mkdir -p $dst
 for f in monitor.csv junction_transmission.csv run_metadata.txt run_status.txt front.csv riser_front.csv boundary_conditions.csv; do [ -f $src/$f ] && cp $src/$f $dst/; done
 awk -F, -v a=$t0 -v b=$t1 'NR==1||($1+0>=a&&$1+0<=b)' $src/fields.csv > $dst/fields.csv; wc -l < $dst/fields.csv; }
mk $Q/runs/E6_LCPC E6_cycle 935 1014
mkdir -p $Q/analysis/fig25
cd $Q/anim && MPLBACKEND=Agg nice -n 15 timeout 3000 python3 $D/plot_temporal_pyvista.py $Q/analysis/fig25 --series E1=$RES/r24/runs/D1_CONST E6=$Q/runs/E6_LCPC --anim E6cycle=$Q/anim/E6_cycle --title "SS1 Burr EOS, Euler N51: E1 constant boundaries vs E6 S104+S101 with level/pressure control (synthetic control parameters)" > $Q/logs/anim25.log 2>&1; echo rc=$?
tail -3 $Q/logs/anim25.log; ls $Q/analysis/fig25
