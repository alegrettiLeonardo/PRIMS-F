#!/usr/bin/env python3
"""Intermediate versions for commit 2 (P1/P2 numerics): the working-tree files WITHOUT the domain_monitor edits (P4.5).
Every removed block must be found exactly once. usage: strip_dommon.py WORKTREE OUTDIR"""
import sys, os, re
W, O = sys.argv[1], sys.argv[2]
os.makedirs(O, exist_ok=True)

def strip(rel, cuts):
    s = open(os.path.join(W, rel)).read()
    for a in cuts:
        n = s.count(a)
        assert n == 1, (rel, n, a[:100])
        s = s.replace(a, '', 1)
    assert 'domain_monitor' not in s and 'dommon' not in s and 'dom_active' not in s, rel
    open(os.path.join(O, os.path.basename(rel)), 'w').write(s)
    print('stripped', rel)

cfg = open(os.path.join(W, 'scr/module_config.f90')).read()
i = cfg.index("    ! Round 27 (opt-in, P4.5): run-time domain monitor")
j = cfg.index("    character(len=8) :: domain_monitor = 'OFF'\n") + len("    character(len=8) :: domain_monitor = 'OFF'\n")
strip('scr/module_config.f90', [cfg[i:j]])

strip('scr/main.f90', [
    "  character(len=8) :: domain_monitor              ! round 27: 'OFF' (default) | 'WARN' | 'STOP' (run-time domain monitor)\n",
    ", &\n                    domain_monitor, recovery_root_test",
    "  domain_monitor = 'OFF'\n",
    "  if(trim(domain_monitor)/='OFF'.and.trim(domain_monitor)/='WARN'.and.trim(domain_monitor)/='STOP') &\n    error stop 'Unknown domain_monitor: use OFF (default), WARN or STOP (round 27)'\n",
    "  cfg%domain_monitor = domain_monitor\n",
    "  if(trim(domain_monitor)/='OFF')write(contract_unit,'(2a)')'domain_monitor=',trim(domain_monitor)\n",
])
# the namelist line must keep recovery_root_test: re-insert it after the removal of the domain_monitor continuation
p = os.path.join(O, 'main.f90'); s = open(p).read()
a = "cran_pc_open_eq, bendiksen_transition, junction_seal_flux_scale\n"
assert s.count(a) == 1
s = s.replace(a, "cran_pc_open_eq, bendiksen_transition, junction_seal_flux_scale, &\n                    recovery_root_test\n", 1)
open(p, 'w').write(s)

ms = open(os.path.join(W, 'scr/module_simulate_pipe_riser.f90')).read()
i = ms.index("    subroutine domain_monitor_step()"); j = ms.index("    end subroutine domain_monitor_step\n") + len("    end subroutine domain_monitor_step\n")
strip('scr/module_simulate_pipe_riser.f90', [
    "    ! round 27 (domain_monitor, opt-in): run-time domain events of accepted states\n    logical::dommon_on,dommon_stop,dom_active(5)\n    integer::unitdom,dom_steps(5),dom_starts(5),dommon_stop_code\n",
    "    dommon_on=trim(this%cfg%domain_monitor)/='OFF';dommon_stop=trim(this%cfg%domain_monitor)=='STOP'\n    dom_active=.false.;dom_steps=0;dom_starts=0;dommon_stop_code=0\n    if(dommon_on)then\n      open(newunit=unitdom,file=trim(this%cfg%out_dir)//'/domain_events.csv',status='replace')\n      write(unitdom,'(a)')'step,time_s,code,event,transition,cell,variable,value,limit,category,stop_eligible'\n    endif\n",
    "      if(dommon_on.and.finstatus==0)then\n        call domain_monitor_step()\n        if(dommon_stop_code>0)then\n          finstatus=9950+dommon_stop_code;termination_reason='OUTSIDE_QUALIFIED_DOMAIN'\n        endif\n      endif\n",
    "    if(dommon_on)close(unitdom)\n",
    "    if(dommon_on)then\n      write(unitstat,'(a,a)') 'domain_monitor=',trim(this%cfg%domain_monitor)\n      write(unitstat,'(a,5(1x,i0))') 'domain_event_active_steps=',dom_steps\n      write(unitstat,'(a,5(1x,i0))') 'domain_event_starts=',dom_starts\n    endif\n",
    ms[i:j],
])
