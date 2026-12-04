# R27.8 frente B: continuidade da curva acústica INTEGRAL (LEGACY: M; FROZEN: 100000+M; FROZEN+ADAPTIVE: 200000+M) e do resíduo H7 na varredura
# de p_L1 gravada pelo build fdiag (<H7SCAN>.curve). uso: python3 r278_curve_cont.py H7SCAN.curve
# jump = max|Δ| / mediana|Δ| entre pontos vizinhos (curva contínua e suave: ~1-3; salto: >> 10).
import csv,sys,statistics as st
rows=list(csv.DictReader(open(sys.argv[1])))
by={}
for r in rows: by.setdefault(int(r['M']),[]).append(r)
def arr(rs,k): return [float(r[k]) for r in rs]
ref=by.get(100000+4096) or by.get(4096)
refname='FROZEN M4096' if 100000+4096 in by else 'LEGACY M4096'
print('referência:',refname)
print('%-14s %4s %5s %10s %10s %10s %11s %11s %11s %6s'%('modo','M','n','jump_u1','jump_ug','jump_r1','maxerr_u1','relerr_U','maxerr_r1','parts'))
for M in sorted(by):
    rs=sorted(by[M],key=lambda r:float(r['p1']))
    ok=[r for r in rs if int(r['code'])==0]
    mode='ADAPTIVE' if M>200000 else 'FROZEN' if M>100000 else 'LEGACY'; m=M%100000
    def jump(k):
        v=arr(ok,k); d=[abs(b-a) for a,b in zip(v,v[1:])]
        md=st.median(d) if d else 0
        return max(d)/md if md>0 else float('inf') if d and max(d)>0 else 0
    rr=sorted(ref,key=lambda r:float(r['p1']))
    e1=max(abs(float(a['u1_1'])-float(b['u1_1'])) for a,b in zip(rs,rr) if int(a['code'])==0 and int(b['code'])==0) if ok else float('nan')
    rel=max(max(abs(float(a[k])-float(b[k]))/max(abs(float(b[k])),1e-300) for k in ('u1_1','u1_2','u1_3')) for a,b in zip(rs,rr) if int(a['code'])==0 and int(b['code'])==0) if ok else float('nan')
    er=max(abs(float(a['r1s'])-float(b['r1s'])) for a,b in zip(rs,rr) if int(a['code'])==0 and int(b['code'])==0) if ok else float('nan')
    print('%-14s %4d %5d %10.3g %10.3g %10.3g %11.3e %11.3e %11.3e %6s  fail=%d'%(mode,m,len(rs),jump('u1_1'),jump('u_g'),jump('r1s'),e1,rel,er,max(int(r['n_parts']) for r in rs),len(rs)-len(ok)))
