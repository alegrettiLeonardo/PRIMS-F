"""Round 19: tables of the report generated from the analysis JSON files (no number is typed by hand).

usage: r19_report_tables.py ANALYSIS_DIR RUNS_DIR TEMPLATE.md OUT.md

Every marker {{NAME}} of the template is replaced by the fragment of the same name; the fragments
are also written to ANALYSIS_DIR/tables/NAME.md. Unknown markers stop the script.
"""
import json, os, re, sys

A, RUNS, TPL, OUT = sys.argv[1:5]


def pt(x, f='%.3f'):
    if x is None:
        return '—'
    if isinstance(x, str):
        return x
    return (f % x).replace('.', ',')


def sci(x):
    if x is None:
        return '—'
    if isinstance(x, str):
        x = fnum(x)
        if x is None:
            return '—'
    if x == 0:
        return '0'
    m, e = ('%.1e' % x).split('e')
    return '%s·10^%d' % (m.replace('.', ','), int(e))


def fnum(s):
    if s is None:
        return None
    s = s.strip().split()[0]
    try:
        return float(s)
    except ValueError:
        try:
            return float(re.sub(r'(?<=[0-9])([+-][0-9]{3})$', lambda m: 'E' + m.group(1), s))
        except ValueError:
            return None


def load(p):
    p = os.path.join(A, p)
    return json.load(open(p)) if os.path.isfile(p) else None


def status(run):
    st = {}
    p = os.path.join(RUNS, run, 'run_status.txt')
    if os.path.isfile(p):
        for l in open(p):
            if '=' in l:
                a, b = l.split('=', 1); st[a.strip()] = b.strip()
    return st


def mean(r, q):
    return r.get('summary', {}).get(q, {}).get('mean')


def rng(r, q, f='%.2f'):
    s = r.get('summary', {}).get(q)
    if not s:
        return '—'
    return '%s (%s–%s; n = %d)' % (pt(s['mean'], f), pt(s['min'], f), pt(s['max'], f), s['n'])


F = {}
main = load('cycle_qualification.json'); longr = load('long/cycle_qualification.json'); nop = load('noprs/cycle_qualification.json')
t800 = load('t800/cycle_qualification.json'); aud = load('front_limiter_audit.json')

# ---- campaign
rows = ['| Corrida | N | Δt máx. (s) | Δt médio (s) | t final (s) | Término | Passos aceitos / rejeitados | Ciclos completos | Estabelecidos no fim (maior sequência) | Balanço de massa máx. líq. / gás (kg) | Tempo de parede (s) |', '|---|---|---|---|---|---|---|---|---|---|---|']
for k, r in main['runs'].items():
    if r.get('missing'):
        rows.append('| `%s` | %d | %s | — | — | sem saída | — | — | — | — | — |' % (r['run'], r['N'], pt(r['dt_max_s'], '%g'))); continue
    s = r['status']
    rows.append('| `%s` | %d | %s | %s | %s | %s (%s) | %s / %s | %d | %d (%d) | %s / %s | %s |' % (
        r['run'], r['N'], pt(r['dt_max_s'], '%g'), pt(r.get('dt_mean_s'), '%.4f'), pt(r['time_end_s'], '%.1f'), s['termination_reason'], s['status'],
        s['accepted_steps'], s['rejected_steps'], r['complete_cycles'], r['established_cycles_at_end'], r.get('longest_run_of_established_cycles', 0),
        sci(r['mass_balance_max_abs_kg']['liquid']), sci(r['mass_balance_max_abs_kg']['gas']), pt(fnum(s['wall_seconds']), '%.0f')))
F['RUNS'] = '\n'.join(rows)

rows = ['| Corrida | Base do resumo | Período T (s) | Δp entrada (bar) | Δp fim do oleoduto (bar) | Δp base do riser (bar) | x máx. (m) | α máx. no riser | Fr_j máx. no riser |', '|---|---|---|---|---|---|---|---|---|']
for k, r in main['runs'].items():
    if r.get('missing') or not r.get('summary'):
        continue
    ex = r.get('riser_extremes', {})
    rows.append('| `%s` | %s | %s | %s | %s | %s | %s | %s | %s |' % (r['run'], r['summary_basis'].replace('established cycles', 'ciclos estabelecidos').replace('last cycle (none established)', 'último ciclo (nenhum estabelecido)'),
        rng(r, 'period_s'), pt(mean(r, 'p_in_amplitude_bar')), pt(mean(r, 'p_pipe_end_amplitude_bar')), pt(mean(r, 'p_riser_base_amplitude_bar')), pt(mean(r, 'x_max_m')),
        pt(ex.get('alpha_max')), pt(ex.get('froude_max'), '%.2f')))
