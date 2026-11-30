#!/bin/bash
# R25 P2.5 sensitivity figures (cycle aligned on a P_b minimum) + a closer look at S6_LCKP8 (riser liquid lost 0.52)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r25; R=$Q/runs; F=$RES/r23/analysis/fig10
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
cd $S
nice python3 -I $S/r25_fig.py $Q/analysis/fig25/cycle_S6_V1_vs_exp.png $F 600 1014 E6_V1=2m3=$R/E6_LCPC S6_V05=$R/S6_V05 S6_V8=$R/S6_V8
nice python3 -I $S/r25_fig.py $Q/analysis/fig25/cycle_S6_LC_vs_exp.png $F 600 1014 E6_Kp2=$R/E6_LCPC S6_LCKP05=$R/S6_LCKP05 S6_LCKP8=$R/S6_LCKP8
nice python3 -I $S/r25_fig.py $Q/analysis/fig25/cycle_S6_PC_vs_exp.png $F 600 1014 E6_PI300=$R/E6_LCPC S6_PONLY=$R/S6_PONLY S6_PCFAST=$R/S6_PCFAST
echo "== S6_LCKP8 Ml_riser and level, minima of P_b"
awk -F, 'NR==1{for(i=1;i<=NF;i++)h[$i]=i; next} $1+0>=860 && $1+0<=1014 && NR%40==0 {printf "%8.2f Pb=%.4f Ml_riser=%.3f mdot_l_out=%.4f\n",$1,$(h["p_riser_base_Pa"])/1e5,$(h["Ml_riser_kg"]),$(h["mdot_l_out_kg_s"])}' $R/S6_LCKP8/monitor.csv | head -80
