"""Audit Thawabiti commit numbering and manifest versions without modifying Git."""
import argparse
import contextlib
import io
import subprocess

from prompt_version import parse_version

MANIFEST = 'app/pubspec.yaml'
TRANSITION = '62afcf69860f16a20ef2dc17d920552f2405a424'
TRANSITION_POSITION = 74
PRE_MANIFEST = 5


def git(*args):
    return subprocess.check_output(['git', *args], stderr=subprocess.PIPE)


def commits(revision):
    if git('rev-parse', '--is-shallow-repository').strip() != b'false':
        raise ValueError('A complete non-shallow history is required')
    tip = git('rev-parse', '--verify', '--end-of-options', revision + '^{commit}').strip().decode()
    rows = git('rev-list', '--reverse', '--parents', tip).decode().splitlines()
    history = []
    for row in rows:
        fields = row.split()
        if len(fields) > 2:
            raise ValueError('Non-linear history is not supported')
        history.append(fields[0])
    try:
        anchor = git('rev-parse', '--verify', TRANSITION + '^{commit}').strip().decode()
    except subprocess.CalledProcessError as error:
        raise ValueError('Required transition anchor is missing') from error
    anchor_rows = git('rev-list', '--reverse', '--parents', anchor).decode().splitlines()
    if len(anchor_rows) != TRANSITION_POSITION or any(len(row.split()) > 2 for row in anchor_rows):
        raise ValueError('Transition anchor position or linear history is invalid')
    anchor_history = [row.split()[0] for row in anchor_rows]
    if not (history == anchor_history[:len(history)] or history[:len(anchor_history)] == anchor_history):
        raise ValueError('Transition anchor is absent from the selected linear history')
    return tip, history


def check_subject(subject, manifest, sequence=None):
    _, _, version = parse_version(manifest)
    prefix = (f'C{sequence:04d} | ' if sequence is not None else '') + f"v{version.split('+')[0]}: "
    if not subject.startswith(prefix) or not subject[len(prefix):].strip():
        raise ValueError(f'Expected {prefix}short description, got {subject!r}')


def audit(revision, history):
    tip, sequence = commits(revision)
    for i, commit in enumerate(sequence, 1):
        present = bool(git('ls-tree', commit, '--', MANIFEST).strip())
        if i <= PRE_MANIFEST:
            if present:
                raise ValueError(f'{commit}: unexpected early manifest')
            continue
        if not present:
            raise ValueError(f'{commit}: application manifest missing')
        if history or i == len(sequence):
            subject = git('show', '-s', '--format=%s', commit).decode().strip()
            try:
                check_subject(subject, git('cat-file', 'blob', f'{commit}:{MANIFEST}'), i if i > TRANSITION_POSITION else None)
            except ValueError as error:
                raise ValueError(f'{commit}: {error}') from error
    if history:
        n = len(sequence)
        print(f'Total Commits: {n}\nPre-Manifest Commits: {min(n, PRE_MANIFEST)}\nLegacy Versioned Commits: {max(0, min(n, TRANSITION_POSITION)-PRE_MANIFEST)}\nNew Numbered Commits: {max(0, n-TRANSITION_POSITION)}\nInvalid Commits: 0\nLatest Commit Number: ' + (f'C{n:04d}' if n > TRANSITION_POSITION else 'none') + f'\nNext Expected Commit Number: C{n+1:04d}\nTransition Anchor Verification: OK')
    else:
        print(f'{tip}: verified')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision', nargs='?')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--history', action='store_true')
    mode.add_argument('--staged', metavar='SUBJECT')
    mode.add_argument('--next', action='store_true', help='Print the expected next number')
    args = parser.parse_args()
    try:
        if args.staged is not None or args.next:
            if args.revision:
                parser.error('revision cannot be combined with --staged or --next')
            _, history = commits('HEAD')
            if len(history) < TRANSITION_POSITION:
                raise ValueError('Transition anchor must be in HEAD history')
            with contextlib.redirect_stdout(io.StringIO()):
                audit('HEAD', True)
            if args.next:
                print(f'C{len(history)+1:04d}')
            else:
                check_subject(args.staged, git('cat-file', 'blob', f':{MANIFEST}'), len(history)+1)
        else:
            audit(args.revision or 'HEAD', args.history)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.exit(1, f'{error}\n')


if __name__ == '__main__':
    main()
