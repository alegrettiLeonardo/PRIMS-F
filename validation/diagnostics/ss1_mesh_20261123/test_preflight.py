#!/usr/bin/env python3
"""Round 13 P0.4: tests of preflight.py (derived decks, provenance comments, restart inputs,
duplicated fields, intended != effective, overwrite risk, verification before launch).

A fake solver echoes the namelist body (PRIMS_PARSE_ONLY_OUT), optionally altering or dropping
one key, so that every abort path is exercised without the real binary. With PRIMS_BIN set, one
more test runs the real solver in parse-only mode.
"""
import json
import os
import stat
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import preflight  # noqa: E402

FAKE = '''#!/usr/bin/env python3
import os, sys
sys.path.insert(0, %r)
import preflight
out = os.environ['PRIMS_PARSE_ONLY_OUT']
eff = {}
for k, v in preflight.body_assignments(open(sys.argv[1]).read()):
    eff[k] = v
alter = os.environ.get('FAKE_ALTER')
if alter:
    k, v = alter.split('=', 1); eff[k] = v
eff.pop(os.environ.get('FAKE_DROP', ''), None)
with open(out, 'w') as f:
    f.write('&PARAMS\\n')
    for k, v in eff.items():
        f.write(' %%s=%%s,\\n' %% (k.upper(), v))
    f.write(' /\\n')
''' % HERE

BASE = """! base deck
! historical note: dt_max_s=9.0 out_dir='/somewhere/else' (comment, never effective)
&PARAMS
  nodes=51, n_riser=51,
  dt_max_s=0.125, tol_res=1.0d-10,
  dissipation_mode='LAGGED', out_dir='base_out', regime='base',
  time_dim=10.0
/
"""


class PreflightTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        d = self.tmp.name
        self.bin = os.path.join(d, 'fake_solver')
        open(self.bin, 'w').write(FAKE)
        os.chmod(self.bin, os.stat(self.bin).st_mode | stat.S_IXUSR)
        self.base = os.path.join(d, 'base.nml')
        open(self.base, 'w').write(BASE)
        self.runs, self.decks = os.path.join(d, 'runs'), os.path.join(d, 'decks')
        for k in ('FAKE_ALTER', 'FAKE_DROP'):
            os.environ.pop(k, None)

    def tearDown(self):
        for k in ('FAKE_ALTER', 'FAKE_DROP'):
            os.environ.pop(k, None)
        self.tmp.cleanup()

    def go(self, rid='A', over=(('dt_max_s', '0.0625'),), base=None):
        return preflight.preflight(self.bin, base or self.base, rid, self.runs, self.decks, list(over))

    def assert_abort(self, status, **kw):
        with self.assertRaises(preflight.Abort) as cm:
            self.go(**kw)
        self.assertEqual(cm.exception.status, status, cm.exception.message)
        rid = kw.get('rid', 'A')
        self.assertFalse(os.path.exists(os.path.join(self.decks, rid + '.manifest.json')))

    def test_pass_writes_manifest_with_required_content(self):
        man, path = self.go()
        self.assertEqual(man['verdict'], 'PASS')
        js = json.load(open(path))
        for key in ('run_id', 'run_uid', 'git', 'binary', 'toolchain', 'environment', 'deck', 'inputs',
                    'intended', 'effective', 'summary', 'initial_state', 'checkpoint', 'out_dir'):
            self.assertIn(key, js)
        self.assertEqual(js['summary']['dt_max_s'], '0.0625')
        self.assertEqual(js['out_dir'], os.path.join(self.runs, 'A'))
        self.assertEqual(preflight.norm(js['effective']['out_dir']), js['out_dir'])
        self.assertEqual(len(js['binary']['sha256']), 64)
        self.assertEqual(js['deck']['sha256'], preflight.sha256(js['deck']['path']))

    def test_provenance_comment_is_never_effective(self):
        man, _ = self.go(over=(('time_dim', '20.0'),))
        self.assertEqual(man['summary']['dt_max_s'], '0.125')    # not the 9.0 of the comment
        self.assertEqual(man['summary']['time_dim'], '20.0')

    def test_deck_derived_from_a_derived_deck(self):
        man, _ = self.go(rid='A', over=(('dt_max_s', '0.25'), ('time_dim', '30.0')))
        man2, _ = self.go(rid='B', over=(('dt_max_s', '0.0625'),), base=man['deck']['path'])
        self.assertEqual(man2['summary']['dt_max_s'], '0.0625')   # not the 0.25 of the provenance line
        self.assertEqual(man2['summary']['time_dim'], '30.0')
        self.assertEqual(man2['out_dir'], os.path.join(self.runs, 'B'))

    def test_duplicated_field_in_base_aborts(self):
        dup = os.path.join(self.tmp.name, 'dup.nml')
        open(dup, 'w').write(BASE.replace('time_dim=10.0', 'time_dim=10.0, dt_max_s=0.5'))
        self.assert_abort(5, base=dup)
        self.assertFalse(os.path.exists(os.path.join(self.decks, 'A.nml')))

    def test_duplicated_override_aborts(self):
        self.assert_abort(5, over=(('dt_max_s', '0.25'), ('DT_MAX_S', '0.5')))

    def test_effective_differs_from_intended_aborts_and_removes_deck(self):
        os.environ['FAKE_ALTER'] = 'dt_max_s=0.5'
        self.assert_abort(6)
        self.assertFalse(os.path.exists(os.path.join(self.decks, 'A.nml')))

    def test_key_not_echoed_by_solver_aborts(self):
        os.environ['FAKE_DROP'] = 'dt_max_s'
        self.assert_abort(6)

    def test_untouched_body_key_altered_by_solver_aborts(self):
        os.environ['FAKE_ALTER'] = "dissipation_mode='PICARD'"
        self.assert_abort(6)

    def test_existing_out_dir_aborts(self):
        os.makedirs(os.path.join(self.runs, 'A'))
        self.assert_abort(4)

    def test_existing_deck_or_manifest_aborts(self):
        self.go()
        with self.assertRaises(preflight.Abort) as cm:
            self.go()
        self.assertEqual(cm.exception.status, 4)

    def test_out_dir_cannot_be_overridden(self):
        self.assert_abort(2, over=(('out_dir', "'/tmp/x'"),))

    def test_restart_input_missing_aborts(self):
        self.assert_abort(7, over=(('initial_u_file', "'%s'" % os.path.join(self.tmp.name, 'absent.txt')),))
        self.assertFalse(os.path.exists(os.path.join(self.decks, 'A.nml')))

    def test_restart_input_is_hashed_with_sidecar(self):
        u = os.path.join(self.tmp.name, 'U.txt')
        open(u, 'w').write('1 2 3\n4 5 6\n')
        json.dump({'DeltaP_Pa': 250.0, 'steady_run': 'SS'}, open(os.path.join(self.tmp.name, 'U.json'), 'w'))
        man, _ = self.go(over=(('initial_u_file', "'%s'" % u),))
        rec = man['inputs']['initial_u_file']
        self.assertEqual(rec['sha256'], preflight.sha256(u))
        self.assertEqual(rec['lines'], 2)
        self.assertEqual(rec['sidecar']['content']['DeltaP_Pa'], 250.0)

    def test_verify_before_launch(self):
        u = os.path.join(self.tmp.name, 'U.txt')
        open(u, 'w').write('1 2 3\n')
        man, path = self.go(over=(('initial_u_file', "'%s'" % u),))
        preflight.verify(path)
        open(u, 'a').write('7 8 9\n')                       # restart state changed after the preflight
        with self.assertRaises(preflight.Abort) as cm:
            preflight.verify(path)
        self.assertEqual(cm.exception.status, 8)
        open(u, 'w').write('1 2 3\n')
        preflight.verify(path)
        open(man['deck']['path'], 'a').write('! edited\n')   # deck edited after the preflight
        with self.assertRaises(preflight.Abort):
            preflight.verify(path)

    def test_verify_refuses_existing_out_dir(self):
        man, path = self.go()
        os.makedirs(man['out_dir'])
        with self.assertRaises(preflight.Abort):
            preflight.verify(path)

    @unittest.skipUnless(os.environ.get('PRIMS_BIN') and os.environ.get('PRIMS_BASE'), 'PRIMS_BIN/PRIMS_BASE not set')
    def test_real_solver_parse_only(self):
        man, _ = preflight.preflight(os.environ['PRIMS_BIN'], os.environ['PRIMS_BASE'], 'REAL', self.runs, self.decks,
                                     [('dt_max_s', '0.0625'), ('nodes', '51'), ('n_riser', '51')])
        self.assertEqual(man['summary']['dt_max_s'], '0.0625')
        self.assertIn('tol_res', man['summary'])
        self.assertTrue(man['toolchain']['compiler_in_binary'])


if __name__ == '__main__':
    unittest.main()