F['CYCLE_SUMMARY'] = '\n'.join(rows)

rows = ['| Corrida | Formação (s) | Produção (s) | Penetração (s) | Blowdown (s) | Soma (s) | ṁ_g máx. na saída (kg/s) |', '|---|---|---|---|---|---|---|']
for k, r in main['runs'].items():
    if r.get('missing') or mean(r, 'stage_blowdown_s') is None:
        continue
    v = [mean(r, q) for q in ('stage_formation_s', 'stage_production_s', 'stage_penetration_s', 'stage_blowdown_s')]
    rows.append('| `%s` | %s | %s | %s | %s | %s | %s |' % (r['run'], pt(v[0], '%.2f'), pt(v[1], '%.2f'), pt(v[2], '%.2f'), pt(v[3], '%.2f'), pt(sum(v), '%.2f'), sci(mean(r, 'mdot_g_out_max_kg_s'))))
F['STAGES'] = '\n'.join(rows)


def ref_table(kind, key, label, quantities):
    out = []
    for q, nm, f in quantities:
        d = main['refinement'][kind].get(q, {})
        for lev, e in d.items():
            xs = e[key]
            t3 = e.get('three_level') or e.get('three_level_finest')
            note = '—'
            if t3:
                if 'observed_order' in t3:
                    note = 'ordem observada %s' % pt(t3['observed_order'], '%.2f')
                    if 'richardson_extrapolation' in t3:
                        note += '; Richardson %s; GCI do nível fino %s %%' % (pt(t3['richardson_extrapolation'], f), pt(t3['gci_fine_percent'], '%.2f'))
                    else:
                        note += '; fora de [0,5; 2,5]: sem extrapolação nem GCI'
                else:
                    note = t3['note'].replace('differences not monotone: no observed order, no extrapolation, no GCI', 'diferenças não monótonas: sem ordem, sem extrapolação, sem GCI').replace('refinement ratios', 'razões de refinamento').replace('differ: no observed order', 'diferentes: sem ordem')
            elif len(xs) < 3:
                note = 'dois níveis: sem ordem'
            extra = ''
            if kind == 'temporal' and e.get('dt_mean_s'):
                extra = ' [Δt médio ' + '; '.join(pt(v, '%.4f') for v in e['dt_mean_s']) + ']'
            out.append('| %s | %s | %s%s | %s | %s |' % (nm, lev.replace('dt', 'Δt máx. ').replace('N', 'N = ', 1) if kind == 'temporal' else lev.replace('dt', 'Δt máx. '),
                       '; '.join(pt(v, '%g') for v in xs), extra, '; '.join(pt(v, f) for v in e['values']), note))
    return '\n'.join(['| Grandeza | Série | %s | Valores | Ordem / extrapolação |' % label, '|---|---|---|---|---|'] + out)


Q3 = [('period_s', 'Período (s)', '%.3f'), ('p_in_amplitude_bar', 'Δp entrada (bar)', '%.4f'), ('x_max_m', 'x máx. (m)', '%.3f')]
F['TEMPORAL'] = ref_table('temporal', 'dt_max_s', 'Δt máx. (s)', Q3)
F['SPATIAL'] = ref_table('spatial', 'N', 'N', Q3)


def cyc_table(d, title):
    rows = ['| Corrida | Ciclos completos | Estabelecidos no fim | Maior sequência | Ciclo-limite (≥ 5) | T_k (s); * = estabelecido | Retorno de Poincaré d_k |', '|---|---|---|---|---|---|---|']
    for k, r in d['runs'].items():
        if r.get('missing'):
            rows.append('| `%s` | sem saída | | | | | |' % r['run']); continue
        rows.append('| `%s` | %d | %d | %d | %s | %s | %s |' % (r['run'], r['complete_cycles'], r['established_cycles_at_end'], r.get('longest_run_of_established_cycles', 0),
            '**QUALIFICADO**' if r['limit_cycle_qualified'] else 'não qualificado',
            ' '.join(pt(c['period_s'], '%.2f') + ('*' if c['established'] else '') for c in r['cycles']),
            ' '.join(sci(c['poincare_return']) for c in r['cycles'])))
    return '\n'.join(rows)


