#!/bin/bash
# R27.8: H4 residual map at the KR_T3C17_N101 stagnation (face 103), fdiag binary without the NATURAL key (K_E + REFINE)
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
S=KR_T3C17_N101; N=${S}_noNAT
cp $Q/decks/$S.nml $Q/decks/$N.nml
sed -i "/junction_t1_frozen_recovery/d" $Q/decks/$N.nml
sed -i "s#/runs/$S'#/runs/$N'#; s#regime='$S'#regime='$N'#" $Q/decks/$N.nml
mkdir -p $Q/runs/$N; ln -sf $Q/runs/$S/restart.dat $Q/runs/$N/restart.dat
O=$Q/fdiag_kr17n101; mkdir -p $O
PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=2400 bash $TT/rep8r.sh $N restart.dat R17N101_FD prims_f_r278_fdiag 262.0 ""
tail -1 $Q/runs/R17N101_FD/steps.csv | cut -d, -f1-3
head -1 $O/h4scan.csv
python3 $TT/r278_h4_root_extrapolate.py $O
echo T17N101FD DONE
