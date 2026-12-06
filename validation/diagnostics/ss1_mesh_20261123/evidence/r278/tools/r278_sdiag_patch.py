#!/usr/bin/env python3
"""R27.8 §3.10: patch of a COPY of module_simulate_pipe_riser.f90 for the diagnostic build prims_f_r278_sdiag.

Never applied to the repository sources. Every failing return of t1s_curve_int_frozen writes one line to stderr:
  FRZSITE <source line of the return in the ORIGINAL file> code <code> m <sub-step> np <part> sfr <fraction>
          pz <strat_piece_freeze(1:3) at the return> slide <T/F>
so that the call site of a frozen-curve failure (code 13/14 of the primitive root search) is identified. No other
change: the returned codes and the control flow are those of the original routine.
usage: r278_sdiag_patch.py module_simulate_pipe_riser.f90   (in place)
"""
import re
import sys

p = sys.argv[1]
lines = open(p).read().split('\n')
i0 = next(i for i, s in enumerate(lines) if s.strip().startswith('subroutine t1s_curve_int_frozen('))
i1 = next(i for i in range(i0, len(lines)) if lines[i].strip() == 'end subroutine t1s_curve_int_frozen')


def wr(ind, site):
    return (f"{ind}write(0,'(a,i0,a,i0,a,i0,a,i0,a,es12.4,a,3(1x,i0),a,l1)')'FRZSITE ',{site},' code ',code,"
            f"' m ',m,' np ',npart,' sfr ',sfr,' pz',strat_piece_freeze,' slide ',slide")


out = lines[:i0 + 1]
n = 0
for k in range(i0 + 1, i1):
    s = lines[k]
    site = k + 1
    ind = re.match(r'\s*', s).group(0)
    st = s.strip()
    if st == 'u1=u0' and not any('sfr=1.0_wp;m=0' in x for x in out[i0:]):
        # the diagnostic needs sfr, m, npart and slide defined at the first returns (before the loop); no effect on
        # the result (all four are assigned before their first use in the original routine)
        out.append(ind + 'u1=u0;sfr=1.0_wp;m=0;npart=0;slide=.false.')
        continue
    # comment lines are skipped. The first build (f81ca6d3...) also instrumented the comment line 3295 ("returned (as
    # before)"): its FRZSITE 3295 lines mark ENTRIES of the step-contraction block (code /= 0 at the full step), not
    # returns. The site 3368 of KR_T4C07_N51_DT4 is a real return (Illinois location).
    if 'return' not in st or st.startswith('!'):
        out.append(s)
        continue
    if st.endswith('if(code/=0)return'):
        head = st[:-len('if(code/=0)return')].rstrip(';')
        if head:
            out.append(ind + head)
        out.append(ind + 'if(code/=0)then')
        out.append(wr(ind + '  ', site))
        out.append(ind + '  return')
        out.append(ind + 'endif')
    else:
        # unconditional return inside a failure branch: log the code as it stands before the line runs, then the line
        out.append(wr(ind, site))
        out.append(s)
    n += 1
out += lines[i1:]
open(p, 'w').write('\n'.join(out))
print('patched returns:', n)