F['LONG'] = cyc_table(longr, '') if longr else '*(corridas longas ausentes)*'
F['T800'] = cyc_table(t800, '') if t800 else '*(corridas T800 não concluídas até a emissão deste relatório: NOT_VERIFIED)*'
if t800:
    rows = ['| Corrida | T (s) | Δp entrada (bar) | x máx. (m) | Formação / produção / penetração / blowdown (s) |', '|---|---|---|---|---|']
    for k, r in t800['runs'].items():
        if r.get('missing') or not r.get('summary'):
            continue
        rows.append('| `%s` | %s | %s | %s | %s / %s / %s / %s |' % (r['run'], rng(r, 'period_s', '%.3f'), pt(mean(r, 'p_in_amplitude_bar'), '%.4f'), pt(mean(r, 'x_max_m')),
            pt(mean(r, 'stage_formation_s'), '%.2f'), pt(mean(r, 'stage_production_s'), '%.2f'), pt(mean(r, 'stage_penetration_s'), '%.2f'), pt(mean(r, 'stage_blowdown_s'), '%.2f')))
    F['T800_SUMMARY'] = '\n'.join(rows)
else:
    F['T800_SUMMARY'] = ''
if nop:
    rows = ['| Corrida | T (s) | Δp entrada (bar) | x máx. (m) | Passos aceitos / rejeitados |', '|---|---|---|---|---|']
    for k, r in nop['runs'].items():
        if r.get('missing'):
            continue
        rows.append('| `%s` (%s) | %s | %s | %s | %s / %s |' % (r['run'], k, rng(r, 'period_s', '%.3f'), pt(mean(r, 'p_in_amplitude_bar'), '%.4f'), pt(mean(r, 'x_max_m')), r['status']['accepted_steps'], r['status']['rejected_steps']))
    F['NOPRS'] = '\n'.join(rows)

# ---- audit
if aud:
    rows = ['| Corrida | Passos | Passos limitados | No trecho selado / na penetração / no blowdown | Doador com U2 = 0 exato | ψ < 10⁻³ | Massa pelas faces limitadas (kg) | ∑\\|F_Roe − F_lim\\| A Δt (kg) | Gás injetado (kg) |', '|---|---|---|---|---|---|---|---|---|']
    for o in aud:
        l = o['limiter']; bs = l['by_stage']
        rows.append('| `%s` | %d | %d | %d / %d / %d | %d | %d | %s | %s | %s |' % (o['run'], l['steps'], l['limited_steps'], bs.get('sealed', 0), bs.get('penetration', 0), bs.get('blowdown', 0),
            l['by_donor_gas_decade_kg_m3'].get('0', 0), l['psi_below_1e-3'], sci(l['mass_through_limited_faces_kg']), sci(l['mass_difference_roe_minus_limited_kg']), pt(l['gas_inflow_integral_kg'], '%.4f')))
    F['AUDIT_LIMITER'] = '\n'.join(rows)
    rows = ['| Corrida | Instantâneos com frente | α abaixo da frente (mín–máx) | α acima (percentil 95 / máx.) | \\|α_B − α abaixo\\| máx. | Velocidade da frente (m/s) | \\|s − u_g abaixo\\| média / p95 / máx. (m/s) |', '|---|---|---|---|---|---|---|']
    for o in aud:
        h = o.get('penetration_front')
        if not h:
            continue
        d = h['abs_head_speed_minus_ug_below_m_s']
        rows.append('| `%s` | %d | %s–%s | %s / %s | %s | %s–%s | %s / %s / %s |' % (o['run'], h['snapshots_with_head'], pt(h['alpha_below_min_max'][0], '%.4f'), pt(h['alpha_below_min_max'][1], '%.4f'),
            sci(h.get('alpha_above_q95')), sci(h['alpha_above_max']), sci(h['alpha_B_minus_alpha_below_max_abs']), pt(h['head_speed_min_max_m_s'][0], '%.2f'), pt(h['head_speed_min_max_m_s'][1], '%.2f'),
            pt(d['mean'], '%.4f'), pt(d.get('q95'), '%.4f'), pt(d['max'], '%.4f')))
    F['AUDIT_HEAD'] = '\n'.join(rows)
    rows = ['| Corrida | Estado das frentes no passo | Passos | \\|R3_oleoduto\\| máx. (Pa) | \\|R3_oleoduto + R3_riser\\| máx. (Pa) |', '|---|---|---|---|---|']
    tr = {'no pipe front / no riser head': 'sem frente', 'pipe front / no riser head': 'frente no oleoduto', 'no pipe front / riser head': 'frente no riser',
          'pipe front / riser head': 'duas frentes'}
    for o in aud[:3]:
        for k, v in sorted(o.get('momentum_ledger_after_bookkeeping', {}).items()):
            ev = k.endswith(' / event'); kk = k.replace(' / event', '')
            rows.append('| `%s` | %s%s | %d | %s | %s |' % (o['run'], tr.get(kk, kk), ' — passo com evento' if ev else '', v['steps'], sci(v['max_abs_pipe_Pa']), sci(v['max_abs_total_Pa'])))
    F['AUDIT_LEDGER'] = '\n'.join(rows)
    rows = ['| Corrida | RH líquido máx. (kg m⁻² s⁻¹) | RH gás máx. | RH momento máx. (Pa) | Remapeamentos | Frentes: formadas / cruz. montante / cruz. jusante / extintas | Frente do riser: criadas / cruz. acima / cruz. abaixo | Violações de Lax |', '|---|---|---|---|---|---|---|---|']
    for o in aud:
        s = o['run_status']
        rows.append('| `%s` | %s | %s | %s | %s | %s / %s / %s / %s | %s / %s / %s | %s |' % (o['run'], sci(s.get('front_rh_liquid_max_abs_kg_m2_s')), sci(s.get('front_rh_gas_max_abs_kg_m2_s')), sci(s.get('front_rh_momentum_max_abs_Pa')),
            s.get('conservative_remaps'), s.get('front_formed'), s.get('front_crossings_upstream'), s.get('front_crossings_downstream'), s.get('front_vanished'),
            s.get('riser_head_created'), s.get('riser_head_crossings_up'), s.get('riser_head_crossings_down'), s.get('front_lax_violations')))
    F['AUDIT_RH'] = '\n'.join(rows)

