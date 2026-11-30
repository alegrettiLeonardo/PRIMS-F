#!/usr/bin/env python3
"""guard27b = guard27 + MAXCAP (cap of simultaneous runs) + commit-pressure pause: when the Windows commit charge is
within COMMIT_MARGIN_MB of the commit limit, no new launch (MAXRUN/MAXLIGHT 0, state COMMIT_PAUSE); a system-managed
pagefile then grows in multi-GB chunks (R27 incidents 08:38 and 11:31)."""
import sys
s = open(sys.argv[1]).read()
a = "  echo $mx > $G/MAXRUN; echo $mh > $G/MAXHEAVY; echo $ml > $G/MAXLIGHT\n"
assert s.count(a) == 1
b = ("  cap=${MAXCAP:-4}; [ $mx -gt $cap ] && mx=$cap; [ $ml -gt $cap ] && ml=$cap\n"
     "  if [ $cl -gt 0 ] && [ $((cl - cm)) -lt ${COMMIT_MARGIN_MB:-6144} ]; then mx=0; ml=0; mh=0; st=COMMIT_PAUSE; fi\n" + a)
s = s.replace(a, b)
s = s.replace("# R27 P-1.2/P-1.3 disk + memory guard.", "# R27 guard27b (MAXCAP, commit-pressure pause) - derived from guard27.")
open(sys.argv[2], 'w').write(s)
print('guard27b written')
