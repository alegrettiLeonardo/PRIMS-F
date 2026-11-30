#!/usr/bin/env python3
"""SS1 temporal visualization with PyVista (round 8). Reads ONLY solver outputs.

Usage:
  plot_temporal_pyvista.py OUTDIR --series LABEL=RUN_DIR [LABEL=RUN_DIR ...]
                           [--anim LABEL=RUN_DIR ...] [--var alpha|p] [--interactive]

Inputs per run (solver outputs, unchanged): monitor.csv(.gz), junction_transmission.csv
(per accepted step: configuration 4 = H4, 7 = H7, Gg*, Gl*, F3*), fields.csv (cell-centred
snapshots at field_interval_s), run_metadata.txt (Lp, beta, catenary CA, Lr), run_status.txt.

A. Time series (seconds, SI): p_in and p at the riser base (kPa), junction-face mass fluxes
   G_g* and G_l* (kg m^-2 s^-1), alpha at the outlet, phase inventories M_g, M_l (kg) and the
   H4/H7 configuration; SEAL/PEN/BLOW markers. Rendered with pyvista.Chart2D (one axis per
   panel, small multiples) and the same panels with Matplotlib for print.
B. 3-D view of the 1-D model: centreline rebuilt from the model geometry (pipe at -beta,
   catenary riser x = CA asinh(s/CA), z = CA (cosh(x/CA) - 1)); a tube with one segment per
   CELL coloured by the cell value (piecewise constant: no spatial interpolation, no invented
   3-D field); radius exaggerated for legibility (stated on screen). Junction, riser base and
   top marked; seal (H7) shown when the junction face is in configuration 7; liquid
   accumulation front in the pipe = most upstream cell of the contiguous run of pipe cells
   next to the junction with holdup >= 0.95 (a display definition, stated on screen).
   Only computed snapshots are shown; nothing is extrapolated past the last snapshot.
C. Exports: PNG panels and snapshots, GIF and MP4 (imageio-ffmpeg if importable), events
   CSV/JSON. Off-screen by default; --interactive opens a window with a time slider.

Events (pre-declared, as cycle_metrics.py, but at accepted-STEP resolution from
junction_transmission.csv): SEAL = first step with configuration 7 after configuration 4;
PEN = first step back in configuration 4 after a SEAL; BLOW = alpha_out crosses 0.05 upward
after PEN (monitor). Refined SEAL time: zero of the linear extrapolation of G_g* through the
last two H4 steps, bounded by [t_last_H4, t_first_H7] (reported separately as an estimate).
"""
import argparse, csv, gzip, json, math, os, re

import numpy as np

PALETTE = ['#2a78d6', '#eb6834', '#1baf7a', '#eda100', '#e87ba4', '#008300', '#6250d6', '#e34948']
INK, INK2, MUTED, SURFACE = '#0b0b0b', '#52514e', '#9a9893', '#fcfcfb'


# ----------------------------------------------------------------------------- I/O
def _open(p):
    return gzip.open(p, 'rt') if p.endswith('.gz') else open(p)



def _ff(x):
    """float of a Fortran field; also the 3-digit exponent without E (1.17-111) written by list/ES formats"""
    x = x.strip()
    try:
        return float(x)
    except ValueError:
        import re
        return float(re.sub(r"(\d)([+-]\d{3})$", r"\1E\2", x))

def read_csv(run, name):
    for p in (os.path.join(run, name), os.path.join(run, name + '.gz')):
        if os.path.exists(p):
            with _open(p) as f:
                rows = list(csv.DictReader(f))
            return {k.strip(): np.array([_ff(r[k]) if r[k].strip() not in ('', 'NaN') else np.nan for r in rows])
                    for k in rows[0]} if rows else {}
    return None


def read_meta(run):
    txt = open(os.path.join(run, 'run_metadata.txt')).read()
    get = lambda k: float(re.search(r'\b' + k + r'=\s*([-+0-9.Ee]+)', txt).group(1))
    m = re.search(r'Lr,CA,Cg,Gl,Gg,omega_P,omega_rho,omega_u:\s*(\S+)\s+(\S+)', txt)
    return dict(Lp=get('LP'), beta=math.radians(get('BETA_DEG')), D=get('D'), Lr=float(m.group(1)), CA=float(m.group(2)),
                nodes=int(get('NODES')))