# ---- r19c diagnostics (gas residual by level; momentum of the converged assembly; remap defect)
bins = [('gas_residual_U2_ge_1e-4_kg_m3', '≥ 10⁻⁴'), ('gas_residual_U2_1e-7_1e-4', '10⁻⁷ – 10⁻⁴'), ('gas_residual_U2_1e-10_1e-7', '10⁻¹⁰ – 10⁻⁷'), ('gas_residual_U2_1e-13_1e-10', '10⁻¹³ – 10⁻¹⁰'),
        ('gas_residual_U2_1e-16_1e-13', '10⁻¹⁶ – 10⁻¹³'), ('gas_residual_U2_1e-20_1e-16', '10⁻²⁰ – 10⁻¹⁶'), ('gas_residual_U2_1e-30_1e-20', '10⁻³⁰ – 10⁻²⁰'), ('gas_residual_U2_lt_1e-30', '< 10⁻³⁰')]
dr = [r for r in ('DIAG19C_N51_RH', 'L1O_noPRS_N51_T500', 'L1O_noPRS_N101_T500') if status(r).get('gas_residual_U2_lt_1e-30')]
rows = ['| U2 da célula (kg/m³) | ' + ' | '.join('`%s`: células·passo; resíduo relativo máx.; resíduo absoluto máx. (kg)' % r for r in dr) + ' |', '|---|' + '---|' * len(dr)]
for key, lab in bins:
    cells = []
    for r in dr:
        v = status(r)[key].split()
        cells.append('%s; %s; %s' % (v[0], sci(v[1]), sci(v[2])))
    rows.append('| %s | %s |' % (lab, ' | '.join(cells)))
F['BINS'] = '\n'.join(rows)
rows = ['| Corrida (binário r19c) | Resíduo de momento do passo convergido: oleoduto / riser (Pa) | total (Pa) | Defeito de conservação dos remapeamentos (adim.: líquido, gás, momento) | Massa gasosa mínima numa célula (kg/m³) |', '|---|---|---|---|---|']
for r in dr:
    s = status(r); m = s['momentum_converged_residual_max_abs_pipe_riser_Pa'].split(); d = s['remap_conservation_defect_max_abs_nondim'].split()
    rows.append('| `%s` | %s / %s | %s | %s; %s; %s | %s |' % (r, sci(m[0]), sci(m[1]), sci(s['momentum_converged_residual_max_abs_total_Pa']), sci(d[0]), sci(d[1]), sci(d[2]), sci(s['gas_mass_min_cell_kg_m3'])))
F['DIAG19C'] = '\n'.join(rows)
rows = ['| Corrida | Massa gasosa mínima numa célula (kg/m³) | Resíduo gasoso absoluto em células evanescentes: máx. por passo / soma (kg) | Atualizações exponenciais | Jacobianos de contorno unilaterais | Palpites alternativos da frente |', '|---|---|---|---|---|---|']
for k, r in main['runs'].items():
    if r.get('missing'):
        continue
    s = status(r['run'])
    rows.append('| `%s` | %s | %s / %s | %s | %s | %s |' % (r['run'], sci(s.get('gas_mass_min_cell_kg_m3')), sci(s.get('evanescent_gas_residual_max_abs_step_kg')), sci(s.get('evanescent_gas_residual_abs_sum_kg')),
        s.get('newton_gas_exponential_updates', '—'), s.get('boundary_jacobian_forward_evaluations', '—'), s.get('riser_head_guess_fallbacks', '—')))
