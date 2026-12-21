# Unslop pattern examples

Load this file only when applying fixes for a pattern the scan already flagged — it is a lookup table, not required reading for running the pass. Each entry gives the Tell, a minimal Before → After, and a Keep for the common false positive that survives the confirmation tests.

## Code comments

### Restating-the-obvious comment

Tell: narrates the line below it.
Before: `# Increment the counter by one` above `counter += 1`.
After: delete the comment.
Keep: `# Counter wraps at 7: the register is 3 bits.` — explains why, passes the purpose test.

### Change-narrating or excuse comment

Tell: describes the edit, not the code.
Before: `// Changed to retry 3 times`, `# Simplified for brevity`.
After: delete; git records the change.
Keep: `// Retry count raised to 3 after production 429s (incident 2026-11-02).` — adds information, not narration.

### Decorative separator or emoji banner

Tell: `# ===== Helpers =====`, `## 🚀 Quick Start 🚀`.
After: delete, or demote to a plain heading a table of contents can use.

### Vague TODO

Tell: no owner, no next action.
Before: `// TODO: fix this later`, `# HACK: don't like this`.
After: delete, or convert to the concrete task: `// TODO(dwinkelman): drop the fallback once API v2 ships (#412).`

### Signature-echo docstring

Tell: restates the name, parameters, and return type the signature already states.
Before: `def get_length(s): """Get the length. Args: s: the string. Returns: the length."""`
After: delete, or state what a caller needs: `"""Length in code points, not bytes — use for display truncation."""`

## Code patterns

### Passthrough wrapper

Tell: the body only calls another function with the same arguments.
Before: `def find_user(id): return db.find_user(id)`
After: inline `db.find_user(id)` at the call site(s) and delete the wrapper.
Keep: a wrapper that adds a default, normalizes an error, or marks a public API boundary — the load-bearing test names what breaks without it.

### Interface with one implementation

Tell: a trait, base class, or factory with a single implementation and no second one on the horizon.
Before: `UserStore` interface implemented only by `SqliteUserStore`, plus a factory returning it.
After: use the concrete type directly; re-introduce the abstraction when a second implementation appears.
Keep: an interface mandated by an external contract or a test seam that is actually exercised.

### Defensive error-swallowing

Tell: `except: pass`, log-and-continue, or a try wrapper around code that cannot raise.
Before: `try: save(cfg) except Exception: logger.warning("save failed")` where a failed save corrupts the next run.
After: let the exception propagate; catch only the specific error you can handle, at the level that can respond.

### Leftover debug logging

Tell: prints and logs from development that are not part of the program's output contract.
Before: `console.log("here1")`, `# print(f"{rows=}")`.
After: delete. Keep structured logs that are part of normal operation.

### Dead code

Tell: unused imports and exports, commented-out blocks, functions with no callers.
Before: `import os` never referenced; a commented-out `old_parse`.
After: delete outright — version control preserves it.
Keep: an exported symbol in a published API contract, even with zero in-repo callers.

### Generic name

Tell: data, result, utils, helper, manager where a specific name exists.
Before: `result = process(data)`.
After: `users = parse_raw_rows(rows)` — name the thing and the verb. Rename only inside the cleanup's scope; repo-wide renames are a mechanical change, not unslop.

## Tests

### Assertion-free test

Tell: the test cannot fail, or asserts only "no exception".
Before: `def test_save(): save({"a": 1})  # smoke test`
After: add the real assertion (`assert stored["a"] == 1`), or delete and let coverage confirm nothing was lost.
Keep: a smoke test that pins "the binary launches" — it fails when the launcher breaks, so it is load-bearing.

### Single-use test helper

Tell: a setup or builder helper used by exactly one test.
Before: `make_user_with_default_settings()` called once.
After: inline it into that test.

## Prose, docs, commits

### Throat-clearing opener

Tell: the first sentence could open any document on earth.
Before: "In today's rapidly evolving landscape, effective documentation is more important than ever."
After: start at the claim: "This guide migrates existing deployments from API v1 to v2."

### Summary-recap ending

Tell: the last paragraph restates the intro without adding information.
Before: "In conclusion, these best practices, taken together, pave the way for robust solutions."
After: delete the paragraph; end on the last real content.

### Portability filler

Tell: the sentence could move unchanged to any other person, product, or README; includes superficial trailing -ing clauses.
Before: "The parser validates input, ensuring correctness."
After: "The parser validates input." Delete praise like "a testament to clean code" or replace it with the project-specific fact that earned it.

### Stock vocabulary and tricolons

Tell: delve, testament, leverage-as-use; "robust, scalable, and maintainable".
Before: "Let's delve into how we leverage caching."
After: "How caching is used here:" — plain verbs, and two items unless three are genuinely distinct.

### Binary contrast

Tell: "it's not just X, it's Y" where Y alone is the point.
Before: "This isn't just a linter — it's a philosophy."
After: state Y: "The linter also enforces the repo's comment rules."

### Hedging stack

Tell: "might perhaps potentially" where the writer knows the answer.
Before: "This could possibly in some cases improve performance."
After: "This improves performance." Keep real uncertainty, cut performed uncertainty.

### Formatting slop

Tell: emoji headings, bold sprinkled mid-sentence, bullet-soup where a paragraph reads better, em-dash pileups.
Before: a 9-bullet list of one-word items under "## 🚀 Quick Start 🚀".
After: a plain heading and a short paragraph; bullets only for genuinely parallel, standalone items; at most about two em-dashes per paragraph.
