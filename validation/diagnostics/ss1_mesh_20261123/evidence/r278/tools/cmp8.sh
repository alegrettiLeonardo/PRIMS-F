#!/bin/bash
# R27.8 q23 gate re-evaluation: compare the 8 existing QR_r278l_* runs with the round's LEGACY baseline (R27.7 QR_c_*,
# the reference set of the r278e/g/k gates) and with QR_r278k_*, using the qreg276.sh file list and NEWDIAG filter.
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r278
NEWDIAG='seconds|cpu|wall|junction_h7r|junction_h4|reverse_face_jacobian_onesided|junction_g0_decisions|junction_face_solves|junction_face_cpu|acoustic_integral'
FILES="monitor.csv fields.csv conservation.csv junction_transmission.csv boundary_conditions.csv momentum_ledger.csv checkpoint.dat rejected_proposals.csv domain_events.csv front.csv riser_front.csv global_balance.csv restart.dat"
n=0; m=0
for p in STEP60 R27 C110SL LQ GFR_T4C06 GFR_T4C01 GFH_T3C05 T3C02_H; do
  l=$Q/runs/QR_r278l_$p
  for ref in $RES/r277/runs/QR_c_$p $Q/runs/QR_r278k_$p $Q/runs/QR_r278k2_$p; do
    [ -d $ref ] || continue
    bad=""; for f in $FILES; do [ -f $ref/$f ] || continue; cmp -s $ref/$f $l/$f || bad="$bad $f"; done
    a=$(grep -vE "$NEWDIAG" $ref/run_status.txt | sha256sum); b=$(grep -vE "$NEWDIAG" $l/run_status.txt | sha256sum); [ "$a" = "$b" ] || bad="$bad run_status"
    echo "QR_r278l_$p vs ${ref#$RES/}: ${bad:-IDENTICAL}"
  done
done
