"""Only allowlisted path labels, hexadecimal HEAD and status counts enter context."""
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PATHS = ('src', 'lib', 'app', 'tests', 'test', 'docs', 'scripts', 'packages',
         'README.md', 'package.json', 'pyproject.toml', 'pubspec.yaml',
         'Cargo.toml', 'go.mod', 'pom.xml', 'Makefile')


def snapshot(root):
    paths = ', '.join(name for name in PATHS if (root / name).exists())
    summary = 'Project paths: ' + (paths or 'no common paths detected')
    if not (root / '.git').exists():
        return summary

    def git(*args):
        return subprocess.run(['git', '--no-optional-locks', *args], cwd=root,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=1)

    try:
        head = git('rev-parse', '--short', 'HEAD').stdout.strip()
        if re.fullmatch(rb'[0-9a-f]{4,64}', head):
            summary += '. HEAD ' + head.decode('ascii')
        status = git('status', '--porcelain=v1', '-z', '--no-renames')
        if status.returncode == 0:
            summary += '. Status entries: ' + str(status.stdout.count(bytes([0])))
    except (OSError, subprocess.SubprocessError):
        pass
    return summary


if __name__ == '__main__':
    try:
        event = json.load(sys.stdin)
        if isinstance(event, dict) and event.get('source') in ('startup', 'resume'):
            print(json.dumps({'hookSpecificOutput': {
                'hookEventName': 'SessionStart', 'additionalContext': snapshot(ROOT)}}))
    except (OSError, ValueError):
        pass
