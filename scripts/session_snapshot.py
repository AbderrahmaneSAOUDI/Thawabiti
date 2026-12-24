"""Read-only Codex and Gemini CLI startup context. Never inject arbitrary Git text or filenames."""
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def snapshot(root):
    def git(*args):
        return subprocess.check_output(
            ['git', '--no-optional-locks', *args], cwd=root,
            stderr=subprocess.DEVNULL, timeout=1)

    head = git('rev-parse', '--short', 'HEAD').decode().strip()
    entries = git('status', '--porcelain=v1', '-z', '--no-renames').split(b'\0')
    dirty = sum(bool(entry) for entry in entries)
    paths = ('app/lib', 'app/test', 'app/integration_test', 'docs', 'TODO', 'scripts')
    found = ', '.join(path for path in paths if (root / path).is_dir())
    return f'Thawabiti HEAD {head}, {dirty} status entries. Paths: {found}.'


if __name__ == '__main__':
    try:
        event = json.load(sys.stdin)
        if event.get('source') in ('startup', 'resume'):
            print(json.dumps({'hookSpecificOutput': {
                'hookEventName': 'SessionStart', 'additionalContext': snapshot(ROOT)}}))
    except (OSError, subprocess.SubprocessError, ValueError):
        pass  # Optional context must never block a session.
