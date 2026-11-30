#!/usr/bin/env python3
"""R27 P0.2: diagnostic copy of restart_write_file that writes the SAME byte stream variable by variable and logs the
stream position of each variable (stream access has no record markers, so the layout is unchanged)."""
import re, sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
start = s.index('    subroutine restart_write_file()')
end = s.index('    end subroutine', start)
body = s[start:end]
# the three multi-line write(un) statements with plain variable lists (reals, integers, counters) + flags
pat = re.compile(r'      write\(un\) &\n((?:\s*\n)?(?:.*&\n)*.*\n)')
out = body
names_all = []
for m in pat.finditer(body):
    txt = m.group(1)
    lst = ''.join(l.rstrip().rstrip('&') for l in txt.split('\n'))
    names = [v.strip() for v in lst.split(',') if v.strip()]
    names_all += names
    rep = ''.join(f"      inquire(unit=un,pos=rdpos);write(rdu,'(a,1x,i0)')'{n}',rdpos;write(un){n}\n" for n in names)
    rep += "      inquire(unit=un,pos=rdpos);write(rdu,'(a,1x,i0)')'END_RECORD',rdpos\n"
    out = out.replace(m.group(0), rep, 1)
out = out.replace("      character(len=600)::fn\n",
                  "      character(len=600)::fn\n      integer::rdu,rdpos\n", 1)
out = out.replace("      write(un)'PRIMSFRS',3,isg,rsg,sig\n",
                  "      open(newunit=rdu,file=trim(this%cfg%out_dir)//'/restart_layout.txt',status='replace')\n"
                  "      write(un)'PRIMSFRS',3,isg,rsg,sig\n", 1)
out = out.replace("      close(un)\n      hfile=file_hash", "      inquire(unit=un,pos=rdpos);write(rdu,'(a,1x,i0)')'END_STATE',rdpos;close(rdu)\n      close(un)\n      hfile=file_hash", 1)
s2 = s[:start] + out + s[end:]
open(dst, 'w').write(s2)
print(len(names_all), 'variables split')
