#!/usr/bin/env python3
"""P0-only version of module_simulate_pipe_riser.f90: HEAD text + the three R27 P0.2 edits, copied verbatim from the
working tree (each edit must be found exactly once in both texts)."""
import sys
head = open(sys.argv[1]).read(); work = open(sys.argv[2]).read(); out = sys.argv[3]
edits = []
# E1 initialisation before the step-0 checkpoint
a = "    ! Initial fluxes are diagnostic only and do not contribute to an integral.\n"
i = work.index("    ! Round 27 (P0.2): the step-0 checkpoint below writes the restart file BEFORE")
e1 = work[i:work.index(a, i)]
assert head.count(a) == 1
head = head.replace(a, e1 + a)
# E2 NaN record of a failed diagnostic junction evaluation
a = "      t1status=cc\n"
i = work.index(a) + len(a); j = work.index("      if(step==0)then\n", i)
e2 = work[i:j]; assert 'Round 27 (P0.2)' in e2 and head.count(a) == 1
head = head.replace(a, a + e2)
# E3 step-0 checkpoint after the time-scheme state
old = "    call write_boundary_record(0._wp)\n    call write_checkpoint()\n    endif\n"
new = "    call write_boundary_record(0._wp)\n    ! round 27 (P0.2): the step-0 checkpoint is written below, once the whole time-scheme state exists\n    endif\n"
assert head.count(old) == 1 and work.count(new) == 1
head = head.replace(old, new)
a = "    if(muscl_on)call initial_residual_report()\n"
i = work.index("    ! Round 27 (P0.2): step-0 checkpoint/restart after the DELTA words")
e3 = work[i:work.index(a, i)]
assert head.count(a) == 1
head = head.replace(a, e3 + a)
open(out, 'w').write(head)
print('P0 source written', len(head))
