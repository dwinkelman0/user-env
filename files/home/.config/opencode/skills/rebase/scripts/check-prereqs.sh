#!/bin/bash
set -euo pipefail

# Gate: run before starting a rebase. Exit 0 = proceed; non-zero + one-line stderr reason = abort. No auto-fix.

target="${1:-}"
if [[ -z "$target" ]]; then
    printf 'abort: missing rebase target argument (usage: check-prereqs.sh <target>)\n' >&2
    exit 1
fi

if ! git rev-parse --verify --quiet "$target" >/dev/null; then
    printf 'abort: target does not resolve: %s\n' "$target" >&2
    exit 1
fi
printf 'OK: target resolves: %s\n' "$target"

if [[ ! -f "$(git rev-parse --git-dir)/FETCH_HEAD" ]]; then
    printf 'abort: no FETCH_HEAD found; fetch the target first and retry\n' >&2
    exit 1
fi
printf 'OK: target freshly fetched (FETCH_HEAD present)\n'

if [[ -z "$(git log --oneline "$target"..HEAD)" ]]; then
    printf 'abort: empty stack; nothing to rebase onto %s\n' "$target" >&2
    exit 1
fi
printf 'OK: stack non-empty onto %s\n' "$target"

if [[ -n "$(git status --porcelain)" ]]; then
    printf 'abort: working tree dirty; stash or commit first (no autostash)\n' >&2
    exit 1
fi
printf 'OK: working tree clean\n'

remote_contains="$(git branch -r --contains HEAD 2>/dev/null || true)"
upstream_contains=""
upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
if [[ -n "$upstream" ]] && git merge-base --is-ancestor HEAD "$upstream" 2>/dev/null; then
    upstream_contains="$upstream"
fi
if [[ -z "$remote_contains" && -z "$upstream_contains" ]]; then
    printf 'abort: HEAD not reachable from any remote; push / back up before rebasing\n' >&2
    exit 1
fi
printf 'OK: remote has backup of HEAD\n'

printf 'OK: prereqs pass; proceed with rebase onto %s\n' "$target"