def area(meta):
    return math.pi * meta['D'] ** 2 / 4


# ----------------------------------------------------------------------------- events
def events(run, meta):
    jt = read_csv(run, 'junction_transmission.csv')
    mon = read_csv(run, 'monitor.csv')
    ev = []
    t, cfg, gg = jt['time_s'], jt['configuration'], jt['Gg_star_kg_m2_s']
    sealed = False
    for i in range(1, len(t)):
        if not sealed and cfg[i] == 7 and cfg[i - 1] == 4:
            j = i - 1
            est = None
            if j >= 1 and gg[j - 1] > gg[j] > 0:
                est = t[j] + gg[j] * (t[j] - t[j - 1]) / (gg[j - 1] - gg[j])
                est = min(max(est, t[j]), t[i])
            ev.append(dict(event='SEAL', t_step_s=float(t[i]), t_last_H4_s=float(t[j]), t_refined_estimate_s=est))
            sealed = True
        elif sealed and cfg[i] == 4 and cfg[i - 1] == 7:
            ev.append(dict(event='PEN', t_step_s=float(t[i]), t_last_H4_s=None, t_refined_estimate_s=None))
            sealed = False
            tp = t[i]
            tm, ao = mon['time_s'], mon['alpha_out']
            k = next((k for k in range(1, len(tm)) if tm[k] > tp and ao[k - 1] < 0.05 <= ao[k]), None)
            if k is not None:
                ev.append(dict(event='BLOW', t_step_s=float(tm[k]), t_last_H4_s=None, t_refined_estimate_s=None))
    ev.sort(key=lambda e: e['t_step_s'])
    return ev


def status(run):
    p = os.path.join(run, 'run_status.txt')
    d = {}
    if os.path.exists(p):
        for line in open(p):
            if '=' in line:
                k, v = line.split('=', 1); d[k.strip()] = v.strip()
    return d


# ----------------------------------------------------------------------------- A: series
def series(run, meta):
    mon = read_csv(run, 'monitor.csv')
    jt = read_csv(run, 'junction_transmission.csv')
    A = area(meta)
    return dict(
        t=mon['time_s'], p_in=mon['p_in_Pa'] / 1e3, p_base=mon['p_riser_base_Pa'] / 1e3,
        a_out=mon['alpha_out'], Mg=mon['Mg_kg'], Ml=mon['Ml_kg'],
        tj=jt['time_s'], Gg=jt['Gg_star_kg_m2_s'], Gl=jt['Gl_star_kg_m2_s'], cfg=jt['configuration'], A=A)


PANELS = [('p_in', 'p_in (kPa)', 't'), ('p_base', 'p at riser base (kPa)', 't'), ('Gg', 'G_g* junction (kg m-2 s-1)', 'tj'),
          ('Gl', 'G_l* junction (kg m-2 s-1)', 'tj'), ('a_out', 'alpha_g at outlet (-)', 't'), ('Mg', 'M_g (kg)', 't'),
          ('Ml', 'M_l (kg)', 't'), ('cfg', 'junction configuration (4 = H4, 7 = H7)', 'tj')]


