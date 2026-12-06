#!/bin/bash
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
grep -E 'time_s|reached' $Q/runs/KR_T3C17_N51/checkpoint.dat 2>/dev/null | head -3
od -A d -t f8 -N 64 $Q/runs/KR_T3C17_N51/restart.dat | head -3
# (a) K_R r278_k reproduction from last restart
REPWALL=1500 bash $TT/rep8r.sh KR_T3C17_N51 restart.dat R17K_A prims_f_r278_k 285.0 ""
tail -2 $Q/runs/R17K_A/steps.csv | cut -d, -f1-5
grep -E 'frozen_recovery|refine' $Q/runs/R17K_A/run_status.txt
# (b) fdiag (r278_j sources, no NATURAL key) with h4 scan
cp $Q/decks/KR_T3C17_N51.nml $Q/decks/KR_T3C17_N51_noNAT.nml
sed -i "/junction_t1_frozen_recovery/d" $Q/decks/KR_T3C17_N51_noNAT.nml
sed -i "s#/runs/KR_T3C17_N51'#/runs/KR_T3C17_N51_noNAT'#; s#regime='KR_T3C17_N51'#regime='KR_T3C17_N51_noNAT'#" $Q/decks/KR_T3C17_N51_noNAT.nml
mkdir -p $Q/runs/KR_T3C17_N51_noNAT; ln -sf $Q/runs/KR_T3C17_N51/restart.dat $Q/runs/KR_T3C17_N51_noNAT/restart.dat
grep -c frozen_recovery $Q/decks/KR_T3C17_N51_noNAT.nml
O=$Q/fdiag_kr17n51; mkdir -p $O
PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=2400 bash $TT/rep8r.sh KR_T3C17_N51_noNAT restart.dat R17_FD prims_f_r278_fdiag 285.0 ""
tail -2 $Q/runs/R17_FD/steps.csv | cut -d, -f1-5
ls -la $O
head -3 $O/asfail.txt | cut -c1-400
python3 - $O/h4scan.csv <<'PY'
import sys,collections,math,os
if not os.path.exists(sys.argv[1]): print("no h4scan"); sys.exit()
rows=[l.split(',') for l in open(sys.argv[1]) if l[0].isdigit() or l[0]==' ']
c=collections.Counter(r[5].strip() for r in rows); print("codes",c.most_common(8))
ev=[(float(r[1]),float(r[2]),float(r[3]),float(r[4])) for r in rows if r[5].strip()=='0']
if ev:
  m=min(ev,key=lambda x:math.hypot(x[2],x[3])); print("n_eval",len(ev),"min|r|",math.hypot(m[2],m[3]),"at q",m[0],m[1])
PY
echo T17N51FD DONE
