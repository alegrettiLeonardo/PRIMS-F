#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; cd $W
F=scr/module_simulate_pipe_riser.f90
grep -n -E 'separator_residual|equipment_(init|begin_step|set_attempt|snapshot|commit)|sol_sep|acc_sep|sep_dyn_on|equipment\.csv|eqb_|EQUIPv01|sep_Mg|unit_eq' $F | head -60
echo "== main"
grep -n -i -E 'separator_model|gas_feed_model|separator_(volume|liquid|level|downstream|temperature)|feed_(pressure|volume|temperature|ref)|valve_gamma|gas_flux_bound_speed' scr/main.f90 | head -40
echo "== tests"; sed -n '1,40p' tests/test_equipment_lumped.f90
grep -n 'equipment' scripts/run_unit_tests.py
