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


def check_subject(subject, manifest):
    _, _, version = parse_version(manifest)
    prefix = f"v{version.split('+')[0]}: "
    if not subject.startswith(prefix) or not subject[len(prefix):].strip():
        raise ValueError(f'Expected {prefix}short description, got {subject!r}')


def manifests(sequence):
    """Read one size-framed blob per revision, preserving missing entries."""
    requests = ''.join(f'{sha}:{MANIFEST}\n' for sha in sequence).encode()
    stream = io.BytesIO(subprocess.check_output(
        ['git', 'cat-file', '--batch'], input=requests, stderr=subprocess.PIPE))
    for sha in sequence:
        header = stream.readline()
        if header == f'{sha}:{MANIFEST} missing\n'.encode():
            yield None
            continue
        fields = header.split()
        if len(fields) != 3 or fields[1] != b'blob' or not fields[2].isdigit():
            raise ValueError(f'{sha}: invalid manifest object')
        blob = stream.read(int(fields[2]))
        if stream.read(1) != b'\n':
            raise ValueError(f'{sha}: truncated manifest')
        yield blob


def audit(revision, history):
    tip, sequence = commits(revision)
    previous = None
    log = git('log', '--no-show-signature', '-z', '--format=%H%x00%s', tip, '--')
    fields = log.removesuffix(b'\0').split(b'\0')
    subjects = dict(zip(fields[::2], fields[1::2]))
    for i, (commit, manifest) in enumerate(zip(sequence, manifests(sequence)), 1):
        present = manifest is not None
        if i <= PRE_MANIFEST:
            if present:
                raise ValueError(f'{commit}: unexpected early manifest')
            continue
        if not present:
            raise ValueError(f'{commit}: application manifest missing')
        _, _, version = parse_version(manifest)
        current = tuple(map(int, version.split('+')[0].split('.')))
        if i > TRANSITION_POSITION and previous is not None and (current[0] != previous[0] or current[2] != previous[2] + 1):
            raise ValueError(f'{commit}: PATCH must increase by one from the preceding commit')
        previous = current
        if history or i == len(sequence):
            if commit.encode() not in subjects:
                raise ValueError(f'{commit}: missing subject')
            subject = subjects[commit.encode()].decode().strip()
            try:
                check_subject(subject, manifest)
            except ValueError as error:
                raise ValueError(f'{commit}: {error}') from error
    if history:
        print(f'Total Commits: {len(sequence)}\nInvalid Commits: 0\nTransition Anchor Verification: OK')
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
                _, _, version = parse_version(git('show', f'HEAD:{MANIFEST}'))
                major, minor, patch = map(int, version.split('+')[0].split('.'))
                print(f'{major}.{minor}.{patch + 1}')
            else:
                manifest = git('cat-file', 'blob', f':{MANIFEST}')
                check_subject(args.staged, manifest)
                _, _, current = parse_version(manifest)
                _, _, previous = parse_version(git('show', f'HEAD:{MANIFEST}'))
                c = tuple(map(int, current.split('+')[0].split('.')))
                p = tuple(map(int, previous.split('+')[0].split('.')))
                if c[0] != p[0] or c[2] != p[2] + 1:
                    raise ValueError('Staged PATCH must increase by one from HEAD')
        else:
            audit(args.revision or 'HEAD', args.history)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.exit(1, f'{error}\n')


if __name__ == '__main__':
    main()
