"""Figures of the executable reference of Nemoto (2008).

usage: plot_nemoto.py RESULTS_DIR FIG_DIR

 figures_6_11.png        reproduction of Figures 6-11: Bendiksen, Chexal (CORR-2) and Chexal as
                         printed (JF = 0), with the points digitized from the thesis
 chexal_primsf.png       C0 and Vgj of PRIMS-F against Nemoto at the same flow pair (low velocities)
 h_of_j_fixture1071.png  cell momentum against total superficial velocity at the state of the
                         PRIMS-F refusal 1071 (root multiplicity of the velocity recovery)
"""
import csv, os, sys, math

COL = ['#2a78d6', '#eb6834', '#1baf8f', '#eda200', '#e87ba9', '#4b3fb8']
INK = '#52514e'


def rd(p):
    return list(csv.DictReader(open(p)))


def style(a):
    a.grid(color='#d9d8d4', lw=0.5); a.spines['top'].set_visible(False); a.spines['right'].set_visible(False)


def main():
    R, F = sys.argv[1:3]
    os.makedirs(F, exist_ok=True)
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    here = os.path.dirname(os.path.abspath(__file__))
    dig = rd(os.path.join(here, '..', 'digitized', 'figures_6_11_points.csv'))
    c2 = rd(os.path.join(R, 'figs_6_11_corr2.csv')); ap = rd(os.path.join(R, 'figs_6_11_as_printed.csv'))
    fig, ax = plt.subplots(2, 3, figsize=(13, 7.4), sharex=True)
    titles = {6: 'horizontal, α = 0,25', 7: 'horizontal, α = 0,50', 8: 'horizontal, α = 0,75', 9: 'vertical, α = 0,25', 10: 'vertical, α = 0,50', 11: 'vertical, α = 0,75'}
    for k, fg in enumerate(range(6, 12)):
        a = ax[k // 3][k % 3]
        r2 = [r for r in c2 if int(r['figure']) == fg]; ra = [r for r in ap if int(r['figure']) == fg]
        j = [float(r['j_m_s']) for r in r2]
        a.plot(j, [float(r['jg_bendiksen_m_s']) for r in r2], color=COL[0], lw=1.6, label='j_g Bendiksen (Ap. B)')
        a.plot(j, [float(r['jg_chexal_m_s']) for r in r2], color=COL[1], lw=1.6, label='j_g Chexal, JF = JT − JG (CORR-2)')
        a.plot(j, [float(r['jg_chexal_m_s']) for r in ra], color=COL[2], lw=1.6, ls='--', label='j_g Chexal como impresso (JF = 0)')
        pts = [p for p in dig if int(p['figure']) == fg and p['curve'].startswith('jg')]
        for p in pts:
            a.plot(float(p['j_m_s']), float(p['value_m_s']), 'o' if 'bendiksen' in p['curve'] else 's', ms=6.5, mfc='white', mec=COL[0] if 'bendiksen' in p['curve'] else INK, mew=1.4, zorder=5)
        a.set_title('Figura %d — %s' % (fg, titles[fg]), fontsize=10, color=INK); style(a)
        if k >= 3:
            a.set_xlabel('velocidade superficial total (m/s)')
        if k % 3 == 0:
            a.set_ylabel('velocidade superficial do gás (m/s)')
    hh, ll = ax[0][0].get_legend_handles_labels()
    from matplotlib.lines import Line2D
    hh += [Line2D([], [], marker='o', ls='', mfc='white', mec=COL[0], mew=1.4), Line2D([], [], marker='s', ls='', mfc='white', mec=INK, mew=1.4)]
    ll += ['digitalizado da tese: Bendiksen', 'digitalizado da tese: Chexal']
    fig.legend(hh, ll, fontsize=8.5, frameon=False, ncol=3, loc='upper center')
    fig.tight_layout(rect=(0, 0, 1, 0.93)); fig.savefig(os.path.join(F, 'figures_6_11.png'), dpi=130); plt.close(fig)

    lowp = os.path.join(R, 'compare_low.csv')
    if os.path.isfile(lowp):
        low = rd(lowp)
        ths = sorted({float(r['theta_nemoto_rad']) for r in low}); sel = [ths[0], ths[len(ths) // 2], ths[-1]]
        fig, ax = plt.subplots(2, 3, figsize=(13, 6.6), sharex=True)
        for k, th in enumerate(sel):
            for i, al in enumerate([0.25, 0.5, 0.75]):
                rr = [r for r in low if float(r['theta_nemoto_rad']) == th and abs(float(r['alpha']) - al) < 1e-9]
                j = [float(r['j_m_s']) for r in rr]
                ax[0][k].plot(j, [float(r['nc_cd']) for r in rr], color=COL[i], lw=1.5, label='Nemoto, α = %.2f' % al)
                ok = [r for r in rr if r['pc_status_at_nemoto'] == '0']
                ax[0][k].plot([float(r['j_m_s']) for r in ok], [float(r['pc_c0_at_nemoto']) for r in ok], 'o', ms=3.2, mfc='white', mec=COL[i], mew=1.0, label='PRIMS-F, α = %.2f' % al)
                ax[1][k].plot(j, [float(r['nc_ud_m_s']) for r in rr], color=COL[i], lw=1.5)
                ax[1][k].plot([float(r['j_m_s']) for r in ok], [float(r['pc_vgj_at_nemoto_m_s']) for r in ok], 'o', ms=3.2, mfc='white', mec=COL[i], mew=1.0)
            ax[0][k].set_title('θ = %.1f°' % (th * 180 / math.pi), fontsize=10, color=INK); ax[1][k].set_xlabel('velocidade superficial total (m/s)')
            style(ax[0][k]); style(ax[1][k]); ax[0][k].set_ylim(0, 3)
        ax[0][0].set_ylabel('C0'); ax[1][0].set_ylabel('Vgj (m/s)')
        hh, ll = ax[0][0].get_legend_handles_labels(); fig.legend(hh, ll, fontsize=8.5, frameon=False, ncol=6, loc='upper center')
        fig.tight_layout(rect=(0, 0, 1, 0.94)); fig.savefig(os.path.join(F, 'chexal_primsf.png'), dpi=130); plt.close(fig)

    for name in ('h_of_j_fixture1071', 'h_of_j_vertical'):
        hp = os.path.join(R, name + '.csv')
        if not os.path.isfile(hp):
            continue
        h = rd(hp)
        fig, a = plt.subplots(figsize=(8.6, 4.4))
        for kind, lab, c in (('0', 'rotina de Nemoto (Ap. C)', COL[0]), ('1', 'PRIMS-F module_chexal_1992 (AUTO)', COL[1])):
            rr = [r for r in h if r['kind'] == kind and r['m_kg_m2_s']]
            a.plot([float(r['j_m_s']) for r in rr], [float(r['m_kg_m2_s']) for r in rr], '.', ms=3.2, color=c, label=lab)
        a.axhline(0, color=INK, lw=0.6); a.axvline(0, color=INK, lw=0.6)
        a.set_xlabel('velocidade superficial total j (m/s)'); a.set_ylabel('ρ_l j − (ρ_l − ρ_g) j_g  (kg m⁻² s⁻¹)')
        r0 = h[0]; a.set_title('θ = %.1f°, α = %s, p = %.2f bar' % (float(r0['theta_rad']) * 180 / math.pi, r0['alpha'].strip(), float(r0['p_Pa']) / 1e5), fontsize=10, color=INK)
        style(a); a.legend(fontsize=8.5, frameon=False)
        fig.tight_layout(); fig.savefig(os.path.join(F, name + '.png'), dpi=130); plt.close(fig)


main()
