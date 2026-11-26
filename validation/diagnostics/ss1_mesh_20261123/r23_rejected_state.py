import sys
L = open(sys.argv[1] + '/last_rejected_state.dat').read().split('\n')
print(L[0][:120]); print(L[1][:120])
rows = []
for l in L[2:]:
    w = l.split()
    if len(w) < 12: continue
    try: v = [float(x) for x in w]
    except ValueError: continue
    rows.append(v)
# columns: i,theta,width,Uold(3),Utrial(3),residual(3)
sc = []
for v in rows:
    i = int(v[0]); uo2, ut2, r = v[4], v[7], v[9:12]
    s2 = max(abs(uo2), abs(ut2), 1e-300)
    sc.append((abs(r[1]) / s2, i, uo2, ut2, r[1], abs(r[0]) / max(v[3], 1e-3), abs(r[2]) / max(abs(v[5]), 1.0)))
sc.sort(reverse=True)
print('largest gas residual relative to content (FLUX scale without throughput):')
for s in sc[:6]:
    print('  cell %3d  |R2|/U2=%.3e  U2old=%.3e U2=%.3e R2=%.3e  liquid %.1e momentum %.1e' % (s[1], s[0], s[2], s[3], s[4], s[5], s[6]))
lst = {int(v[0]): v for v in rows}
k = sc[0][1]
for j in range(k - 3, k + 4):
    if j in lst:
        v = lst[j]; print('  cell %3d theta %.3f U=(%.6e %.3e %.6e) R=(%.2e %.2e %.2e)' % (j, v[1], v[6], v[7], v[8], v[9], v[10], v[11]))
