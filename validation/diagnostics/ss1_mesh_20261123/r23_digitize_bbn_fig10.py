"""Round 23 (P3.2): digitization of Balino, Burr & Nemoto (2010), Fig. 10 (SS1, case 2 of Table 3): experimental
inlet standard volumetric flow rates Q_l0, Q_g0 (L/s) and pressures P_b (riser base), P_s (separator) (bar abs),
1200-1500 s, from the raster image embedded in the PDF (no vector data exists).

Method (reproducible, no hand tracing):
 - axis frames: the long dark horizontal and vertical lines of each panel; the frame corners carry the tick
   values printed on the figure (1200 and 1500 s; 0 and 1.5 L/s; 1.5 and 3.5 bar), checked against the inner
   grid lines (50 s, 0.5 L/s, 0.5 bar);
 - curve pixels by colour: blue (R<120, B>150) and red (R>120, G<90, B<90); black text and grey grid are excluded;
 - per pixel column, the median row of the curve pixels (the line is 3-6 px thick); uncertainty = half the
   vertical extent of the curve pixels in that column + 1 px of axis calibration, converted to the units;
 - columns without curve pixels (covered by labels) are left empty (no interpolation).
Output: CSV per series (t_s, value, uncertainty), a JSON summary (means, extremes, peak-to-peak, period by
autocorrelation and by FFT of P_b) and an overlay PNG for visual control.

usage: r23_digitize_bbn_fig10.py IMAGE.png OUT_DIR
"""
import json, os, sys
import numpy as np
from PIL import Image


def frame(gray, x0, x1):
    """frame of the panel between columns x0 and x1: rows/cols where dark pixels form long lines"""
    sub = gray[:, x0:x1] < 90
    rows = np.where(sub.mean(axis=1) > 0.7)[0]
    cols = np.where((gray[:, x0:x1] < 90).mean(axis=0) > 0.6)[0] + x0
    return rows.min(), rows.max(), cols.min(), cols.max()


def grid(gray, top, bot, left, right):
    """inner grid lines (darker than background, spanning most of the frame)"""
    inner = gray[top + 3:bot - 2, left + 3:right - 2]
    hl = np.where((inner < 200).mean(axis=1) > 0.55)[0] + top + 3
    vl = np.where((inner < 200).mean(axis=0) > 0.55)[0] + left + 3
    def merge(a):
        out = []
        for v in a:
            if out and v - out[-1][-1] <= 2:
                out[-1].append(v)
            else:
                out.append([v])
        return [float(np.mean(g)) for g in out]
    return merge(hl), merge(vl)


def trace(img, mask, top, bot, left, right, t0, t1, y0, y1):
    rows = []
    for c in range(left + 2, right - 1):
        r = np.where(mask[top + 2:bot - 1, c])[0] + top + 2
        if r.size == 0:
            continue
        rm = float(np.median(r)); half = 0.5 * (r.max() - r.min()) + 1.0
        t = t0 + (c - left) / (right - left) * (t1 - t0)
        v = y0 + (bot - rm) / (bot - top) * (y1 - y0)
        dv = half / (bot - top) * (y1 - y0)
        rows.append((t, v, dv))
    return np.array(rows)


def period(t, v):
    tt = np.arange(t[0], t[-1], 0.25); vv = np.interp(tt, t, v) - np.mean(v)
    ac = np.correlate(vv, vv, 'full')[len(vv) - 1:]; ac /= ac[0]
    lag = np.arange(len(ac)) * 0.25
    m = (lag > 40) & (lag < 150)
    i = np.argmax(ac[m]); p_ac = float(lag[m][i])
    f = np.fft.rfftfreq(len(vv), 0.25); A = np.abs(np.fft.rfft(vv * np.hanning(len(vv))))
    k = np.argmax(A[1:]) + 1
    return p_ac, float(1 / f[k]), float(f[1])


