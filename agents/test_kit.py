"""Offline checks using disposable projects only."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile

from install import ROOT, files, install


class KitTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.project = Path(temp.name) / 'hello world'

    def test_conflict_preflight(self):
        self.project.mkdir()
        config = self.project / '.gemini/settings.json'
        config.parent.mkdir()
        config.write_text('{}')
        with self.assertRaises(SystemExit):
            install(self.project)
        self.assertEqual(config.read_text(), '{}')
        self.assertFalse((self.project / 'AGENTS.md').exists())

    def test_install_and_repeat(self):
        install(self.project)
        install(self.project)
        for rel in files():
            self.assertEqual((ROOT / rel).read_bytes(), (self.project / rel).read_bytes())
        self.assertFalse((self.project / 'thawabiti-originals.zip').exists())
        self.assertEqual(len(list((self.project / '.agents/skills').glob('*/SKILL.md'))), 7)

    def test_lookup_and_brief(self):
        install(self.project)
        (self.project / 'README.md').write_text('Alpha\n' * 100)
        result = subprocess.check_output([sys.executable, '.agents/bin/lookup.py', 'alpha'],
                                         cwd=self.project, text=True)
        self.assertEqual(len(result.splitlines()), 12)
        status = subprocess.run([sys.executable, '.agents/bin/brief.py', sys.executable,
                                 '-c', 'raise SystemExit(7)'], cwd=self.project)
        self.assertEqual(status.returncode, 7)

    @unittest.skipIf(sys.platform == 'win32', 'POSIX hook commands')
    def test_both_clients_without_history_and_with_git(self):
        install(self.project)
        (self.project / 'src').mkdir()
        (self.project / 'private.txt').touch()
        for mode in ('plain', 'empty', 'committed'):
            if mode == 'empty':
                subprocess.run(['git', 'init', '-q'], cwd=self.project, check=True)
            if mode == 'committed':
                subprocess.run(['git', '-c', 'user.name=Test', '-c', 'user.email=t@example.invalid',
                                'commit', '-q', '--allow-empty', '-m', 'private'],
                               cwd=self.project, check=True)
            for path in ('.codex/hooks.json', '.gemini/settings.json'):
                settings = json.loads((self.project / path).read_text())
                command = settings['hooks']['SessionStart'][0]['hooks'][0]['command']
                for event in ('startup', 'resume', 'clear'):
                    result = subprocess.check_output(
                        ['sh', '-c', command], cwd=self.project,
                        input=json.dumps({'source': event}), text=True)
                    if event == 'clear':
                        self.assertEqual(result, '')
                        continue
                    context = json.loads(result)['hookSpecificOutput']['additionalContext']
                    self.assertIn('src', context)
                    self.assertNotIn('private', context)
                    self.assertEqual('HEAD' in context, mode == 'committed')

    def test_archives(self):
        with zipfile.ZipFile(ROOT / 'portable.zip') as portable:
            self.assertEqual(set(portable.namelist()), {p.as_posix() for p in files()})
            for rel in files():
                self.assertEqual(portable.read(rel.as_posix()), (ROOT / rel).read_bytes())
        with zipfile.ZipFile(ROOT / 'thawabiti-originals.zip') as originals:
            self.assertIsNone(originals.testzip())
            self.assertIn('scripts/prompt_version.py', originals.namelist())
            self.assertFalse(any('.agents/state/' in name for name in originals.namelist()))


if __name__ == '__main__':
    unittest.main()