F['EVANESCENT'] = '\n'.join(rows)

# ---- audit of junction_h4_start='EXPAND'
import hashlib


def sha(path, nlines=None):
    if not os.path.isfile(path):
        return None
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for i, l in enumerate(f):
            if nlines is not None and i >= nlines:
                break
            h.update(l)
    return h.hexdigest()


rows = ['| Corrida (binário r19c) | Término | t final (s) | Soluções H4 com partida expandida | Comparação |', '|---|---|---|---|---|']
s1 = status('H4X_N51_RH')
if s1:
    same = all(sha(os.path.join(RUNS, 'H4X_N51_RH', f)) == sha(os.path.join(RUNS, 'DIAG19C_N51_RH', f)) for f in ('monitor.csv', 'front.csv', 'riser_front.csv', 'conservation.csv', 'checkpoint.dat'))
    rows.append('| `H4X_N51_RH` (linha de base + EXPAND, 130 s) | %s | %s | %s | %s |' % (s1.get('termination_reason'), pt(fnum(s1.get('reached_time_s')), '%.2f'), s1.get('junction_h4_expanded_solves'),
                'monitor, front, riser_front, conservation e checkpoint **idênticos** à linha de base' if same else 'difere da linha de base'))
s2 = status('H4X_N401_HEAD_noRH')
if s2.get('termination_reason'):
    n = 6921
    same = sha(os.path.join(RUNS, 'H4X_N401_HEAD_noRH', 'front.csv'), n) == sha(os.path.join(RUNS, 'P01_N401_HEAD_noRH', 'front.csv'), n)
    g = [l.strip() for l in open(os.path.join(RUNS, 'H4X_N401_HEAD_noRH', 'riser_head_guess.csv')) if l.startswith('6921')] if os.path.isfile(os.path.join(RUNS, 'H4X_N401_HEAD_noRH', 'riser_head_guess.csv')) else []
    rows.append('| `H4X_N401_HEAD_noRH` (corrida da R18 + EXPAND) | %s (%s) | %s | %s | %s; palpites no passo 6921: %s |' % (s2.get('termination_reason'), s2.get('status'), pt(fnum(s2.get('reached_time_s')), '%.2f'),
                s2.get('junction_h4_expanded_solves'), 'primeiras 6921 linhas de `front.csv` idênticas às da corrida sem EXPAND' if same else 'trajetória diferente da corrida sem EXPAND antes do passo 6921',
                '; '.join('candidato %s → status %s' % (x.split(',')[2].strip(), x.split(',')[4].strip()) for x in g) or 'sem registro'))
    h4note = ''
else:
    h4note = '\n\n`H4X_N401_HEAD_noRH` (a corrida N401 da R18 repetida com EXPAND, para saber se a partida expandida também resolveria a falha de 245,52 s) **não havia terminado na emissão deste relatório: NOT_VERIFIED.**'
F['H4X'] = '\n'.join(rows) + h4note
# ---- regression summary
rp = os.path.join(os.path.dirname(RUNS.rstrip('/')), 'env_final', 'summary.txt')
if os.path.isfile(rp):
    txt = open(rp).read().strip()
    done = os.path.isfile(os.path.join(os.path.dirname(RUNS.rstrip('/')), 'regr19.DONE'))
    F['REGRESSION'] = ('Resumo gerado por `regr19.sh` com o binário final (`prims_f_r19_final` = r19c)%s:\n\n```\n%s\n```' % ('' if done else ' — **execução ainda incompleta na emissão deste relatório; as linhas ausentes são NOT_VERIFIED**', txt))
else:
    F['REGRESSION'] = '*(regressão não executada: NOT_VERIFIED)*'

os.makedirs(os.path.join(A, 'tables'), exist_ok=True)
for k, v in F.items():
    open(os.path.join(A, 'tables', k + '.md'), 'w').write(v + '\n')
t = open(TPL, encoding='utf-8').read()
miss = [m for m in re.findall(r'\{\{([A-Z0-9_]+)\}\}', t) if m not in F]
if miss:
    sys.exit('unknown markers: %s' % miss)
for k, v in F.items():
    t = t.replace('{{%s}}' % k, v)
open(OUT, 'w', encoding='utf-8', newline='\n').write(t)
print('report written:', OUT, 'fragments:', ', '.join(sorted(F)))
