# R27.8 environment: the R27.6/R27.7 tools with results under r278/ and the r278 supervisor state directory.
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
export Q=${Q:-$RES/r278} G=${G:-$RES/r278/guard}
. $HOME/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/env277.sh
T8=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r278/tools
# R27.4-qualified option set Z (identical string to r277/tools/q7.sh) and the R27.7 variant V
Z="initial_u_file='' domain_monitor='WARN' global_balance=.true. outlet_backflow='GAS_RESERVOIR' bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE' recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC' gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R'"
run8() { local O=$Q/logs/${QN:-q}.log; wait_launch || { echo "$(date +%T) $2 refused: $(may_launch)" >> $O; return; }
  WALL=${WALL:-60000} bash $T/rerun276.sh "$@"
  echo "$(date +%T) $2: $(grep -E '^status=|reached_time_s|wall_seconds|termination' $Q/runs/$2/run_status.txt | tr -s ' ' | tr '\n' ' ')" >> $O; }
