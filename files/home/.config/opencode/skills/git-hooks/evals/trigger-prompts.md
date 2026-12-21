# git-hooks skill trigger prompts

## should-trigger

"Add pre-commit and pre-push hooks to this repo that format and lint."
"Block pushes when the tests fail."
"Run shfmt and shellcheck before every commit."
"Wire the .hooks directory into .git/hooks on this fresh clone."
"The pre-commit hook reformats my files but the commit still contains the unformatted version — why?"
"Fail the push on clippy warnings in our Rust crate."

## should-not-trigger

"Rebase my branch onto origin/main." (rebase)
"Set up GitHub Actions to run the linter on PRs." (CI pipeline, not local git hooks)
"Fix the failing unit test in src/foo.py." (coding/test-coverage)
"Clean up trailing whitespace across the repo." (one-off edit, no gate being installed)
"Write tests for install-hooks.sh." (test-coverage, even though the installer is this skill's artifact)
