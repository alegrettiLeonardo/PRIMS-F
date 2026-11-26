"""Round 22: markdown tables of the report from the analysis JSON files (printed to stdout, one block per table)."""
import csv, json, os, sys

A, R = sys.argv[1], sys.argv[2]


def L(name):
    p = os.path.join(A, name)
    return json.load(open(p)) if os.path.isfile(p) else None


def f(x, n=3):
    if x is None:
        return '—'
    return (('%.' + str(n) + 'f') % x).replace('.', ',')


def e(x, n=1):
    return '—' if x is None else (('%.' + str(n) + 'e') % x).replace('.', ',')


def kv(path):
    s = {}
    if os.path.isfile(path):
        for l in open(path):
            if '=' in l:
                a, b = l.split('=', 1); s[a.strip()] = b.strip()
    return s


NAME = {'A': 'Euler / 1ª ordem / dissertação', 'B': 'BDF2 / 1ª ordem / dissertação', 'C': 'Euler / MUSCL / dissertação', 'D': 'BDF2 / MUSCL / dissertação',
        'E': 'Euler / 1ª ordem / Burr', 'F': 'BDF2 / 1ª ordem / Burr', 'G': 'Euler / MUSCL / Burr', 'H': 'BDF2 / MUSCL / Burr'}
doe = L('doe23.json')
print('@@EOS_AUDIT')
print('| Estado | K (m²/s²) | p | ρ_g | ρ_l | α | ρ_g vs p/K |\n|---|---:|---:|---:|---:|---:|---:|')
for tag, nm in (('SS_BARO_N51', 'estacionário, dissertação (`SS_BEN_N51`)'), ('SS_ISO_N51', 'estacionário, Burr (`SS_ISO_N51`)'), ('D8_E_N51', 'transiente em 800 s, Burr (`D8_E_N51`)'),
                ('SS_BBNP_N51', 'estacionário, parâmetros do BBN (`SS_BBNP_N51`)')):
    d = L('eos_audit_%s.json' % tag)
    if d:
        er = d['max_relative_error_vs_independent_40_digit_recovery']
        print('| %s | %s | %s | %s | %s | %s | %s |' % (nm, f(d['K_gas_m2_s2'], 2), e(er['p']), e(er['rhog']), e(er['rhol']), e(er['alpha']), e(er['rhog_vs_pK'])))
print('@@STEADY')
print('| Grandeza | BBN 2010 (§7) | Dissertação (barotrópica) | Burr isotérmica | Burr + parâmetros do BBN |\n|---|---:|---:|---:|---:|')
ss = [L('eos_audit_SS_BARO_N51.json'), L('eos_audit_SS_ISO_N51.json'), L('eos_audit_SS_BBNP_N51.json')]
rows = [('Pressão na base do riser (bar)', 3.02, 'p_riser_base_cell_bar', 4), ('α médio do oleoduto', 0.558, 'alpha_pipe_mean', 4), ('α na base do riser', 0.0381, 'alpha_base', 4),
        ('α no topo do riser', 0.0526, 'alpha_top', 4), ('j_g na base (m/s)', 0.0373, 'jg_base_m_s', 4), ('j_g no topo (m/s)', 0.0541, 'jg_top_m_s', 4),
        ('j_l na base (m/s)', 0.526, 'jl_base_m_s', 4), ('Massa de gás no oleoduto (kg)', None, 'Mg_pipe_kg', 4), ('Volume de gás no oleoduto (m³)', None, 'Vg_pipe_m3', 5)]
for nm, ref, key, n in rows:
    print('| %s | %s | %s |' % (nm, f(ref, n) if ref else '—', ' | '.join(f(s['profile_last_field'][key], n) if s else '—' for s in ss)))
