#!/bin/bash
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
O=$Q/fdiag_t18b; mkdir -p $O
PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=1500 bash $TT/rep8r.sh T18_P_0724 restart.dat T18_FD2 prims_f_r278_fdiag 0.08 ""
ls -la $O
cat $O/h4scan.csv.frzscan
