#!/bin/bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; cd $W
git show --stat 9046dd2 | tail -12
F=scr/module_simulate_pipe_riser.f90; wc -l $F scr/module_config.f90 scr/main.f90 scr/module_feed_contracts.f90
echo "== equipment symbols in simulate"
grep -n -i -E 'subroutine (eq_|equip|sep_|feed_)|function (eq_|equip|sep_|feed_|valve)|separator_model|gas_feed_model|EQUIPv01|eq_active|sep_active' $F | head -60
echo "== config"
grep -n -i -E 'separator_|gas_feed_|feed_|valve_gamma' scr/module_config.f90 | head -40
