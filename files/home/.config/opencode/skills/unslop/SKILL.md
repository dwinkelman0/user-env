---
name: unslop
description: Fine-grained cleanup pass that removes AI slop from finished work — narration comments, dead code, passthrough wrappers, over-abstraction, vacuous tests, and filler in generated prose, docs, READMEs, and commit messages. Load when the user says 'clean this up', 'polish this', 'unslop this', wants a diff cleaned before commit/review, or asks to strip slop without naming it.
---

# Unslop

Unslop is a cleanup pass, not a rewrite: minimal, behavior-preserving edits that subtract slop after the real work is done. It does not restructure — for deliberate structural change, load rework.

## When to run

- After finishing a feature, before commit or review, even unprompted: give the diff a once-over.
- On request, in any wording: "clean this up", "polish this", "unslop the README", "strip the slop from this changelog".
- On generated prose, docs, and commit messages the user calls rough, noisy, or padded.

Trigger liberally — the bar is much lower than rework's.

## When NOT to run

- Not during first-draft implementation of new behavior: create first, uninhibited; cleanup is a separate later pass.
- Not for structural refactoring — moving logic between modules, splitting concerns, redesigning interfaces. That is rework; unslop handles only the fine-grained slop within or around it.
- Not to hunt logic bugs or edge cases — that is a review's job. Unslop reports bugs it trips over; it does not fix them here.

## Firewall

- Never emit an authorship verdict. Report defects, not origin: the finding is "this comment restates the code", never "this looks machine-written".
- A slop marker is a routing hint, never a hard fail on style alone — confirm every candidate before editing.
- Severity (impact) is orthogonal to confidence (certainty); report both, never merged into one score. In code, only "this is not true" is HIGH severity: a nonexistent API, a docstring that contradicts behavior, a test that cannot fail. Ordinary slop is LOW severity — annoying, not broken.
- Never let the model gate its own rewrite: after applying fixes, re-run the deterministic checks (tests, lint, scanners) and let them decide.

## Scope

- Default to the current change: unstaged plus staged diff. For a branch or PR, diff against merge-base/HEAD instead.
- A named path or a repo-wide pass only on explicit request.
- If the user asks only to review or audit, run report-only: findings and proposed fixes, no edits.

## Taxonomy

Tell → Fix per area. `references/patterns.md` holds concrete Before/After examples — read it when you need them for a flagged pattern, not before scanning.

### Code comments

- Restating the obvious, line-by-line narration → delete the comment.
- Change-narrating or excuse comments ("Added X", "simplified for brevity") → delete; git already records the change.
- Decorative separators and emoji banners → delete.
- Vague TODOs with no owner or next action → delete, or make them specific.
- Signature-echo docstrings that restate the name and parameters → delete, or say what a caller needs to know.

OK — `# Retry with backoff: the API returns 429 under burst load.`
Not OK — `# Loop over the users and process each one.`

### Code patterns

- Passthrough or identity wrappers → inline the call at its site.
- Interface, factory, or config with a single implementation → collapse to the concrete type.
- Defensive error-swallowing: empty or log-only catch, a try wrapper around code that cannot fail → let the error propagate.
- Leftover debug logging → delete.
- Dead code: unused imports and exports, commented-out blocks → delete outright.
- Generic names in scope (data, result, utils, helper, manager) → rename to what the thing means.

### Tests

- Tests that cannot fail, or assert only "no exception" → add the missing assertion, or delete and let coverage confirm nothing was lost.
- Setup or builder helpers used exactly once → inline them.

### Prose, docs, commits

- Throat-clearing openers and summary-recap endings → cut to the claim.
- Filler that could move unchanged to any other project → delete.
- Stock vocabulary (delve, testament, leverage-as-use) and tricolons → plain wording.
- Binary contrasts ("it's not just X, it's Y") and hedging stacks → state the claim once.
- Superficial trailing -ing clauses → drop the clause.
- Formatting slop — emoji headings, bold sprinkling, bullet-soup → plain paragraphs where prose reads better.

## Confirmation tests

Run each candidate through the matching test before editing:

- Load-bearing test (code): delete the comment, wrapper, try-except, test, or interface, then name what broke. Nothing broke → the finding is real. Something broke → keep it and note why.
- Purpose test (comments and abstractions): what does this serve? If the answer is only "the code" or "cleanliness", delete.
- Portability test (prose): could the sentence move unchanged to another person or product? Then it is filler.

## Workflow

1. Scan the scope; list candidates as file:line with the pattern name.
2. Confirm each candidate; record every dismissal and why.
3. Apply the minimal fix per confirmed finding — the smallest edit that removes the slop. Report-only mode stops here.
4. Re-run tests, lint, and scanners over the touched files; the deterministic checks decide.
5. Rescan the edited regions once — subtracting slop can expose more.

Behavior must not change. If a cleanup would change behavior, stop and report instead.

## Report

- Findings as `file:line — pattern name` with a one-line tell and fix.
- Counts: "N reported, M confirmed/applied, K dismissed".
- Notable keeps: candidates that survived the tests, with the reason they are load-bearing.

## Gotchas

- No authorship verdicts, even as a joke.
- Subtract, don't add: never replace one stock style with another.
- A logic bug found mid-pass is reported for a separate fix, never silently fixed inside a cleanup.
- Leave strong, idiomatic, human writing alone, even where it breaks a pattern rule.
- Ration em-dashes in prose output: at most about two per paragraph.
