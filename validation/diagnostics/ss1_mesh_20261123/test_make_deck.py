#!/usr/bin/env python3
"""Round 11 P0.1: derivation tests for make_deck.py and, when a solver binary is available
(PRIMS_BIN or bin/prims_f), the parameters the SOLVER actually reads (PRIMS_PARSE_ONLY_OUT)
and the out_dir overwrite refusal (PRIMS_REFUSE_EXISTING_OUT=1).

Run: python3 -m unittest validation/diagnostics/ss1_mesh_20261123/test_make_deck.py
"""
import os
import re
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_deck  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
BASE = os.path.join(ROOT, 'validation/diagnostics/t1_seal_jac_20261122/evidence/p13_convergence/'
                    'T95_dt0.125_j2/T95_dt0.125_j2.nml')
BIN = os.environ.get('PRIMS_BIN', os.path.join(ROOT, 'bin/prims_f'))


def effective_namelist(path):
    """Scalar values of a gfortran 'write(u, nml=...)' dump, keys lower-case, strings unpadded."""
    out = {}
    for line in open(path):
        m = re.match(r'\s*([A-Za-z0-9_]+)=(.*?)\s*,?\s*$', line)
        if m:
            v = m.group(2).strip()
            if v.startswith('"'):
                v = v.strip('"').rstrip()
            out[m.group(1).lower()] = v
    return out


def run(cmd, **kw):
    return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, **kw)


class DeriveTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def derive(self, base, out, *kv, ok=True):
        r = run([sys.executable, os.path.join(HERE, 'make_deck.py'), base, out, *kv])
        self.assertEqual(r.returncode == 0, ok, r.stderr)
        return r

    def test_rederived_deck_body_wins_over_provenance_comment(self):
        a, b = os.path.join(self.d, 'a.nml'), os.path.join(self.d, 'b.nml')
        self.derive(BASE, a, "out_dir='/first'", "initial_u_file='/ic1.txt'", 'time_dim=130.0')
        self.derive(a, b, "out_dir='/second'", "initial_u_file='/ic2.txt'", 'time_dim=1.0')
        t = open(b).read()
        self.assertEqual(make_deck.body_values(t, 'out_dir')[-1], "'/second'")
        self.assertEqual(make_deck.body_values(t, 'initial_u_file')[-1], "'/ic2.txt'")
        self.assertEqual(make_deck.body_values(t, 'time_dim')[-1], '1.0')
        # the provenance comments keep the history and are not edited
        hdr = [l for l in t.split('\n') if l.startswith('! derived from')]
        self.assertEqual(len(hdr), 2)
        self.assertIn("out_dir='/second'", hdr[0])
        self.assertIn("out_dir='/first'", hdr[1])

    def test_absent_key_is_appended_and_duplicates_all_replaced(self):
        base = os.path.join(self.d, 'dup.nml')
        open(base, 'w').write("&PARAMS\n  nodes=51, time_dim=10.0,\n  time_dim=20.0\n/\n")
        out = os.path.join(self.d, 'o.nml')
        self.derive(base, out, 'time_dim=5.0', "newton_jacobian='ASSEMBLED'")
        t = open(out).read()
        self.assertEqual(make_deck.body_values(t, 'time_dim'), ['5.0', '5.0'])
        self.assertEqual(make_deck.body_values(t, 'newton_jacobian'), ["'ASSEMBLED'"])

    def test_first_generation_output_unchanged(self):
        # round-10 behaviour for decks derived from the base deck (all campaigns): one body
        # assignment per key, appended keys before '/'
        out = os.path.join(self.d, 'c.nml')
        self.derive(BASE, out, "regime='X'", "out_dir='/o'", 'nodes=101', "chexal_derivative='COMPLEX_STEP'")
        t = open(out).read()
        self.assertEqual(make_deck.verify(t, [('regime', "'X'"), ('out_dir', "'/o'"), ('nodes', '101'),
                                              ('chexal_derivative', "'COMPLEX_STEP'")]), [])

    def test_manifest(self):
        out, man = os.path.join(self.d, 'm.nml'), os.path.join(self.d, 'm.json')
        self.derive(BASE, out, "out_dir='/o'", '--manifest=' + man)
        import json
        j = json.load(open(man))
        self.assertEqual(j['effective_body']['out_dir'], "'/o'")
        self.assertEqual(j['files']['deck'][1], make_deck.sha256(out))


@unittest.skipUnless(os.access(BIN, os.X_OK), 'solver binary not built')
class SolverReadsTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def test_solver_reads_the_rederived_values(self):
        a, b = os.path.join(self.d, 'a.nml'), os.path.join(self.d, 'b.nml')
        run([sys.executable, os.path.join(HERE, 'make_deck.py'), BASE, a, "out_dir='%s/first'" % self.d, 'time_dim=130.0'])
        run([sys.executable, os.path.join(HERE, 'make_deck.py'), a, b, "out_dir='%s/second'" % self.d, 'time_dim=0.25'])
        eff = os.path.join(self.d, 'eff.nml')
        r = run([BIN, b], env=dict(os.environ, PRIMS_PARSE_ONLY_OUT=eff), cwd=self.d)
        self.assertTrue(os.path.exists(eff), r.stderr + r.stdout)
        e = effective_namelist(eff)
        self.assertEqual(e['out_dir'], '%s/second' % self.d)
        self.assertAlmostEqual(float(e['time_dim']), 0.25)
        self.assertFalse(os.path.exists('%s/second' % self.d), 'parse-only must not create out_dir')

    def test_refuse_existing_out_dir(self):
        o = os.path.join(self.d, 'run')
        os.makedirs(o)
        open(os.path.join(o, 'closure_contract.txt'), 'w').write('contract_version=1\n')
        deck = os.path.join(self.d, 'r.nml')
        run([sys.executable, os.path.join(HERE, 'make_deck.py'), BASE, deck, "out_dir='%s'" % o, 'time_dim=0.01'])
        r = run([BIN, deck], env=dict(os.environ, PRIMS_REFUSE_EXISTING_OUT='1'), cwd=self.d)
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual(open(os.path.join(o, 'closure_contract.txt')).read(), 'contract_version=1\n')
        self.assertEqual(sorted(os.listdir(o)), ['closure_contract.txt'])


if __name__ == '__main__':
    unittest.main()
