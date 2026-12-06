#!/usr/bin/env python3
"""R27.8 q23b: pre-registered GCI rule (last 5 cycles, ratio 2, Fs 1.25) on the K_S temporal levels of T4C07.
Input: classifier/LS_BBN_KS_q23_T4C07.csv (r278_ls_bbn.py on the KS_T4C07 runs). s_t = 12.5463 m."""
import csv, math, sys
import numpy as np
E=__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'..','classifier')+'/'
st=12.5463
rows=list(csv.DictReader(open(E+'LS_BBN_KS_q23_T4C07.csv')))
res={}
for run in ['KS_T4C07_N51','KS_T4C07_N51_DT2','KS_T4C07_N51_DT4']:
    rr=[r for r in rows if r['run']==run]
    rr=sorted(rr,key=lambda r:int(r['cycle']))[-5:]
    rc=np.mean([float(r['L_s_classifier'])/st for r in rr])
    kb=[k for k in rr[0] if k=='L_s_bbn_0.001']
    rb=np.mean([float(r[kb[0]])/st for r in rr]) if kb else float('nan')
    T=np.mean([float(r['T']) for r in rr])
    res[run]=(rc,rb,T); print(run,'last5 r=%.4f rBBN=%.4f T=%.2f'%(rc,rb,T), kb)
def gci(f3,f2,f1):  # coarse, medium, fine ; ratio 2
    e32=f3-f2; e21=f2-f1; R=e21/e32
    p=math.log(abs(e32/e21))/math.log(2)
    ext=f1+(f1-f2)/(2**p-1)
    g=1.25*abs((f1-f2)/f1)/(2**p-1)
    return R,p,ext,g,f1*(1-g),f1*(1+g)
for i,name in [(0,'r'),(1,'rBBN'),(2,'T')]:
    f3,f2,f1=[res[k][i] for k in ['KS_T4C07_N51','KS_T4C07_N51_DT2','KS_T4C07_N51_DT4']]
    o=gci(f3,f2,f1); print(name,"coarse..fine",round(f3,4),round(f2,4),round(f1,4),"R=%.3f p=%.2f ext=%.4f GCI=%.2f%% band %.4f-%.4f"%(o[0],o[1],o[2],o[3]*100,o[4],o[5]))
