import json,sys
d=json.load(open(sys.argv[1]))
ok=[c for c in d['cases'] if c['classification_r26']['category'] in ('SS1','SS2','STABLE')]
for k in ('Ps_bar_a','T_C','jg0_m_s','jl0_m_s'):
    v=[c['bc'][k] for c in ok]; print(k,min(v),max(v))
allc=d['cases']
for k in ('Ps_bar_a','T_C'):
    v=[c['bc'][k] for c in allc]; print('all',k,min(v),max(v))
for c in ok: print(c['case_id'],c['bc']['Ps_bar_a'],c['bc']['jl0_m_s'],c['bc']['jg0_m_s'],c['classification_r26']['category'])
