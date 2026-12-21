---
name: rebase
description: Safe git rebase workflow. Load when rebasing, resolving rebase conflicts, or rewriting local history.
---

# Rebase

## Prerequisites

- Confirm the explicit rebase target and the exact commit stack before starting; do not start until both are stated. The target is a fetched ref such as `origin/main`.
- Record the pre-rebase SHA (`git rev-parse HEAD`) and create a local backup branch: `git branch "backup/pre-rebase-$(git rev-parse --short HEAD)"`.
- A pushed branch is the preferred recovery point, but the local backup branch is also a valid recovery path: if the remote is unavailable or the stack is intentionally unpushed, proceed with the local backup rather than aborting. Abort only when neither backup exists.
- Start from a clean tree (`git status --porcelain` empty: stash or commit first, no autostash reliance) with the target freshly fetched; do not fetch or retarget mid-rebase.
- Gate: `scripts/check-prereqs.sh <target> [backup-branch]` — `<target>` is the rebase target stated above; `[backup-branch]` is the backup branch created above. Exit 0 = proceed; any other exit prints one abort reason to stderr. The script checks that the target resolves, FETCH_HEAD exists (target freshly fetched), the stack onto the target is non-empty, the tree is clean, and HEAD is reachable from a remote or contained in the backup branch. Proceed only on exit 0; abort on any reported reason.

OK — `git log --oneline origin/main..HEAD` shows the 3 intended commits, `backup/pre-rebase-ab12cd3` exists, tree is clean, then `git rebase origin/main`.

Not OK — starting with no backup at all, a dirty tree, or only a vague idea of which commits will be rewritten.

## Resolve commit by commit

- Resolve one stopped commit at a time; stage a file only when it is genuinely resolved.
- Assume each resolution is correct pending the final check: verify only absence of conflict markers plus a compile and/or typecheck check (no test execution per commit), then continue fast.
- If a per-commit build check fails, note whether it also fails on the pre-rebase / remote state to distinguish pre-existing failure from resolution error, but default to continuing.
- Abort if a stop conflicts in files the listed stack never touched, or the stopped commit is not in the Prerequisites stack.
- Drop commits emptied by already-upstream changes and note the reduced stack count.

OK — resolve this commit, confirm no markers plus compile/typecheck passes, then continue.

Not OK — running tests at every stopped commit, deep-verifying intent per commit, or keeping empty already-upstream commits.

## Fixups and autosquash

- Stage a fix for commit `<sha>` as `git commit --fixup=<sha>`, then fold it in with `GIT_SEQUENCE_EDITOR=true git rebase -i --autosquash <target>` — the todo list is accepted without opening an editor.
- Open an interactive rebase (`git rebase -i <target>`) only when reordering, splitting, or rewording commits is genuinely needed.

## Finish

- Verify final log shape (accounting for fixup/squash/drops) and confirm the tip-vs-recovery diff contains only the new base plus intended reshaping, then run the full test suite once.
- Gate: `scripts/check-finish.sh <target> <pre-rebase-sha>` — `<target>` as above; `<pre-rebase-sha>` is the HEAD SHA recorded before starting (the same commit the backup branch points at). Exit 0 = pass; any other exit prints one abort reason to stderr. The script checks that both refs resolve, `git diff --check` is clean (no conflict markers or whitespace errors), and the tree is clean; it prints the rebased stack and the tip-vs-recovery diffstat. Proceed only on exit 0; abort on any reported reason.
- On regression after finish, assume deterministic failures by default and bisect the rebased stack to find the culprit commit; bisect does not apply to flaky tests — reproduce twice at tip first.
- Publish a rewritten branch with lease-based force-push only, never on shared branches.

OK — finish rebase, check log shape and tip-vs-recovery diff, run full tests once, bisect deterministic failures.

Not OK — running the full suite per commit during the rebase, skipping post-rebase verification, or force-pushing without a lease or to a shared branch.

## Gotchas

- Never rebase a shared branch others have already pulled; rewrite only your own stacks and publish with a lease-based force-push.
- During conflicts, resolve markers and compile/typecheck only — do not start running tests at every stop.
- After finish, verify the whole stack (`git log <target>..HEAD`), not just the tip; reordered or dropped commits surface mid-stack.
