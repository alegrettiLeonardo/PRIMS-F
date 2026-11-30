#!/bin/bash
# G26X vs related runs: job definitions, step statistics (accepted steps, rejections, newton, cpu), period metrics
exec < /dev/null
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26; RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
for j in G26X_E_N51 G26_E_N51 P3T_E51_dt0625; do echo "== $j"; grep -o 'rerun26.sh.*\|resume26.sh.*' $Q/jobs/$j.sh | cut -c1-400; done
for d in $Q/runs/G26X_E_N51 $Q/runs/P3T_E51_dt0625 $Q/runs/P3T_E51_dt03; do
  f=$d/steps.csv; [ -f $f ] && c="cat $f" || c="zcat $f.gz"
  echo "$(basename $d) $($c | tail -1 | awk -F, '{printf "steps=%d rej=%d newton=%d jac=%d cpu=%.0f wall=%.0f", $1, $5, $7, $8, $13, $NF}')"
  grep -a -E 'gas_flux_(limit|jacobian)|time_scheme|spatial|reconstruction|dt_max_s|nodes|n_riser' $d/*.nml 2>/dev/null | head -12
done
ls $Q/runs/G26X_E_N51/
