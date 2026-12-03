# R27.7 environment: the R27.6 tools with results under r277/ and the r277 supervisor state directory.
RES=${RES:-$HOME/Documentos/PRIMS-F-ss1-mesh-results-20261123}
export Q=${Q:-$RES/r277} G=${G:-$RES/r277/guard}
. $HOME/Documentos/PRIMS-F-ss1-mesh-20261123/validation/diagnostics/ss1_mesh_20261123/evidence/r276/tools/env276.sh
T7=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools
# R27.7 option sets: dynamic Burr closure (TAITEL_DUKLER criterion, rho_g S_i) with the drift closure given as $1
dyn() { echo "closure_selection='DYNAMIC_BURR'" "burr_criterion='${2:-TAITEL_DUKLER}'" "closure_pipe_drift=$1"; }
