#!/bin/bash
# R24 P2.6/P2.7: 2^2 design of the lumped equipment (separator x gas feed), N51, Burr isothermal EOS, backward Euler,
# Roe, dt_max 0.0625 s (configuration of the R23 boundary DOE), all from the same state of the established cycle of
# BCREF_E_N51 at 414.01 s, 1000 s each (no experimental series imposed). Parameters: SYNTHETIC (BBN/Wordsworth do not
# give them): separator 0.4 m3 with 0.2 m3 of liquid at the set-point, level control tau 30 s, choked gas valve to
# 1 atm; feed: needle valve from a reservoir at 4.0 bar. Valve coefficients from the equilibrium of the deck.
# Then the one-factor sensitivity of the synthetic parameters. Runs go through slot.sh (<= 2 R24 runs, <= 4 total).
exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r24
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r24; R3=$RES/r23/runs
export BIN24=$RES/bin/prims_f_r24${1:-b}
SEP="\"separator_model='DYNAMIC'\" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=30.0"
FEED="\"gas_feed_model='VALVE'\" feed_pressure_Pa=4.0e5"
C="time_dim=1414.0 checkpoint_interval_s=20.0"
go() { eval bash $Q/jobs/slot.sh bash $Q/rerun.sh $R3/DOE_C1_CONST "$@" & sleep 40; }
go D1_CONST $C
go D2_SEP $C $SEP
go D3_FEED $C $FEED
go D4_BOTH $C $SEP $FEED
if [ "${2:-}" = sens ]; then
  go S_SEP_V0.1 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.1 separator_liquid_m3=0.05 separator_level_tau_s=30.0
  go S_SEP_V2 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=2.0 separator_liquid_m3=1.0 separator_level_tau_s=30.0
  go S_SEP_TAU0 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=0.0
  go S_SEP_TAU120 $C "\"separator_model='DYNAMIC'\"" separator_volume_m3=0.4 separator_liquid_m3=0.2 separator_level_tau_s=120.0
  go S_FEED_PR3.5 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=3.5e5
  go S_FEED_PR8 $C "\"gas_feed_model='VALVE'\"" feed_pressure_Pa=8.0e5
  go S_FEED_VOL $C "\"gas_feed_model='VOLUME_VALVE'\"" feed_pressure_Pa=4.0e5 feed_volume_m3=0.05
fi
wait
date > $Q/jobs/doe24.DONE
