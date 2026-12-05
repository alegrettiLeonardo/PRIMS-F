TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
S=KR_T4C07_N51_DT4; N=${S}_noNAT
cp $Q/decks/$S.nml $Q/decks/$N.nml
sed -i "/junction_t1_frozen_recovery/d" $Q/decks/$N.nml
sed -i "s#/runs/$S'#/runs/$N'#; s#regime='$S'#regime='$N'#" $Q/decks/$N.nml
mkdir -p $Q/runs/$N; ln -sf $Q/runs/$S/restart.dat $Q/runs/$N/restart.dat
O=$Q/fdiag_kr07dt4; mkdir -p $O
PRIMS_PD_FAIL_OUT=$O/pdfail.csv PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=2400 bash $TT/rep8r.sh $N restart.dat R07DT4_FD2 prims_f_r278_fdiag 674.2 ""
tail -1 $Q/runs/R07DT4_FD2/steps.csv | cut -d, -f1-3
grep -E 'status=|reached|termination' $Q/runs/R07DT4_FD2/run_status.txt
head -1 $O/h4scan.csv
head -4 $O/pdfail.csv | cut -c1-400; grep -c . $O/pdfail.csv; ls -la $O
python3 $TT/r278_h4_root_extrapolate.py $O
echo T07DT4FD DONE
