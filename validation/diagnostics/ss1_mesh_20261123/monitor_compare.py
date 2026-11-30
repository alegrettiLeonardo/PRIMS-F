#!/usr/bin/env python3
"""Compare SS1 monitor histories of several runs at the same physical times.

Usage: monitor_compare.py OUT.json LABEL=RUN_DIR_OR_MONITOR [LABEL=...]

Reads monitor.csv(.gz). Reports, per run: t=0 inventories and fluxes, the
history of the gas mass flow at the riser base (local minima, first zero),
liquid/gas inventories and inlet pressure interpolated at common times.
No values are fitted or altered; times are those of the monitor samples.
"""
import csv, gzip, json, math, os, sys


def load(path):
    if os.path.isdir(path):
        for name in ("monitor.csv", "monitor.csv.gz"):
            if os.path.exists(os.path.join(path, name)):
                path = os.path.join(path, name)
                break
    op = gzip.open if path.endswith(".gz") else open
    with op(path, "rt") as fh:
        rows = list(csv.DictReader(fh))
    cols = {k: [float(r[k]) for r in rows] for k in rows[0]}
    return path, cols


def interp(t, ts, ys):
    if t < ts[0] or t > ts[-1]:
        return None
    lo, hi = 0, len(ts) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if ts[mid] <= t:
            lo = mid
        else:
            hi = mid
    if ts[hi] == ts[lo]:
        return ys[lo]
    w = (t - ts[lo]) / (ts[hi] - ts[lo])
    return ys[lo] * (1 - w) + ys[hi] * w


def local_minima(ts, ys, t_from=5.0):
    out = []
    for i in range(1, len(ys) - 1):
        if ts[i] >= t_from and ys[i] <= ys[i - 1] and ys[i] < ys[i + 1]:
            out.append((ts[i], ys[i]))
    return out


def main():
    out = sys.argv[1]
    runs = {}
    for arg in sys.argv[2:]:
        lab, p = arg.split("=", 1)
        runs[lab] = load(p)
    times = [0, 5, 10, 20, 30, 40, 45, 50, 52, 53, 55, 60, 70, 80, 90, 94, 95, 96, 97]
    keys0 = ["p_in_Pa", "Ml_kg", "Mg_kg", "Ml_pipe_kg", "Mg_pipe_kg", "Ml_riser_kg", "Mg_riser_kg",
             "mdot_l_in_kg_s", "mdot_g_in_kg_s", "mdot_l_base_kg_s", "mdot_g_base_kg_s",
             "mdot_l_out_kg_s", "mdot_g_out_kg_s", "alpha_pipe_end", "alpha_riser_base",
             "p_junction_Pa", "holdup_liquid_base"]
    res = {"runs": {}, "at_times": {}}
    for lab, (path, c) in runs.items():
        t = c["time_s"]
        gb = c["mdot_g_base_kg_s"]
        first_zero = next((t[i] for i in range(1, len(t)) if gb[i] <= 0.0 and gb[i - 1] > 0.0), None)
        mins = local_minima(t, gb)
        deep = sorted(mins, key=lambda x: x[1])[:6]
        res["runs"][lab] = {
            "monitor": path,
            "t_end_s": t[-1],
            "n_samples": len(t),
            "t0": {k: c[k][0] for k in keys0 if k in c},
            "first_mdot_g_base_le_0_s": first_zero,
            "deepest_local_minima_mdot_g_base": deep,
            "min_mdot_g_base_before_60s": min(g for tt, g in zip(t, gb) if 1.0 <= tt <= 60.0),
            "t_of_min_before_60s": min(((g, tt) for tt, g in zip(t, gb) if 1.0 <= tt <= 60.0))[1],
            "max_balance_l_over_M0": max(abs(x) for x in c["balance_l_kg"]) / c["Ml_kg"][0],
            "max_balance_g_over_M0": max(abs(x) for x in c["balance_g_kg"]) / c["Mg_kg"][0],
        }
    for tt in times:
        row = {}
        for lab, (path, c) in runs.items():
            ts = c["time_s"]
            row[lab] = {k: interp(tt, ts, c[k]) for k in
                        ("p_in_Pa", "Ml_kg", "Mg_kg", "Ml_riser_kg", "Mg_pipe_kg", "mdot_g_base_kg_s",
                         "mdot_l_base_kg_s", "alpha_pipe_end", "holdup_liquid_base")}
        res["at_times"][str(tt)] = row
    with open(out, "w") as fh:
        json.dump(res, fh, indent=1)
    # compact text summary
    labs = list(runs)
    print("label            t_end   first_zero  min_gb(1-60s) @t   Ml0       Mg0      gb0/gin0")
    for lab in labs:
        r = res["runs"][lab]
        t0 = r["t0"]
        print(f"{lab:15s} {r['t_end_s']:7.2f} {str(r['first_mdot_g_base_le_0_s'])[:8]:>10s} "
              f"{r['min_mdot_g_base_before_60s']:11.3e} {r['t_of_min_before_60s']:6.1f} "
              f"{t0['Ml_kg']:9.5f} {t0['Mg_kg']:9.6f} {t0['mdot_g_base_kg_s']/t0['mdot_g_in_kg_s']:7.4f}")
    for lab in labs:
        print(lab, "deepest minima:", ", ".join(f"{a:.1f}s:{b:.2e}" for a, b in res["runs"][lab]["deepest_local_minima_mdot_g_base"]))
    print("\n t    " + "  ".join(f"{l+':p_in':>14s} {l+':Ml':>9s} {l+':gb':>9s}" for l in labs))
    for tt in times:
        row = res["at_times"][str(tt)]
        s = f"{tt:5.0f} "
        for l in labs:
            v = row[l]
            if v["p_in_Pa"] is None:
                s += f"{'-':>14s} {'-':>9s} {'-':>9s}  "
            else:
                s += f"{v['p_in_Pa']:14.1f} {v['Ml_kg']:9.4f} {v['mdot_g_base_kg_s']:9.2e}  "
        print(s)


if __name__ == "__main__":
    main()
