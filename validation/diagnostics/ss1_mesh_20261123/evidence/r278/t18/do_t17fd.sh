#!/bin/bash
exec < /dev/null
TT=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
. $TT/env278.sh
O=$Q/fdiag_t17n101; mkdir -p $O
PRIMS_AS_FAIL_OUT=$O/asfail.txt PRIMS_PD_H7SCAN_OUT=$O/h4scan.csv REPWALL=2400 bash $TT/rep8r.sh KG_T3C17_N101 restart.dat T17_FD prims_f_r278_fdiag 240.0 ""
ls -la $O
cat $O/h4scan.csv.trace 2>/dev/null | cut -c1-300
head -1 $O/h4scan.csv
cut -d, -f1 $O/h4scan.csv.curve 2>/dev/null | sort | uniq -c
awk -F, 'NR>1{print $1, $NF}' $O/h4scan.csv.curve 2>/dev/null | sort | uniq -c
python3 - $O/h4scan.csv <<'PY'
import sys,collections,math
rows=[l.split(',') for l in open(sys.argv[1]) if l[0].isdigit() or l[0]==' ']
c=collections.Counter(r[5].strip() for r in rows); print("codes",c.most_common(8))
ev=[(float(r[1]),float(r[2]),float(r[3]),float(r[4])) for r in rows if r[5].strip()=='0']
if ev:
  m=min(ev,key=lambda x:math.hypot(x[2],x[3])); print("n_eval",len(ev),"min|r|",math.hypot(m[2],m[3]),"at q",m[0],m[1])
PY
head -3 $O/h4scan.csv.frzfail 2>/dev/null | cut -c1-300
