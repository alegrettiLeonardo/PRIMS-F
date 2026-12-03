# R27.8 frente E: ciclos nascimento/morte da frente de acumulação do oleoduto junto à junção (front.csv) e fluxo de gás
# da junção antes/depois. uso: python3 r278_osc_front.py RUN_DIR
import csv,sys,os
D=os.path.join(sys.argv[1],'')
fr=list(csv.reader(open(D+'front.csv')))[1:]
jt=[(float(r['time_s']),r) for r in csv.DictReader(open(D+'junction_transmission.csv'))]
cyc=[];cur=None
for r in fr:
    t=float(r[1]);ev=int(r[3])
    if ev==1: cur={'t0':t,'xmax':0,'lmin':9,'smax':0}
    if cur is not None:
        cur['xmax']=max(cur['xmax'],float(r[6]));cur['smax']=max(cur['smax'],float(r[7]))
        if float(r[11])!=0: cur['lmin']=min(cur['lmin'],float(r[11]))
        cur['aS']=float(r[8])
    if ev==4 and cur: cur['t1']=t;cyc.append(cur);cur=None
for c in cyc:
    pre=[r for t,r in jt if t<c['t0']][-1]; post=[r for t,r in jt if t>c['t1']][0]
    print('%.3f-%.3f dur=%.2f xmax=%.4f m s_end=%.4f lax_min=%.3f | before Gg*=%.4g g0=%.4g | after Gg*=%.4g aR*=%.4g g0=%s'%(c['t0'],c['t1'],c['t1']-c['t0'],c['xmax'],c['smax'],c['lmin'],float(pre['Gg_star_kg_m2_s']),float(pre['g0_kg_m2_s']),float(post['Gg_star_kg_m2_s']),float(post['alpha_riser_star']),post['g0_kg_m2_s'].strip()[:8]))
