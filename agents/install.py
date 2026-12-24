"""Copy the portable files into a project, excluding references and local state."""
import argparse
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parent


def files():
    for name in ('AGENTS.md', 'GEMINI.md', '.codex/config.toml', '.codex/hooks.json',
                 '.gemini/settings.json'):
        yield Path(name)
    for pattern in ('.agents/rules/*.md', '.agents/skills/*/SKILL.md',
                    '.agents/skills/*/agents/openai.yaml', '.agents/bin/*.py'):
        for path in sorted(ROOT.glob(pattern)):
            yield path.relative_to(ROOT)


def install(destination):
    destination = destination.resolve()
    paths = list(files())
    for rel in paths:
        source, target = ROOT / rel, destination / rel
        if not source.is_file() or source.resolve() != source:
            raise SystemExit(f'Invalid source: {rel}')
        for parent in rel.parents:
            folder = destination / parent
            if folder.is_symlink() or (folder.exists() and not folder.is_dir()):
                raise SystemExit(f'Unsafe destination: {folder}')
        if target.is_symlink() or (target.exists() and
                (not target.is_file() or target.read_bytes() != source.read_bytes())):
            raise SystemExit(f'Conflict: {target}. Merge manually. No files copied.')
    copied = 0
    for rel in paths:
        target = destination / rel
        if not target.exists():
            target.parent.mkdir(parents=True, exist_ok=True)
            with (ROOT / rel).open('rb') as src, target.open('xb') as dst:
                shutil.copyfileobj(src, dst)
            copied += 1
    print(f'Installed {copied}, unchanged {len(paths)-copied}. No global settings changed.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('destination', type=Path)
    install(parser.parse_args().destination)
