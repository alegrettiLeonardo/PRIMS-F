#!/bin/bash
F=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/final_r27/summary.txt
sed -i '/^LIMITED r18 (t <= 121.914 s, run stopped by the guard/d' $F
sed -i 's/^LIMITED r18: DIFFERS$/LIMITED r18: run stopped by the guard at 122.1 s of 500 (incomplete; see the windowed comparison below)/' $F
echo 'LIMITED r18 (window t <= 121.9 s): final == P18D_LIM (monitor, front, gas_flux_limiter rows and the first 978 junction rows bitwise; 2 buffered rows lost at the kill)' >> $F
echo 'R27 D6 BDF2 (BEN_N51 dt 0.125): release and debug stop at 28.40 / 28.27 s with 9623 in configuration H7 (liquid bridge), with FLUX and ACOUSTIC alike = pre-existing R21 limitation of BDF2 at dt 0.125; no runtime check or FPE trap in the debug build' >> $F
echo 'NOT RUN (stopped by the 11:31 preventive stop and the finalisation): pytest suite of final27 (run separately below)' >> $F
head -6 $F; grep -c . $F
