---
name: git-hooks
description: Installing and maintaining version-controlled git hooks (.hooks/ symlinked into .git/hooks/), pre-commit format/lint gates with autofix, and pre-push test gates. Load when setting up or editing commit/push hooks, format or lint automation, or repo hygiene, in any language stack.
---

# Git hooks

## Prefer hook-kit

- Default to hook-kit for `hk`-based gates: add it as a submodule at `vendor/hook-kit`, pin the manifest at `vendor/hk/manifest.toml`, and add a project `hk.pkl` amending `./vendor/hook-kit/pkl/shared.pkl`; run `vendor/hook-kit/install-hk.sh` to install.
- When `vendor/hook-kit` is present in the project, load and follow its vendored `adding-hooks` skill for usage.
- The hand-rolled `.hooks/` symlinked scripts below are the fallback when hook-kit doesn't fit — not the default.
- Keep the gate semantics below (pre-commit: autofix + errors; pre-push: warnings-as-errors + tests) as the target semantics the hook-kit config must express.

## Pattern & layout

- Hooks live in the repo under `.hooks/`: executable `pre-commit` and `pre-push`, plus optional helpers (`.hooks/*.sh` / `*.py`) and `run-tests.sh`; the directory is version-controlled like any other source.
- They are installed by symlinking each hook into `.git/hooks/` with a relative target (`.git/hooks/pre-commit -> ../../.hooks/pre-commit`), so the checked-in file is always what runs — no copies to keep in sync.
- Install (and refresh after edits) with this skill's `scripts/install-hooks.sh [repo-root]` — hook-kit projects install via `vendor/hook-kit/install-hk.sh` instead. The script lives in this skill, not in the target repo: invoke it by absolute or skill-relative path resolved from this skill's base directory. Default root is the toplevel of the repo containing cwd.
- The installer chmod +xes the repo hook files, refreshes symlinks idempotently, refuses to clobber a real (non-symlink) file in `.git/hooks/`, and reports missing suggested tools.
- Prerequisites: git; per-language tools below. A missing tool is warned about and its check skipped — never a silent pass — so list prerequisites in the repo README and let the installer report gaps.

## Gate semantics

| Gate | Scope | Format | Lint | Tests | Fails on |
|---|---|---|---|---|---|
| pre-commit | staged files only | autofix (`--fix` / `--write` / `-w` where supported), then re-stage the formatted results | errors fail; warnings pass | never run | any remaining format/lint ERROR |
| pre-push | worktree files (no staged-files concept) | check only — no writes, no autofix | warnings count as errors | `.hooks/run-tests.sh` if present; else autodetect | any format error, lint error or warning, or test failure |

- Test precedence: `.hooks/run-tests.sh` wins when present; otherwise autodetect in this order — `cargo test` (Rust), `pytest` (Python), `npm test` (JS/TS), `go test` (Go).
- Missing tool: the hook prints a warning naming the tool and skips that check; it never silently passes an unperformed check.
- Markdown gets trailing-whitespace trim only; never rewrap.

## Coverage

| Files | Formatter | Linter | Autofix |
|---|---|---|---|
| `*.sh` | shfmt | shellcheck | `shfmt -w` |
| `*.py` | `ruff format` | `ruff check --fix` (fallback `py_compile`) | yes |
| `*.js` / `*.ts` | prettier | eslint / tsc if configured (fallback `node --check`) | `prettier --write` |
| `*.rs` | `cargo fmt` | `cargo clippy` | `cargo fmt` |
| `*.json` | jq or python canonical rewrite | parse = validity | yes |
| `*.jsonc` | — | comment-aware validation (strip comments, then parse) | no |
| `*.toml` | `taplo fmt` (fallback python `tomllib` parse) | parse | taplo only |
| `*.yaml` / `*.yml` | — | parse via yq or python | no |
| `*.md` | trailing-whitespace trim | — | trim |

- pre-commit applies formatters to staged files only and re-stages the results; pre-push format-checks worktree files without writing them.

## Authoring rules

- Hooks must be fast (seconds): pre-commit runs on every commit, so keep it to staged-file format+lint and push the slow checks (warnings-as-errors, tests) to pre-push.
- Idempotent: running twice must not duplicate edits or fail; formatting the same staged set twice yields no diff the second time.
- Exit codes are the contract: 0 = pass, non-zero = block, with a message naming the file, the tool, and how to fix it.
- Hooks only gate and format; they never commit, push, or amend for the user.
- Trust hooks only after testing in a scratch clone with a local bare remote (`git init --bare`, clone, commit and push against it) — a broken pre-push discovered on the real remote is the worst outcome.

## Gotchas

- A symlinked hook's `$0` is `.git/hooks/<name>`, not the repo dir — resolve helper paths via `git rev-parse --show-toplevel`, never `$(dirname "$0")`.
- Autofix without re-staging commits unformatted code: the formatter writes the worktree, but the index still holds the old blob — `git add` each formatted staged file before deciding pass/fail.
- pre-push has no staged-files concept: check the worktree, or the range being pushed (the hook's local/remote sha arguments), never `git diff --cached`.
- The executable bit is lost on some checkouts and archives — the installer re-applies `chmod +x` on every run; re-run it after a fresh clone.
- shellcheck severity differs by gate: commit blocks errors only, push treats warnings as errors — encode both levels explicitly instead of one blanket setting.