def main():
    path, out = sys.argv[1:3]
    os.makedirs(out, exist_ok=True)
    img = np.asarray(Image.open(path).convert('RGB')).astype(int)
    R, G, B = img[..., 0], img[..., 1], img[..., 2]
    gray = (R + G + B) / 3
    W = img.shape[1]
    blue = (R < 120) & (B > 150)
    red = (R > 120) & (G < 90) & (B < 90)
    panels = {'a': (0, W // 2, (0.0, 1.5), {'blue': 'Q_l0_L_s', 'red': 'Q_g0_L_s'}),
              'b': (W // 2, W, (1.5, 3.5), {'blue': 'P_b_bar', 'red': 'P_s_bar'})}
    summ = {'source': 'Balino, Burr & Nemoto (2010), Int. J. Multiphase Flow 36, 643-660, Fig. 10 (p. 654), raster ' + os.path.basename(path),
            'method': __doc__.split('Output')[0].strip(), 'series': {}}
    over = img.copy().astype(np.uint8)
    for pn, (x0, x1, (y0, y1), cols) in panels.items():
        top, bot, left, right = frame(gray, x0, x1)
        hl, vl = grid(gray, top, bot, left, right)
        # calibration check: grid lines must be equally spaced between the frame lines
        dx = (right - left) / 6.0; dy = (bot - top) / (3 if pn == 'a' else 4)
        exp_v = [left + k * dx for k in range(1, 6)]; exp_h = [top + k * dy for k in range(1, 3 if pn == 'a' else 4)]
        cal = {'frame_px': [int(top), int(bot), int(left), int(right)], 'vertical_grid_px': vl, 'horizontal_grid_px': hl,
               'max_grid_deviation_px': float(max([min(abs(v - e) for v in vl) for e in exp_v] + [min(abs(h - e) for h in hl) for e in exp_h]))}
        for colname, name in cols.items():
            tr = trace(img, blue if colname == 'blue' else red, top, bot, left, right, 1200.0, 1500.0, y0, y1)
            np.savetxt(os.path.join(out, 'bbn2010_fig10_%s.csv' % name), tr, delimiter=',', header='t_s,value,uncertainty', comments='', fmt='%.4f')
            t, v, dv = tr[:, 0], tr[:, 1], tr[:, 2]
            s = {'panel': pn, 'points': int(len(t)), 'coverage_fraction': float(len(t) / (right - left - 3)), 'mean': float(np.mean(v)),
                 'min': float(np.min(v)), 'max': float(np.max(v)), 'peak_to_peak': float(np.max(v) - np.min(v)),
                 'median_uncertainty': float(np.median(dv)), 'calibration': cal}
            if name == 'P_b_bar':
                pa, pf, df = period(t, v)
                s.update({'period_autocorrelation_s': pa, 'period_fft_s': pf, 'fft_resolution_Hz': df, 'period_published_fft_s': 85.6,
                          'mean_of_cycle_minima': None})
                # cycle minima (local minima separated by > 40 s)
                order = np.argsort(v); mins = []
                for i in order:
                    if all(abs(t[i] - t[j]) > 40 for j in mins):
                        mins.append(i)
                    if len(mins) == 4:
                        break
                s['cycle_minima_t_s'] = sorted(float(t[i]) for i in mins)
                s['cycle_minima_bar'] = [float(v[i]) for i in sorted(mins, key=lambda i: t[i])]
            summ['series'][name] = s
            for (ti, vi, _) in tr:
                c = int(round(left + (ti - 1200.0) / 300.0 * (right - left))); r = int(round(bot - (vi - y0) / (y1 - y0) * (bot - top)))
                over[max(r - 1, 0):r + 2, c] = (0, 200, 0)
    Image.fromarray(over).save(os.path.join(out, 'bbn2010_fig10_digitized_overlay.png'))
    json.dump(summ, open(os.path.join(out, 'bbn2010_fig10.json'), 'w'), indent=1)
    for k, s in summ['series'].items():
        print('%-9s n=%4d cov=%.2f mean=%.4f min=%.4f max=%.4f p2p=%.4f unc=%.4f gridDev=%.1fpx %s' % (
            k, s['points'], s['coverage_fraction'], s['mean'], s['min'], s['max'], s['peak_to_peak'], s['median_uncertainty'],
            s['calibration']['max_grid_deviation_px'], ('T_ac=%.1f T_fft=%.1f minima=%s' % (s['period_autocorrelation_s'], s['period_fft_s'],
            ['%.0f:%.3f' % (a, b) for a, b in zip(s['cycle_minima_t_s'], s['cycle_minima_bar'])])) if 'period_fft_s' in s else ''))


main()
