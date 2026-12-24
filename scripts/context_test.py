"""Check bounded retrieval and per-turn accounting with synthetic data."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import codex_usage
import lookup


class ContextTest(unittest.TestCase):
    def test_priorities_and_clipping(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            (root / 'docs').mkdir()
            (root / 'TODO').mkdir()
            (root / 'docs/09_ARCHITECTURE.md').write_text('a' * 5000 + 'Target', encoding='utf-8')
            (root / 'docs/11_TESTING.md').write_text('TARGET', encoding='utf-8')
            (root / 'TODO/99_COMPLETED.md').write_text('target secret')
            (root / 'TODO/tasks.md').write_text('- [ ] target open\n' + 'target\n' * 20)
            result = list(lookup.search(root, 'target'))
            self.assertEqual(len(result), 8)
            self.assertIn('Target', result[1])
            self.assertLess(len(result[1]), 205)
            self.assertIn('open', result[5])
            self.assertNotIn('secret', str(result))

    def records(self, cwd):
        yield json.dumps({'type': 'session_meta', 'payload': {'cwd': cwd}})
        for n in (1, 2):
            yield json.dumps({'payload': {'type': 'task_started'}})
            yield json.dumps({'payload': {'type': 'custom_tool_call_output',
                                          'output': [{'text': 'private'}]}})
            usage = dict(input_tokens=n*100, cached_input_tokens=n*70, output_tokens=n*8)
            for _ in range(2):
                yield json.dumps({'payload': {'type': 'token_count',
                                              'info': {'total_token_usage': usage}}})
            yield json.dumps({'payload': {'type': 'task_complete'}})
        yield '{"unfinished":'

    def test_cumulative_usage_and_repeated_events(self):
        rows = list(codex_usage.turns(self.records(str(codex_usage.ROOT))))
        self.assertEqual([row[3:] for row in rows], [(30, 70, 8, 1, 7)] * 2)

    def test_skip_other_projects_and_unknown_files(self):
        self.assertEqual(list(codex_usage.turns(self.records('elsewhere'))), [])
        records = self.records(str(codex_usage.ROOT))
        next(records)
        self.assertEqual(list(codex_usage.turns(records)), [])
