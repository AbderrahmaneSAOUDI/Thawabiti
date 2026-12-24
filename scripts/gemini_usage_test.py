"""Synthetic Gemini CLI session and workspace checks."""
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from gemini_usage import ROOT, recent, usage


class GeminiTest(unittest.TestCase):
    def test_project_only(self):
        self.assertIsNone(usage(io.StringIO('{"projectHash":"other"}\ninvalid'), 'here'))

    def test_updated_messages_and_partial_tail(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            folder = home / 'tmp' / 'sample' / 'chats'
            folder.mkdir(parents=True)
            (home / 'projects.json').write_text(json.dumps({'projects': {str(ROOT): 'sample'}}))
            records = [{'projectHash': hashlib.sha256(str(ROOT).encode()).hexdigest()},
                       {'type': 'user', 'id': 'x', 'tokens': {'input': 150}},
                       {'type': 'gemini', 'id': 'a', 'tokens': {'input': 40}},
                       {'type': 'gemini', 'id': 'a', 'tokens': {'input': 50, 'cached': 20}},
                       {'type': 'gemini', 'id': 'b', 'tokens': {'output': 12, 'total': 15}}]
            (folder / 'session-test.jsonl').write_text(
                ''.join(json.dumps(r) + '\n' for r in records) + '{"partial":')
            self.assertEqual(list(recent(home, ROOT)), [(2, 50, 20, 12, 0, 0, 15)])

    @unittest.skipIf(sys.platform == "win32", "Fedora shell integration")
    def test_startup_and_resume(self):
        settings = json.loads((ROOT / '.gemini/settings.json').read_text())
        group, = settings['hooks']['SessionStart']
        for source in ('startup', 'resume', 'clear'):
            self.assertIn(group.get('matcher', '*'), ('*', source))
            output = subprocess.check_output(["sh", "-c", group["hooks"][0]["command"]],
                                             cwd=ROOT, text=True, input=json.dumps(
                                                 {'source': source, 'hook_event_name': 'SessionStart'}))
            if source == 'clear':
                self.assertEqual(output, '')
            else:
                self.assertIn('app/lib', json.loads(output)['hookSpecificOutput']['additionalContext'])
