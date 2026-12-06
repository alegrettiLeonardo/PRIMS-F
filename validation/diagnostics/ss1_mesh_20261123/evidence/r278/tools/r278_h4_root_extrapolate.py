import sys,math
import numpy as np
O=sys.argv[1]
rows=[l.split(',') for l in open(O+'/h4scan.csv') if l and (l[0].isdigit() or l[0]==' ')]
for G in ('1','3'):
    ev=np.array([[float(x[1]),float(x[2]),float(x[3]),float(x[4])] for x in rows if x[0].strip()==G and x[5].strip()=='0'])
    pl0=ev[:,0].min()
    # nearest 3 pL columns to boundary
    cols=sorted(set(ev[:,0]))[:4]
    sel=ev[np.isin(ev[:,0],cols)]
    A=np.c_[sel[:,0]-pl0,sel[:,1]-sel[:,1].mean(),np.ones(len(sel))]
    c1=np.linalg.lstsq(A,sel[:,2],rcond=None)[0]; c2=np.linalg.lstsq(A,sel[:,3],rcond=None)[0]
    J=np.array([[c1[0],c1[1]],[c2[0],c2[1]]]); b=-np.array([c1[2],c2[2]])
    d=np.linalg.solve(J,b)
    print(f"grid {G}: boundary pL={pl0:.10g}; linear root at dpL={d[0]:.3e} (rel {d[0]/pl0:.2e}), pM={sel[:,1].mean()+d[1]:.8g}; J={J.ravel()}")
    # sign changes along boundary column
    b0=ev[ev[:,0]==pl0]; b0=b0[np.argsort(b0[:,1])]
    s1=np.sum(np.diff(np.sign(b0[:,2]))!=0); s2=np.sum(np.diff(np.sign(b0[:,3]))!=0)
    print("  boundary column sign changes r1,r2:",s1,s2, " r1 range",b0[:,2].min(),b0[:,2].max()," r2 range",b0[:,3].min(),b0[:,3].max())