def chart_panels_pyvista(outdir, data):
    import pyvista as pv
    pv.OFF_SCREEN = True
    pl = pv.Plotter(off_screen=True, shape=(4, 2), window_size=(1600, 1700), border=False)
    for n, (key, ylab, tk) in enumerate(PANELS):
        pl.subplot(n // 2, n % 2)
        ch = pv.Chart2D()
        for (lab, d, ev, col, rng) in data:
            x, y = d[tk], d[key]
            ok = np.isfinite(x) & np.isfinite(y)
            ch.line(x[ok], y[ok], color=col, width=2.0, label=f'{lab} ({rng})')
        ymin = np.nanmin([np.nanmin(d[key]) for _, d, *_ in data]); ymax = np.nanmax([np.nanmax(d[key]) for _, d, *_ in data])
        for (lab, d, ev, col, rng) in data:
            for e in ev:
                ch.line([e['t_step_s']] * 2, [ymin, ymax], color=col, width=1.0, style='--')
        ch.x_label = 't (s)'; ch.y_label = ylab; ch.title = ylab
        ch.legend_visible = (n == 0)
        pl.add_chart(ch)
    pl.screenshot(os.path.join(outdir, 'timeseries_pyvista.png'))
    pl.close()


def chart_panels_mpl(outdir, data, title):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    fig, axs = plt.subplots(4, 2, figsize=(14, 13), sharex=True)
    for n, (key, ylab, tk) in enumerate(PANELS):
        ax = axs[n // 2][n % 2]
        for (lab, d, ev, col, rng) in data:
            x, y = d[tk], d[key]
            ax.plot(x, y, color=col, lw=1.6, label=f'{lab} ({rng})', drawstyle='steps-post' if key == 'cfg' else 'default')
            for e in ev:
                ax.axvline(e['t_step_s'], color=col, lw=0.8, ls='--', alpha=0.7)
                if n == 0:
                    ax.text(e['t_step_s'], 1.0, e['event'], color=INK2, fontsize=7, rotation=90, va='top', ha='right',
                            transform=ax.get_xaxis_transform())
        ax.set_ylabel(ylab, color=INK, fontsize=9); ax.grid(color='#e6e5e1', lw=0.6); ax.tick_params(colors=INK2, labelsize=8)
        for s in ('top', 'right'):
            ax.spines[s].set_visible(False)
    for ax in axs[-1]:
        ax.set_xlabel('t (s)', color=INK)
    axs[0][0].legend(fontsize=8, frameon=False)
    fig.suptitle(title + '\ndashed: events SEAL/PEN/BLOW at accepted-step resolution (junction_transmission.csv)', fontsize=10, color=INK)
    fig.tight_layout(); fig.savefig(os.path.join(outdir, 'timeseries_matplotlib.png'), dpi=120); plt.close(fig)


# ----------------------------------------------------------------------------- B: 3-D
VEX = 2.0   # vertical exaggeration of the DRAWING only (stated on screen)


def centreline(meta, s):
    """Physical arc length s (m) from the inlet -> (x, y, VEX*z); junction at the origin."""
    Lp, b, CA = meta['Lp'], meta['beta'], meta['CA']
    s = np.asarray(s, float)
    x = np.where(s <= Lp, -(Lp - s) * math.cos(b), CA * np.arcsinh(np.maximum(s - Lp, 0) / CA))
    z = np.where(s <= Lp, (Lp - s) * math.sin(b), CA * (np.cosh(x / CA) - 1))
    return np.c_[x, np.zeros_like(x), VEX * z]


def snapshots(run):
    f = read_csv(run, 'fields.csv')
    times = np.unique(f['time_s'])
    out = []
    for t in times:
        idx = np.nonzero(f['time_s'] == t)[0]
        n = len(idx)
        # finalization may write the last snapshot twice: keep the last complete mesh
        out.append((float(t), {k: v[idx] for k, v in f.items()}))
    return out


def faces_from_centres(sc):
    f = np.empty(len(sc) + 1)
    f[1:-1] = 0.5 * (sc[1:] + sc[:-1])
    f[0] = sc[0] - (f[1] - sc[0]); f[-1] = sc[-1] + (sc[-1] - f[-2])
    return f


def render_3d(outdir, lab, run, var='alpha', interactive=False, n_snap_png=8):
    import pyvista as pv
    meta = read_meta(run)
    snaps = snapshots(run)
    ncell = 2 * meta['nodes']
    snaps = [(t, d) for t, d in snaps if len(d['s_m']) >= ncell]
    snaps = [(t, {k: v[-ncell:] for k, v in d.items()}) for t, d in snaps]
    jt = read_csv(run, 'junction_transmission.csv')
    mon = read_csv(run, 'monitor.csv')
    ev = events(run, meta)
    sc = snaps[0][1]['s_m']
    pts = centreline(meta, faces_from_centres(sc))
    line = pv.lines_from_points(pts)
    scal = {'alpha': ('alpha', 'alpha_g (-)', (0.0, 1.0), 'Blues_r'),
            'p': ('p_Pa', 'p (kPa)', None, 'Oranges')}[var]
    if var == 'p':
        allp = np.concatenate([d['p_Pa'] for _, d in snaps]) / 1e3
        clim = (float(allp.min()), float(allp.max()))
    else:
        clim = scal[2]
    jpt = centreline(meta, [meta['Lp']])[0]; top = centreline(meta, [meta['Lp'] + meta['Lr']])[0]
    R = 0.35
    def cfg_at(t):
        k = np.searchsorted(jt['time_s'], t, side='right') - 1
        return int(jt['configuration'][k]) if k >= 0 else 4
    def front(d):
        np_ = meta['nodes']; hold = d['holdup_liquid'][:np_]
        k = np_ - 1
        if hold[k] < 0.95:
            return None
        while k > 0 and hold[k - 1] >= 0.95:
            k -= 1
        return float(d['s_m'][k])
    def build(p, t, d):
        p.clear()
        vals = d[scal[0]] / (1e3 if var == 'p' else 1.0)
        m = line.copy(); m.cell_data[scal[1]] = vals
        p.add_mesh(m.tube(radius=R, n_sides=24), scalars=scal[1], cmap=scal[3], clim=clim, preference='cell',
                   scalar_bar_args=dict(title=scal[1], color=INK, n_labels=5, fmt='%.2f' if var == 'alpha' else '%.1f',
                                        vertical=True, position_x=0.9, position_y=0.15, height=0.7, width=0.04))
        c = cfg_at(t)
        p.add_mesh(pv.Sphere(radius=0.75, center=jpt), color='#e34948' if c == 7 else '#52514e')
        p.add_point_labels(np.array([jpt + [-2.5, 0, 2.0], jpt + [1.5, 0, -2.2], top + [0, 0, 0.8],
                                     centreline(meta, [0.0])[0] + [0, 0, 1.5]]),
                           ['junction pipe/riser', 'riser base', 'riser top (separator)', 'pipe inlet'],
                           font_size=12, text_color=INK, shape=None, always_visible=True, point_size=1)
        fs = front(d)
        if fs is not None and fs < meta['Lp'] - 1e-9:
            fp = centreline(meta, [fs])[0]
            p.add_mesh(pv.Disc(center=fp, normal=(1, 0, 0), inner=0, outer=0.9), color='#eda100')
            p.add_point_labels([fp + [0, 0, 1.2]], ['liquid front'], font_size=11, text_color=INK, shape=None, point_size=1)
        k = np.searchsorted(mon['time_s'], t, side='right') - 1
        pb = mon['p_riser_base_Pa'][max(k, 0)] / 1e3
        past = [e for e in ev if e['t_step_s'] <= t + 1e-9]
        lastev = past[-1]['event'] if past else '-'
        p.add_text(f"{lab}   t = {t:7.2f} s  (computed snapshot)\njunction: {'H7 liquid bridge (SEAL)' if c == 7 else 'H4 gas passes'}"
                   f"   p_base = {pb:7.2f} kPa   last event: {lastev}\n1-D model drawn on its centreline; tube radius "
                   f"exaggerated ({R} m vs D = {meta['D'] * 1e3:.1f} mm); vertical scale x{VEX:g}; colour = cell value "
                   f"(piecewise constant, no interpolation)",
                   position='upper_left', font_size=10, color=INK)
        p.view_xz(); p.camera.elevation = 12; p.camera.azimuth = -8
        p.reset_camera(); p.camera.zoom(1.25)
    os.makedirs(outdir, exist_ok=True)
    if interactive:
        p = pv.Plotter(window_size=(1500, 800)); p.set_background(SURFACE)
        ts = [t for t, _ in snaps]
        def cb(v):
            i = int(np.argmin(np.abs(np.array(ts) - v))); build(p, ts[i], snaps[i][1])
        build(p, *snaps[0])
        p.add_slider_widget(cb, [ts[0], ts[-1]], value=ts[0], title='t (s)')
        p.show(); return ev
    p = pv.Plotter(off_screen=True, window_size=(1500, 800)); p.set_background(SURFACE)
    gif = os.path.join(outdir, f'ss1_3d_{lab}_{var}.gif')
    p.open_gif(gif, fps=8)
    for t, d in snaps:
        build(p, t, d); p.write_frame()
    p.close()
    # MP4 (optional): imageio-ffmpeg
    mp4 = None
    try:
        import imageio.v2 as iio
        import imageio_ffmpeg  # noqa: F401
        frames = iio.mimread(gif, memtest=False)
        mp4 = os.path.join(outdir, f'ss1_3d_{lab}_{var}.mp4')
        iio.mimsave(mp4, [f[..., :3] for f in frames], fps=8, codec='libx264', macro_block_size=16)
    except Exception as exc:  # documented limitation, not hidden
        mp4 = 'NOT_WRITTEN: %s' % exc
    # representative PNGs: first, events, last, evenly spaced
    ts = np.array([t for t, _ in snaps])
    want = [ts[0], ts[-1]] + [e['t_step_s'] for e in ev] + list(np.linspace(ts[0], ts[-1], n_snap_png))
    chosen = sorted(set(int(np.argmin(np.abs(ts - w))) for w in want))
    for i in chosen:
        p = pv.Plotter(off_screen=True, window_size=(1500, 800)); p.set_background(SURFACE)
        build(p, *snaps[i]); p.screenshot(os.path.join(outdir, f'ss1_3d_{lab}_{var}_t{ts[i]:07.2f}.png')); p.close()
    return dict(gif=gif, mp4=mp4, snapshots=len(snaps), t_first=float(ts[0]), t_last=float(ts[-1]), pngs=len(chosen))


# ----------------------------------------------------------------------------- D: space-time
def spacetime(outdir, lab, run):
    """p(s,t) and alpha_g(s,t) on the (s, t) plane from the computed snapshots only (fields.csv);
    rows = snapshot times, columns = cell centres. PyVista: a flat StructuredGrid coloured by the
    cell values (no interpolation in t: one band per snapshot); Matplotlib replica with the
    junction (s = Lp) and the events. The last valid snapshot is marked."""
    import pyvista as pv
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    meta = read_meta(run)
    ncell = 2 * meta['nodes']
    snaps = [(t, d) for t, d in snapshots(run) if len(d['s_m']) >= ncell]
    snaps = [(t, {k: v[-ncell:] for k, v in d.items()}) for t, d in snaps]
    ts = np.array([t for t, _ in snaps]); sc = snaps[0][1]['s_m']; sf = faces_from_centres(sc)
    tf = np.concatenate([[ts[0]], 0.5 * (ts[1:] + ts[:-1]), [ts[-1]]])
    P = np.array([d['p_Pa'] for _, d in snaps]) / 1e3
    A = np.array([d['alpha'] for _, d in snaps])
    ev = events(run, meta)
    out = {}
    for name, M, unit, cmap in (('p', P, 'p (kPa)', 'Oranges'), ('alpha', A, 'alpha_g (-)', 'Blues_r')):
        fig, ax = plt.subplots(figsize=(11, 6))
        pc = ax.pcolormesh(sf, tf, M, cmap=cmap, shading='flat')
        cb = fig.colorbar(pc, ax=ax); cb.set_label(unit)
        ax.axvline(meta['Lp'], color=INK, lw=1.0, ls='--'); ax.text(meta['Lp'], tf[-1], ' junction', va='top', fontsize=8)
        for e in ev:
            ax.axhline(e['t_step_s'], color=INK2, lw=0.8, ls=':')
            ax.text(sf[0], e['t_step_s'], ' ' + e['event'], va='bottom', fontsize=8, color=INK2)
        ax.axhline(ts[-1], color='#e34948', lw=1.0)
        ax.text(sf[-1], ts[-1], 'last snapshot %.2f s ' % ts[-1], ha='right', va='bottom', fontsize=8, color='#e34948')
        ax.set_xlabel('s (m), pipe 0-%.1f m | riser %.1f-%.1f m' % (meta['Lp'], meta['Lp'], meta['Lp'] + meta['Lr']))
        ax.set_ylabel('t (s)')
        ax.set_title('%s: %s(s,t), computed snapshots (fields.csv), piecewise constant per cell' % (lab, unit))
        fig.tight_layout(); f1 = os.path.join(outdir, 'spacetime_%s_%s_mpl.png' % (lab, name)); fig.savefig(f1, dpi=130); plt.close(fig)
        # PyVista: (s, t) plane, t scaled for aspect, coloured by cell value
        tscale = (sf[-1] - sf[0]) / max(tf[-1] - tf[0], 1e-9) * 0.6
        X, Y = np.meshgrid(sf, (tf - tf[0]) * tscale)
        grid = pv.StructuredGrid(X, Y, np.zeros_like(X))
        # StructuredGrid from 2-D arrays stores points in Fortran order (first index fastest)
        grid.cell_data[unit] = M.ravel(order='F')
        p = pv.Plotter(off_screen=True, window_size=(1400, 800)); p.set_background(SURFACE)
        p.add_mesh(grid, scalars=unit, cmap=cmap, preference='cell',
                   scalar_bar_args=dict(title=unit, color=INK, vertical=True, position_x=0.9, position_y=0.15, height=0.7))
        p.add_mesh(pv.Line((meta['Lp'], 0, 0.01), (meta['Lp'], Y.max(), 0.01)), color=INK, line_width=2)
        for e in ev:
            y = (e['t_step_s'] - tf[0]) * tscale
            p.add_mesh(pv.Line((sf[0], y, 0.01), (sf[-1], y, 0.01)), color=INK2, line_width=1)
            p.add_point_labels([(sf[0], y, 0.02)], [e['event'] + ' %.2f s' % e['t_step_s']], font_size=10, text_color=INK,
                               shape=None, point_size=1)
        p.add_text('%s: %s(s,t) -- x: s (m); y: t (0-%.1f s, scaled); junction at s = %.1f m; computed snapshots only'
                   % (lab, unit, ts[-1], meta['Lp']), font_size=10, color=INK)
        p.view_xy(); p.reset_camera()
        f2 = os.path.join(outdir, 'spacetime_%s_%s_pyvista.png' % (lab, name)); p.screenshot(f2); p.close()
        out[name] = [f1, f2]
    return dict(files=out, snapshots=len(ts), t_last=float(ts[-1]))


# ----------------------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('outdir'); ap.add_argument('--series', nargs='*', default=[]); ap.add_argument('--anim', nargs='*', default=[])
    ap.add_argument('--var', default='alpha', choices=['alpha', 'p']); ap.add_argument('--interactive', action='store_true')
    ap.add_argument('--title', default='SS1, T1 + LIQUID_BRIDGE + CHEXAL_1992, physical seed 250 Pa')
    ap.add_argument('--spacetime', nargs='*', default=[])
    a = ap.parse_args()
    os.makedirs(a.outdir, exist_ok=True)
    data, allev = [], {}
    for n, arg in enumerate(a.series):
        lab, run = arg.split('=', 1)
        meta = read_meta(run); d = series(run, meta); ev = events(run, meta); st = status(run)
        rng = f"0-{d['t'][-1]:.1f} s, {st.get('termination_reason', 'running')}"
        data.append((lab, d, ev, PALETTE[n], rng))
        allev[lab] = dict(run=run, interval_s=[float(d['t'][0]), float(d['t'][-1])],
                          termination=st.get('termination_reason'), events=ev)
    if data:
        chart_panels_pyvista(a.outdir, data)
        chart_panels_mpl(a.outdir, data, a.title)
    anim = {}
    for arg in a.anim:
        lab, run = arg.split('=', 1)
        anim[lab] = render_3d(a.outdir, lab, run, a.var, a.interactive)
    st = {}
    for arg in a.spacetime:
        lab, run = arg.split('=', 1)
        st[lab] = spacetime(a.outdir, lab, run)
    json.dump(dict(series=allev, animations=anim, spacetime=st), open(os.path.join(a.outdir, 'events.json'), 'w'), indent=1)
    with open(os.path.join(a.outdir, 'events.csv'), 'w') as f:
        f.write('label,event,t_step_s,t_last_H4_s,t_refined_estimate_s\n')
        for lab, v in allev.items():
            for e in v['events']:
                f.write(f"{lab},{e['event']},{e['t_step_s']},{e['t_last_H4_s']},{e['t_refined_estimate_s']}\n")
    print(json.dumps(dict(series={k: v['events'] for k, v in allev.items()}, animations=anim), indent=1))


if __name__ == '__main__':
    main()
