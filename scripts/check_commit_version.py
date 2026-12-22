"""Check Git subjects against the staged or committed app/pubspec.yaml."""

import argparse
import subprocess

from prompt_version import parse_version


MANIFEST = "app/pubspec.yaml"


def git(*args):
    return subprocess.check_output(["git", *args])


def check_subject(subject, manifest):
    _, _, version = parse_version(manifest)
    prefix = f"v{version.split('+')[0]}: "
    if not subject.startswith(prefix) or not subject[len(prefix):].strip():
        raise ValueError(f"Expected {prefix}short description, got {subject!r}")


def check_commits(revision, history):
    tip = git("rev-parse", "--verify", "--end-of-options", revision + "^{commit}").strip().decode()
    if history and git("rev-parse", "--is-shallow-repository").strip() == b"true":
        raise ValueError("A history audit requires a complete checkout")

    selection = ["--reverse", "--topo-order"] if history else ["-1"]
    log = git("log", "--no-show-signature", "--format=%H %s", *selection, tip, "--")
    checked = skipped = 0
    for row in log.decode("utf-8", errors="replace").split("\n"):
        if not row:
            continue
        commit, _, subject = row.partition(" ")
        # Only the initial history before Flutter setup can lack a manifest.
        if history and not checked and not git("ls-tree", commit, "--", MANIFEST):
            skipped += 1
            continue
        try:
            check_subject(subject, git("cat-file", "blob", f"{commit}:{MANIFEST}"))
        except ValueError as error:
            raise ValueError(f"{commit}: {error}") from error
        checked += 1
    if not checked:
        raise ValueError("No commits with an application manifest found")
    print(f"{tip}: {checked} checked, {skipped} before the first manifest")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision", nargs="?", help="Commit to check (default HEAD)")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--history", action="store_true", help="Include all ancestors")
    mode.add_argument("--staged", metavar="SUBJECT", help="Compare with the Git index")
    args = parser.parse_args()
    try:
        if args.staged is not None:
            if args.revision:
                parser.error("--staged cannot be combined with a revision")
            check_subject(args.staged, git("cat-file", "blob", f":{MANIFEST}"))
        else:
            check_commits(args.revision or "HEAD", args.history)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
