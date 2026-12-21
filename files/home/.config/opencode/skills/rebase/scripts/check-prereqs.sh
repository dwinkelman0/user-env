#!/bin/bash
set -euo pipefail

# Gate: run before starting a rebase. Exit 0 = proceed; non-zero + one-line stderr reason = abort. No auto-fix.
# Optional <backup-branch> (e.g. backup/pre-rebase-<short-sha>): accepted as the recovery point when no remote has HEAD.

target="${1:-}"
backup_branch="${2:-}"
if [[ -z "$target" ]]; then
    printf 'abort: missing rebase target argument (usage: check-prereqs.sh <target> [backup-branch])\n' >&2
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
    if [[ -n "$backup_branch" ]] && git rev-parse --verify --quiet "$backup_branch" >/dev/null 2>&1 \
        && git merge-base --is-ancestor HEAD "$backup_branch" 2>/dev/null; then
        printf 'OK: local backup branch contains HEAD (recovery point, unpushed stack): %s\n' "$backup_branch"
    else
        printf 'abort: HEAD not reachable from any remote and no backup branch contains HEAD; push / back up before rebasing\n' >&2
        exit 1
    fi
else
    printf 'OK: remote has backup of HEAD\n'
fi

printf 'OK: prereqs pass; proceed with rebase onto %s\n' "$target"
