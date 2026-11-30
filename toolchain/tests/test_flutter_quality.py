import json
import pathlib
import runpy
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class FlutterQualityChecks(unittest.TestCase):
    def run_check(self, *, failing_stage='', report=None, omit_report=False):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            (root / 'toolchain').mkdir()
            runner = root / 'toolchain/run'
            runner.write_text('''#!/usr/bin/env python3
import json,pathlib,sys
root=pathlib.Path(__file__).resolve().parents[1]
args=sys.argv[1:]
stage='analyzer' if 'analyze' in args and 'run' not in args else 'dcl' if 'analyze' in args else 'unused-code' if 'check-unused-code' in args else 'unused-files'
with (root/'calls.txt').open('a') as log: log.write(stage+'\\n')
settings=json.loads((root/'fixture.json').read_text())
if stage==settings['failing_stage']: raise SystemExit(7)
if stage=='dcl' and not settings['omit_report']:
    path=root/'.local/quality/dcl.json'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(settings['report']))
''')
            runner.chmod(0o755)
            (root / 'fixture.json').write_text(json.dumps({
                'failing_stage': failing_stage,
                'omit_report': omit_report,
                'report': report if report is not None else {'records': []},
            }))
            check = runpy.run_path(str(ROOT / 'toolchain/flutter-quality-check'))['check']
            result = check(root)
            calls = (root / 'calls.txt').read_text().splitlines()
            self.assertTrue((root / '.local/quality/summary.json').exists())
            return result, calls

    def test_success_runs_analyzer_metrics_and_both_unused_checks(self):
        code, calls = self.run_check()
        self.assertEqual(code, 0)
        self.assertEqual(calls, ['analyzer', 'dcl', 'unused-code', 'unused-files'])

    def test_tool_failure_fails_and_does_not_run_later_checks(self):
        for stage in ['analyzer', 'dcl', 'unused-code', 'unused-files']:
            with self.subTest(stage=stage):
                code, calls = self.run_check(failing_stage=stage)
                self.assertNotEqual(code, 0)
                self.assertEqual(calls[-1], stage)

    def test_missing_metric_report_cannot_pass(self):
        code, calls = self.run_check(omit_report=True)
        self.assertNotEqual(code, 0)
        self.assertEqual(calls, ['analyzer', 'dcl'])

    def test_warning_metric_cannot_pass_even_if_tool_returns_zero(self):
        code, calls = self.run_check(report={'records': [{
            'path': 'lib/example.dart', 'issues': [], 'fileMetrics': [],
            'classes': {}, 'functions': {'work': {'metrics': [{
                'metricsId': 'cyclomatic-complexity', 'level': 'warning', 'value': 25,
            }]}},
        }]})
        self.assertNotEqual(code, 0)
        self.assertEqual(calls, ['analyzer', 'dcl'])


if __name__ == '__main__':
    unittest.main()
