# R27.6 common environment (source it). Persistent replacement of the R27.5 scratchpad scripts.
W=${W:-$HOME/Documentos/PRIMS-F-ss1-mesh-20261123}
D=$W/validation/diagnostics/ss1_mesh_20261123
T=$D/evidence/r276/tools
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
Q=${Q:-$RES/r276}
G=${G:-$Q/guard}                      # supervisor state directory (guard276.sh)
mkdir -p $Q/runs $Q/decks $Q/logs $G
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
# operational thresholds (MiB): emergency floor, preventive alert used as the launch threshold
FLOOR_MB=${FLOOR_MB:-5120}; ALERT_MB=${ALERT_MB:-10240}
# option sets used since R27.3 (same strings as r275/tools/win.sh)
CT="recovery_root_test='BRACKET' junction_seal_flux_scale='ACOUSTIC'"
V="bendiksen_transition='STEP' bendiksen_form='B1984' bendiksen_blend='VBHERM' bendiksen_downflow='B1984' drift_gas_limit='SHI_PROFILE'"
GS="$V outlet_backflow='GAS_RESERVOIR' $CT restart_closure_change='REPLAY'"
P1="gas_limit_recovery='FACTORED' newton_liquid_update='ACTIVE_SET' liquid_flux_positivity='BOUND' junction_gas_reversal='MIRROR_H7R'"
B2="time_scheme='BDF2' bdf2_remap_history='RESTART' bdf2_admissibility='HISTORY'"
MU="spatial_reconstruction='MUSCL'"
IN="junction_t1_acoustic_curve='INTEGRAL'"; MX="junction_h7r_scale='MIXTURE'"

c_avail_mb() { df -BM /mnt/c | tail -1 | awk '{print $4}' | tr -dc 0-9; }
# may_launch: refuse while the supervisor is not running, has stopped, or C: is below the alert threshold
may_launch() {
  [ -f $G/STOP_EMERGENCY ] || [ -f $G/STOP_PREVENTIVE ] && { echo "supervisor stop file present"; return 1; }
  [ -n "$(pgrep -f "guard276.sh $G")" ] || { echo "supervisor not running"; return 1; }
  local a; a=$(c_avail_mb); [ "$a" -ge "$ALERT_MB" ] || { echo "C: ${a} MB < alert ${ALERT_MB} MB"; return 1; }
  local mh; mh=$(cat $G/MAXHEAVY 2>/dev/null || echo 0); [ "$mh" -ge 1 ] || { echo "MAXHEAVY=$mh"; return 1; }
  [ "$(pgrep -c -f '^[^ ]*bin/prims_f')" -lt 1 ] || { echo "another solver is running (one heavy run at a time)"; return 1; }
  return 0
}
wait_launch() { local n=0; until may_launch > /dev/null; do n=$((n+1)); [ $n -gt ${WAIT_MAX:-720} ] && return 1; sleep 30; done; }
