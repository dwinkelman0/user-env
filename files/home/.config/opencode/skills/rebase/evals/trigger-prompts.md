# Trigger prompts — rebase

## Should trigger

- "Rebase my five-commit feature branch onto origin/main."
- "I'm mid-rebase and git reports a conflict in src/main.rs — what now?"
- "Fold the two WIP fixups into their feature commit before pushing."
- "After the rebase the build breaks at HEAD; find which commit regressed."
- "Drop the debug commit from my stack and rewrite the rest."
- "My force-push to the shared branch was rejected; how do I recover?"

## Should not trigger

- "Resolve the conflicts from merging origin/main into my branch." (merge, not rebase)
- "Revert the bad deploy commit on main." (revert, not history rewrite)
- "Cherry-pick the hotfix onto the release branch." (cherry-pick)
- "Add a pre-commit hook that runs cargo fmt." (git-hooks skill)
- "Review rebased PR #412 and leave review comments." (code review, not rebasing)