if doe:
    Rr = doe['runs']
    print('@@DOE_RUNS')
    print('| Caso | Tempo / espaço / EOS | Ciclos est. | T (s) | ΔP entrada (bar) | ΔP base (bar) | x máx. (m) | α máx. | Fr máx. | Pico ṁ_g (g/s) | Pico ṁ_l (kg/s) | M_g médio (kg) | CPU (s) | Rejeições |\n|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
    for k in 'ABCDEFGH':
        if k in Rr:
            r = Rr[k]; q = r['responses']
            print('| %s | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %.0f | %d |' % (k, NAME[k], r['established_cycles_at_end'], f(q.get('period_s'), 2), f(q.get('p_in_amplitude_bar'), 4),
                  f(q.get('p_riser_base_amplitude_bar'), 4), f(q.get('x_max_m'), 3), f(q.get('alpha_max'), 3), f(q.get('froude_max'), 3), f(1e3 * q.get('mdot_g_out_max_kg_s', 0), 3), f(q.get('mdot_l_out_max_kg_s'), 3), f(q.get('Mg_mean_kg'), 4), r['cpu_seconds'], r['rejected_steps']))
    if doe.get('effects'):
        E = doe['effects']
        print('@@DOE_EFFECTS')
        keys = [('period_s', 'Y1 período (s)', 3), ('p_riser_base_amplitude_bar', 'Y2 excursão de p na base (bar)', 4), ('x_max_m', 'Y3 comprimento alagado (m)', 3), ('alpha_max', 'Y4 α máx.', 4),
                ('froude_max', 'Y5 Fr máx.', 3), ('stage_blowdown_s', 'Y6 blowdown (s)', 3), ('mdot_g_out_max_kg_s', 'Y7 pico de gás (kg/s)', 6), ('mdot_l_out_max_kg_s', 'Y8 pico de líquido (kg/s)', 3),
                ('Mg_mean_kg', 'Y9 inventário médio de gás (kg)', 4), ('Ml_mean_kg', 'Y9 inventário médio de líquido (kg)', 2), ('cpu_seconds', 'Y10 custo (s de CPU)', 0),
                ('stage_formation_s', 'formação (s)', 3), ('stage_production_s', 'produção (s)', 3), ('stage_penetration_s', 'penetração (s)', 3)]
        print('| Resposta | Média | t (BDF2) | h (MUSCL) | e (Burr) | t×h | t×e | h×e | t×h×e | Dispersão entre ciclos |\n|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
        for k, nm, n in keys:
            if k in E:
                d = E[k]
                print('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |' % (nm, f(d['mean'], n), *[(('%+.' + str(n) + 'f') % d[x]).replace('.', ',') for x in ('t', 'h', 'e', 'th', 'te', 'he', 'the')], f(d.get('max_cycle_spread', 0), n)))
        d = E['period_s']
        print('@@DOE_COND')
        print('Efeito da EOS no período em cada esquema (E−A, F−B, G−C, H−D): ' + ', '.join(f(x, 2) for x in d['e_at_A,B,C,D']) + ' s. Efeito do BDF2 com cada EOS (dissertação, Burr): ' +
              ', '.join(f(x, 2) for x in d['t_at_baro,iso']) + ' s. Efeito do MUSCL com cada EOS: ' + ', '.join(f(x, 2) for x in d['h_at_baro,iso']) + ' s. Resolução temporal dos eventos: %s s.' % f(doe.get('event_time_resolution_s'), 4))
print('@@STAGES')
print('| Caso | Formação (s) | Produção (s) | Penetração (s) | Blowdown (s) | Total (s) | Selado (s) | ΔM_g/ṁ_g0 (s) | p_gás no selo → desbloqueio (bar) | V_g (m³) | V_g Δp/(K ṁ_g0) (s) |\n|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|')
print('| BBN 2010 | 14,3 | 47,3 | 10,5 | 8,3 | 80,4 | 61,6 | — | — | — | — |')
for k in list('ABCDEFGH') + ['RA', 'RE', 'RF', 'BBNP']:
    d = L('phys_%s.json' % k)
    if not d or 'compression' not in d:
        continue
    c = d['cycle']; cp = d['compression']; md = d['parameters']['mdot_g']
    lumped = cp['Vg_seal_m3'] * (cp['p_gas_unseal_bar'] - cp['p_gas_seal_bar']) * 1e5 / d['K_gas_m2_s2'] / md
    print('| %s | %s | %s | %s | %s | %s | %s | %s | %s → %s | %s | %s |' % (k, f(c.get('stage_formation_s'), 2), f(c.get('stage_production_s'), 2), f(c.get('stage_penetration_s'), 2), f(c.get('stage_blowdown_s'), 2), f(c['period_s'], 2),
          f(cp['t_sealed_s'], 2), f(cp['dM_over_mdot_s'], 2), f(cp['p_gas_seal_bar'], 4), f(cp['p_gas_unseal_bar'], 4), f(cp['Vg_seal_m3'], 5), f(lumped, 2)))
print('@@PRESSURE')
print('| Caso | p_base máx. (bar) | p_base mín. (bar) | ΔP (bar) | gravidade | atrito | inércia temporal | convectivo | soma | α médio do riser no mínimo | α médio máx. | α local máx. (s, m) | Fr máx. | j_l saída mín.–máx. (m/s) | j_g saída máx. (m/s) |\n|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---:|')
print('| experimento | ≈ 3,1 | ≈ 2,55 | 0,51 | — | — | — | — | — | ≈ 0,5 (inferido) | — | — | — | — | — |')
print('| BBN 2010 | 3,06 | 2,84 | 0,22 | — | — | — | — | — | — | — | 0,30 (topo) | — | 0,18–0,88 | 0,27 |')
for k in list('ABCDEFGH') + ['RA', 'RE', 'RF', 'BBNP']:
    d = L('phys_%s.json' % k)
    if not d:
        continue
    p = d['pressure']; s = p['amplitude_split_bar']; b = d['blowdown']
    print('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s (%s) | %s | %s–%s | %s |' % (k, f(p['p_base_max_bar'], 4), f(p['p_base_min_bar'], 4), f(p['amplitude_bar'], 4), f(s['gravity'], 4), f(s['friction'], 4),
          f(s['inertia'], 4), f(s['conv'], 4), f(s['sum_terms'], 4), f(p['at_p_min']['alpha_riser_mean'], 3), f(b['alpha_riser_mean_max'], 3), f(b['alpha_max'], 3), f(b['s_alpha_max_m'], 2), f(b['froude_max'], 3),
          f(b['jl_out_min_m_s'], 3), f(b['jl_out_max_m_s'], 3), f(b['jg_out_max_m_s'], 3)))
er = L('eigen_reference.json')
if er:
    print('@@EIGEN')
    print('| U2 (adim.) | r₂ acústico: LAPACK | r₂: STRUCTURED | linha do gás de \\|A\\|: LAPACK | linha do gás: STRUCTURED | outras linhas (ambos) |\n|---:|---:|---:|---:|---:|---:|')
    for s in er['per_level_max']:
        print('| %s | %s | %s | %s | %s | %s |' % (e(s['level'], 0), e(s['r2_rel_err_lapack']), e(s['r2_rel_err_structured']), e(s['absA_gas_row_rel_err_lapack']), e(s['absA_gas_row_rel_err_structured']), e(s['absA_other_rows_err_structured'])))
print('@@EXIT')
print('| Corrida | passo | t (s) | φ | α_B | avanço além da face (mm) | líquido devolvido (g) | RH líquido (kg/m²s) | RH momento (Pa) | α da célula antes → depois |\n|---|---:|---:|---:|---:|---:|---:|---:|---:|---|')
for run in ('X6204_ROB', 'X6204B_ROB', 'S_B_N101', 'S_D_N101', 'R_A_N51', 'R_E_N51', 'S_E_N101', 'S_H_N101'):
    p = os.path.join(R, run, 'riser_head_exit.csv')
    if os.path.isfile(p):
        rows = list(csv.DictReader(open(p)))
        for r in rows[:2]:
            print('| `%s` | %s | %s | %s | %s | %s | %s | %s | %s | %s → %s |' % (run, r['step'], f(float(r['time_s']), 3), f(float(r['phi']), 4), f(float(r['alpha_B']), 4), f(1e3 * float(r['overshoot_m']), 2),
                  f(1e3 * float(r['dM_liquid_kg']), 3), e(float(r['rh_liquid_kg_m2_s'])), e(float(r['rh_momentum_Pa'])), f(float(r['alpha_cell_before']), 4), f(float(r['alpha_cell_after']), 4)))
        if len(rows) > 2:
            ph = [float(r['phi']) for r in rows]; rh = [abs(float(r['rh_momentum_Pa'])) for r in rows if r['rh_momentum_Pa'].strip().lower() != 'nan']
            print('| `%s` | (%d saídas) | | φ mín. %s | | | | | máx. %s | |' % (run, len(rows), f(min(ph), 3), e(max(rh)) if rh else '—'))
print('@@RUNS_STATUS')
print('| Corrida | Conjunto | Estado | t final (s) | Ciclos est. | T (s) | Observação |\n|---|---|---|---:|---:|---:|---|')
ref = L('refinement.json') or {'runs': {}}
bykey = {v['run']: v for v in ref['runs'].values()}
for run in sorted(os.listdir(R)):
    st = kv(os.path.join(R, run, 'run_status.txt'))
    if not st or not os.path.isdir(os.path.join(R, run)):
        continue
    if run.startswith(('R0z', 'J_fcj', 'ID22', 'RB')):
        continue
    b = bykey.get(run, {})
    extra = ' '.join('%s=%s' % (k, st[k]) for k in ('riser_head_exit_remaps', 'riser_head_dissolved_no_jump', 'front_split_robust_starts_halvings', 'outlet_reservoir_evaluations', 'bdf2_positivity_restarts') if k in st)
    print('| `%s` | | %s %s | %s | %s | %s | %s |' % (run, st.get('status'), st.get('termination_reason'), f(float(st.get('reached_time_s', 'nan')), 2), b.get('established_cycles_at_end', ''), f(b.get('period_s'), 3) if b.get('period_s') else '', extra))
