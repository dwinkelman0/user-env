#!/bin/bash
set -euo pipefail

# Gate: run after a rebase finishes. Exit 0 = pass; non-zero + one-line stderr reason = fail. No auto-fix.

target="${1:-}"
pre_sha="${2:-}"
if [[ -z "$target" || -z "$pre_sha" ]]; then
    printf 'abort: missing arguments (usage: check-finish.sh <target> <pre-rebase-sha>)\n' >&2
    exit 1
fi

if ! git rev-parse --verify --quiet "$target" >/dev/null; then
    printf 'abort: target does not resolve: %s\n' "$target" >&2
    exit 1
fi
if ! git rev-parse --verify --quiet "$pre_sha" >/dev/null; then
    printf 'abort: pre-rebase sha does not resolve: %s\n' "$pre_sha" >&2
    exit 1
fi
printf 'OK: target and pre-rebase sha resolve\n'

if ! git diff --check; then
    printf 'abort: conflict markers or whitespace errors remain (git diff --check failed)\n' >&2
    exit 1
fi
printf 'OK: no conflict markers (git diff --check clean)\n'

if [[ -n "$(git status --porcelain)" ]]; then
    printf 'abort: working tree not clean after rebase; resolve or stash unexpected state\n' >&2
    exit 1
fi
printf 'OK: working tree clean\n'

printf 'OK: rebased stack onto %s:\n' "$target"
git log --oneline "$target"..HEAD

printf 'OK: tip-vs-recovery diff (%s...HEAD):\n' "$pre_sha"
git diff --stat "$pre_sha"...HEAD

printf 'OK: checks pass; run the full test suite once, then bisect deterministic-only (repro twice at tip first; flaky excluded)\n'
