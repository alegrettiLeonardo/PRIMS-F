#!/bin/bash
# Round 20 (P1.4): audit of the variable JF of Appendix C of Nemoto (2008).
# usage (from validation/reference/nemoto2008): tests/jf_audit.sh [OUT_DIR]
#  NEMOTO_PRINTED      the routine as printed: JL=JT-JG is computed, JF is read without being defined
#                      (not an argument, no COMMON, no DATA, no SAVE in the listing)
#  NEMOTO_INITIALIZED  JF=JT-JG (compilable/nemoto_closures.f, JFMODE=0)
#  PRINTED_ZERO        deterministic stand-in of the printed routine with JF=0 (JFMODE=1)
# The printed routine is compiled under several memory models; a result is a reference only when
# it does not depend on undefined behaviour.
set -u
cd "$(dirname "$0")/.."
out=${1:-results/jf_audit}; mkdir -p "$out" build
FC=${FC:-gfortran}
# as printed: undo CORR-2 only
awk '/^      JF=JT-JG$/{print "      JL=JT-JG"; next} /IF\(JFMODE.EQ.1\) JF=0.D0/{next} {print}' compilable/nemoto_closures.f > build/nemoto_closures_printed.f
grep -n "JL=JT-JG\|XJF=JF" build/nemoto_closures_printed.f | head -3 > "$out/printed_lines.txt"
{ echo "== compiler"; $FC --version | head -1
  echo "== warnings for the printed routine (-Wall -Wextra -Wuninitialized -O2)"
  $FC -std=legacy -O2 -Wall -Wextra -Wuninitialized -Wmaybe-uninitialized -c build/nemoto_closures_printed.f -o build/p_warn.o 2>&1 | grep -i -B2 -A3 "uninit\|JF" | head -30
} > "$out/compiler_report.txt" 2>&1
$FC -std=legacy -O0 -c compilable/nemoto_closures.f -o build/c_ref.o
$FC -O0 drivers/nemoto_figs.f90 build/c_ref.o -o build/figs_ref
build/figs_ref 2.0e5 0 > "$out/figs_initialized.csv"
build/figs_ref 2.0e5 1 > "$out/figs_printed_zero.csv"
echo "variant,flags,exit_status,rows,rows_with_nan,max_abs_diff_jg_vs_printed_zero_m_s,max_abs_diff_jg_vs_initialized_m_s" > "$out/jf_memory_models.csv"
i=0
for flags in "-O0" "-O2" "-O0 -finit-real=zero" "-O0 -finit-local-zero" "-O0 -fno-automatic" "-O2 -fno-automatic" "-O0 -finit-real=snan" "-O0 -finit-real=snan -ffpe-trap=invalid" "-O0 -finit-real=inf"; do
  i=$((i+1))
  $FC -std=legacy $flags -c build/nemoto_closures_printed.f -o build/p_$i.o 2>/dev/null
  $FC $flags drivers/nemoto_figs.f90 build/p_$i.o -o build/figs_p_$i 2>/dev/null
  build/figs_p_$i 2.0e5 0 > "$out/figs_printed_$i.csv" 2> "$out/figs_printed_$i.err"; rc=$?
  python3 - "$out/figs_printed_$i.csv" "$out/figs_printed_zero.csv" "$out/figs_initialized.csv" "$flags" $rc >> "$out/jf_memory_models.csv" <<'PY'
import csv, sys, math
def rd(p):
    try:
        return list(csv.DictReader(open(p)))
    except Exception:
        return []
a, z, c = rd(sys.argv[1]), rd(sys.argv[2]), rd(sys.argv[3])
def val(r):
    try:
        return float(r['jg_chexal_m_s'])
    except Exception:
        return float('nan')
nan = sum(1 for r in a if math.isnan(val(r)))
def md(b):
    d = [abs(val(x) - val(y)) for x, y in zip(a, b) if not math.isnan(val(x))]
    return max(d) if d and len(a) == len(b) else float('nan')
print('NEMOTO_PRINTED,"%s",%s,%d,%d,%.3e,%.3e' % (sys.argv[4], sys.argv[5], len(a), nan, md(z), md(c)))
PY
done
# sensitivity of the comparison with the printed figures to the two assumed inputs (pressure, surface tension)
echo "variant,pressure_Pa,sigma_N_m,rms_misfit_m_s,max_abs_misfit_m_s,points" > "$out/assumption_sensitivity.csv"
for m in 0 1; do for p in 1.0e5 1.5e5 2.0e5 3.0e5 5.0e5; do for sg in 0.060 0.0728 0.080; do
  build/figs_ref $p $m $sg > build/sens.csv
  python3 - build/sens.csv $m $p $sg >> "$out/assumption_sensitivity.csv" <<'PY'
import csv, sys, math
d = {(int(r['figure']), float(r['j_m_s'])): r for r in csv.DictReader(open(sys.argv[1]))}
s = 0.0; n = 0; mx = 0.0
for p in csv.DictReader(open('digitized/figures_6_11_points.csv')):
    if 'chexal' not in p['curve']:
        continue
    e = float(d[(int(p['figure']), float(p['j_m_s']))][p['curve'] + '_m_s']) - float(p['value_m_s'])
    s += e * e; n += 1; mx = max(mx, abs(e))
print('%s,%s,%s,%.4f,%.4f,%d' % ('PRINTED_ZERO' if sys.argv[2] == '1' else 'NEMOTO_INITIALIZED', sys.argv[3], sys.argv[4], math.sqrt(s / n), mx, n))
PY
done; done; done
cat "$out/jf_memory_models.csv"
python3 - "$out/assumption_sensitivity.csv" <<'PY'
import csv, sys
r = list(csv.DictReader(open(sys.argv[1])))
for v in ('PRINTED_ZERO', 'NEMOTO_INITIALIZED'):
    x = [float(q['rms_misfit_m_s']) for q in r if q['variant'] == v]
    b = min((float(q['rms_misfit_m_s']), q['pressure_Pa'], q['sigma_N_m']) for q in r if q['variant'] == v)
    print('%s: rms misfit over 15 (p, sigma) pairs from %.3f to %.3f m/s; best %.3f at p=%s sigma=%s' % (v, min(x), max(x), b[0], b[1], b[2]))
PY
