"""Bounded literal search of common project documents without an index."""
from pathlib import Path
import argparse

ROOT = Path(__file__).resolve().parents[2]


def search(root, term):
    paths = [root / name for name in ('README.md', 'TODO.md', 'CONTRIBUTING.md')]
    for folder in ('docs', 'TODO', 'doc'):
        base = root / folder
        if not base.is_symlink():
            paths.extend(sorted(base.glob('*.md')))
    hits = []
    for path in paths:
        if path.is_symlink() or not path.is_file() or path.stat().st_size > 1024 * 1024:
            continue
        if any(word in path.stem.lower() for word in ('archive', 'completed')):
            continue
        for number, line in enumerate(path.read_text(encoding='utf-8', errors='replace').splitlines(), 1):
            pos = line.lower().find(term.lower())
            if pos < 0:
                continue
            priority = 0 if line.startswith('- [ ]') else 1 if line.startswith('#') else 2
            start = max(0, pos - 60)
            excerpt = line[start:start + 185]
            hits.append((priority, f'{path.relative_to(root)}:{number} {excerpt}'))
            if len(hits) >= 500:
                break
        if len(hits) >= 500:
            break
    return [text for _, text in sorted(hits, key=lambda hit: hit[0])[:12]]


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('term')
    term = parser.parse_args().term.strip()
    if not term:
        parser.error('Provide a nonempty term')
    result = search(ROOT, term)
    print('\n'.join(result)[:3000] or 'No matches in common docs. Search source directly.')
