"""Read only this project's Gemini CLI JSONL metrics. Never emit chat text."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KEYS = ('input', 'cached', 'output', 'thoughts', 'tool', 'total')


def usage(stream, project_hash):
    metadata = json.loads(next(stream, '{}'))
    if metadata.get('projectHash') != project_hash:
        return None
    messages = {}
    for line in stream:
        if not line.endswith('\n'):
            break  # The CLI may still be writing the last record.
        record = json.loads(line)
        if record.get('type') != 'gemini' or not record.get('id'):
            continue
        tokens = record.get('tokens')
        if not isinstance(tokens, dict):
            continue
        values = tuple(tokens.get(key, 0) for key in KEYS)
        if all(type(n) is int and n >= 0 for n in values):
            # Updated messages are appended with the same ID.
            messages[record['id']] = values
    if messages:
        return (len(messages), *map(sum, zip(*messages.values())))
    return None


def recent(home, root):
    project_hash = hashlib.sha256(str(root).encode()).hexdigest()
    registry = home / 'projects.json'
    projects = json.loads(registry.read_text(encoding='utf-8')) if registry.exists() else {}
    names = {project_hash, projects.get('projects', {}).get(str(root))}
    files = []
    for name in names:
        if not name or Path(name).name != name or name == '..':
            continue
        chats = home / 'tmp' / name / 'chats'
        files.extend(p for p in chats.glob('session-*.jsonl') if not p.is_symlink())
    for path in sorted(files, key=lambda p: p.stat().st_mtime, reverse=True)[:5]:
        with path.open(encoding='utf-8') as stream:
            row = usage(stream, project_hash)
            if row:
                yield row


if __name__ == '__main__':
    try:
        rows = list(recent(Path.home() / '.gemini', ROOT))
    except (OSError, ValueError):
        raise SystemExit('Cannot read Gemini CLI session metadata.')
    if rows:
        print('Newest first: messages', *KEYS)
        for result in rows:
            print(*result)
    else:
        print('No usable Gemini CLI counters in recent project JSONL sessions.')
