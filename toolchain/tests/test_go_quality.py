import contextlib
import io
import importlib.machinery
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

PATH = Path(__file__).resolve().parents[1] / 'go-quality-check'


def load():
    loader = importlib.machinery.SourceFileLoader('go_quality', str(PATH))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class GoQualityTests(unittest.TestCase):
    def test_lint_report_requires_complete_schema_and_no_findings(self):
        quality = load()
        self.assertEqual(quality.lint_findings({'Issues': [], 'Report': {}}), [])
        self.assertTrue(quality.lint_findings({'Issues': [{'Text': 'unchecked'}], 'Report': {}}))
        for bad in ({}, [], {'Issues': 'bad', 'Report': {}}, {'Issues': []}):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                quality.lint_findings(bad)

    def test_vulnerability_gate_uses_reachable_symbols(self):
        quality = load()
        config = {'config': {'scan_level': 'symbol', 'scan_mode': 'source', 'protocol_version': 'v1.0.0'}}
        module = {'finding': {'osv': 'GO-TEST', 'trace': [{'module': 'example', 'version': 'v1'}]}}
        reachable = {'finding': {'osv': 'GO-TEST', 'trace': [{'module': 'example', 'function': 'Unsafe'}]}}
        encode = lambda events: '\n'.join(json.dumps(event) for event in events)
        self.assertEqual(quality.vulnerability_findings(encode([config, module])), [])
        self.assertEqual(quality.vulnerability_findings(encode([config, reachable])), ['GO-TEST'])
        for bad in ('', '{}', 'broken', encode([config, {'finding': {}}]),
                    encode([{'config': {'scan_level': 'module'}}])):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                quality.vulnerability_findings(bad)

    def test_command_fails_closed_and_replaces_stale_reports(self):
        quality = load()
        for mode in ('clean', 'tool-error', 'timeout', 'missing', 'malformed', 'finding', 'vulnerability'):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                reports = root / '.local/quality/go'
                reports.mkdir(parents=True)
                (reports / 'lint.json').write_text('{"Issues": [], "Report": {}}')

                def run(command, **kwargs):
                    stage = command[-1] if command[-1] in ('install', 'lint', 'vulnerability', 'modules') else None
                    if mode == 'timeout':
                        raise subprocess.TimeoutExpired(command, 1)
                    if mode == 'tool-error':
                        return subprocess.CompletedProcess(command, 2)
                    if stage == 'lint' and mode != 'missing':
                        report = {'Issues': [{'Text': 'seed'}] if mode == 'finding' else [], 'Report': {}}
                        (reports / 'lint.json').write_text('broken' if mode == 'malformed' else json.dumps(report))
                    if stage == 'vulnerability':
                        events = [{'config': {'scan_level': 'symbol', 'scan_mode': 'source', 'protocol_version': 'v1.0.0'}}]
                        if mode == 'vulnerability':
                            events.append({'finding': {'osv': 'GO-TEST', 'trace': [{'function': 'Unsafe'}]}})
                        kwargs['stdout'].write('\n'.join(json.dumps(event) for event in events))
                    return subprocess.CompletedProcess(command, 0)

                with patch.object(quality.subprocess, 'run', side_effect=run), contextlib.redirect_stdout(io.StringIO()):
                    result = quality.check(root)
                self.assertEqual(result, 0 if mode == 'clean' else 1)
                summary = json.loads((reports / 'summary.json').read_text())
                self.assertEqual(len(summary), 4)
                self.assertTrue(all('exit' in stage for stage in summary))
