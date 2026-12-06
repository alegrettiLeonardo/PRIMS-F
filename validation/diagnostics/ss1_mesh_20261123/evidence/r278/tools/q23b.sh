#!/bin/bash
# R27.8 queue 23b (2026-12-06 ~05:30, after the q23 gate stopped and BEFORE any KS_ run):
# The q23 gate called qreg276.sh WITHOUT the explicit pair list, so it compared r278_l with the R27.4 originals
# (r27x/runs/*), not with the round's LEGACY baseline (R27.7 r277/runs/QR_c_*, the reference set of the r278e/g/k gates
# in q17/q19/q22). Result 7/8: QR_r278l_GFH_T3C05 differs from r274/runs/X_T3C05_GFH in one REJECTED proposal
# (rejected_proposals.csv row 2221, t = 41,454 s: NaN/3623 in the R27.4 file, 31,95/NONE in all R27.7/R27.8 binaries).
# The same 8 QR_r278l_* runs compared with QR_c_* and with QR_r278k_* (tools/cmp8.sh, logs/q23b_cmp8.log): 8/8 IDENTICAL.
# The difference against R27.4 predates R27.8 (r277_c QR_c_GFH_T3C05 already carries it) and is not caused by r278_l.
# Step 2 of q23 is run unchanged: same KS string, decks, horizons and prefix comparison. No gate run is repeated.
exec < /dev/null
. ~/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools/env278.sh
export QN=q23b
export BIN=$RES/bin/prims_f_r278_l
T8=/home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
bash $T8/cmp8.sh > $Q/logs/q23b_cmp8.log 2>&1
n=$(grep -cE "QR_r278l_[A-Z0-9_]+ vs r277/runs/QR_c_[A-Z0-9_]+: IDENTICAL" $Q/logs/q23b_cmp8.log)
echo "$(date -Is) q23b: BIN=$BIN sha256=$(sha256sum $BIN | cut -c1-16); r278l vs R27.7 QR_c baseline: $n/8 IDENTICAL" >> $Q/logs/q23.log
if [ "$n" != 8 ]; then echo "$(date -Is) q23b GATE FAIL -> stopped" >> $Q/logs/q23.log; exit 1; fi
echo "$(date -Is) GATE PASS (R27.7 baseline): qreg r278l IDENTICAL 8/8" >> $Q/logs/q23.log
KS="junction_trace_regime='ADJACENT_CELL' burr_probe_basis='FLOW_RATES' burr_probe_diagnostics=.true. junction_t1_acoustic_curve='INTEGRAL' junction_t1_curve_events='FROZEN' junction_t1_frozen_recovery='NATURAL' junction_t1_curve_step='REFINE' junction_t1_event_locate='CONTRACT'"
S07=$RES/r277/runs/V5_T4C07_SS2
run8 $S07 KS_T4C07_N51_DT4 $KS dt_max_s=0.015625
run8 $S07 KS_T4C07_N51 $KS
run8 $S07 KS_T4C07_N51_DT2 $KS dt_max_s=0.03125
for p in N51_DT4 N51 N51_DT2; do
  a=$Q/runs/KR_T4C07_$p; b=$Q/runs/KS_T4C07_$p; bad=""; longer=""
  for f in monitor.csv fields.csv conservation.csv junction_transmission.csv global_balance.csv; do
    sa=$(stat -c%s $a/$f); sb=$(stat -c%s $b/$f)
    cmp -s -n $sa $a/$f $b/$f || bad="$bad $f"; [ "$sa" = "$sb" ] || longer="$longer $f"; done
  cut -d, -f1-12 $a/steps.csv > /tmp/q23a.csv; cut -d, -f1-12 $b/steps.csv > /tmp/q23b.csv
  cmp -s -n $(stat -c%s /tmp/q23a.csv) /tmp/q23a.csv /tmp/q23b.csv || bad="$bad steps.csv(cols1-12)"
  echo "$(date +%T) KS_T4C07_$p vs KR_T4C07_$p: $([ -z "$bad" ] && echo "PREFIX_IDENTICAL (KS mais longo em:${longer:- nenhum})" || echo "DIFFERS:$bad")" >> $Q/logs/q23.log
done
date > $Q/logs/q23.DONE
