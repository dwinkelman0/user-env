#!/usr/bin/env python3
"""Trim trailing whitespace (spaces/tabs) from files, in place.

Usage: trim_trailing_ws.py [--check] FILE [FILE...]

Default mode rewrites files that contain trailing blanks and prints one
"trimmed: <file>" line per changed file. --check mode never modifies files;
it prints "trailing whitespace: <file>" per offending file and exits 1 if
any remain. Exit status: 0 success, 1 trailing whitespace found (--check),
2 usage or I/O error.
"""

import sys


def has_trailing_whitespace(line):
    return line != line.rstrip(b" \t")


def process(path, check_only):
    """Handle one file; return True if it had (or still has) trailing blanks."""
    with open(path, "rb") as fh:
        data = fh.read()
    lines = data.split(b"\n")
    if check_only:
        return any(has_trailing_whitespace(line) for line in lines)
    stripped = [line.rstrip(b" \t") for line in lines]
    if stripped == lines:
        return False
    with open(path, "wb") as fh:
        fh.write(b"\n".join(stripped))
    return True


def main(argv):
    check_only = False
    files = []
    for arg in argv:
        if arg == "--check":
            check_only = True
        elif arg.startswith("-") and arg != "-":
            print("usage: trim_trailing_ws.py [--check] FILE...", file=sys.stderr)
            return 2
        else:
            files.append(arg)
    if not files:
        print("usage: trim_trailing_ws.py [--check] FILE...", file=sys.stderr)
        return 2
    offending = 0
    for path in files:
        try:
            changed = process(path, check_only)
        except OSError as exc:
            print(f"error: {path}: {exc}", file=sys.stderr)
            return 2
        if changed:
            offending += 1
            if check_only:
                print(f"trailing whitespace: {path}")
            else:
                print(f"trimmed: {path}")
    if check_only and offending:
        print(f"{offending} file(s) with trailing whitespace", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
