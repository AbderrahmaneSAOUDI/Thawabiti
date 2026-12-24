"""Find bounded literal matches across project maps and current task lists."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def search(root, term):
    paths = [root / 'docs/09_ARCHITECTURE.md', root / 'docs/11_TESTING.md']
    paths.extend(sorted((root / 'TODO').glob('*.md')))
    for path in paths:
        if path.name == '99_COMPLETED.md' or path.is_symlink():
            continue
        hits = []
        for number, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
            pos = line.lower().find(term.lower())
            if pos < 0:
                continue
            start = max(0, pos - 65)
            excerpt = line[start:start + 195]
            prefix = '…' if start else ''
            suffix = '…' if start + len(excerpt) < len(line) else ''
            priority = 0 if line.startswith('- [ ]') else 1 if line.startswith('#') else 2
            hits.append((priority, -number, f'{number} {prefix}{excerpt}{suffix}'))
        if hits:
            yield f'{path.relative_to(root)} ({len(hits)} hits)'
            for _, _, excerpt in sorted(hits)[:3]:
                yield excerpt


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('term')
    term = parser.parse_args().term.strip()
    if not term:
        parser.error('Provide a nonempty term')
    result = '\n'.join(search(ROOT, term))
    print(result[:3000] + ('\n[more paths omitted]' if len(result) > 3000 else '')
          if result else 'No map matches. Search the source and approved docs directly.')
