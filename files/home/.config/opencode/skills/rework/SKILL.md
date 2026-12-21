---
name: rework
description: Code refactoring goals and patterns. Load when refactoring, cleaning up, restructuring code, or removing dead code — even for prompts that never say refactor, like 'clean this up'.
---

# Rework

Load the coding skill too — it governs scope and naming; use this skill only for deliberate restructuring.

For fine-grained cleanup within or instead of a rework — narration comments, wrappers, dead code, generated prose — load unslop; it triggers more liberally. Rework handles structural change; unslop handles the slop around it.

## Preserve behavior

- A rework changes structure, not behavior: run the existing tests before and after the rework, and require identical results.

## Correct abstraction boundaries

- Put logic at the level where it belongs: orchestration up top, details pushed down.
- A caller should not reach through an abstraction to manipulate its internals.
- When a function needs intimate knowledge of another module's data structures, move the behavior next to the data.

OK — behavior lives with the data it operates on.

Not OK — a caller unpacking another module's internals to make a decision for it.

## Remove vestigial functionality

- Delete flags, options, and branches that exist for a past requirement nobody holds anymore.
- When a parameter is always passed the same value, inline it and drop the parameter.
- Prefer deleting a compatibility shim over extending it.

## Remove change-narrating comments

- Delete comments that describe what changed instead of adding genuinely new information.
- A comment should explain why something surprising is correct, not narrate the edit history; git already records that.

OK — `// Retry with backoff: the API returns 429 under burst load.`

Not OK — `// Changed to retry 3 times`, `// Refactored for cleanup`, `// Updated logic`.

## Reuse at N=3, or N=2 with a compelling reason

- Extract a shared helper on the third duplication (N=3).
- At N=2, extract only with a compelling reason: the logic is subtle, the copies must stay in sync, or the duplication is certain to spread.
- Name the helper after what it means, not after the two call sites it happens to serve.

## Reduce conditional logic

- Replace flag parameters and `if/else` chains with separate functions, polymorphism, or lookup tables where they clarify intent.
- Use guard clauses and early returns for preconditions and error exits; when both branches are real outcomes, use `if-else` (the coding skill's rule).
- Prefer exhaustive handling (match/switch with no default-swallowing) over chains of loosely related conditions.

OK — two small functions, `render_empty` and `render_rows`, instead of one function switching on `is_empty` throughout.

Not OK — a boolean parameter that toggles half the behavior of a function.

## Single-concern units

- Each module, class, or function owns one concern; split it when it accumulates unrelated responsibilities.
- Group functions by the state they share; disjoint state is a signal to split.
- Keep the public surface minimal: expose what callers need, hide the rest.

## Delete dead code paths

- Remove unreachable branches, unused functions, and commented-out code outright.
- Do not leave dead code "just in case"; version control preserves it if it is ever needed.
- After deleting, remove the now-unused imports, parameters, and tests that only covered the dead path.

## Prefer explicit over clever

- Choose straightforward code a new reader can follow over a compact trick.
- Avoid metaprogramming, implicit magic, and overloaded meanings when a plain function or explicit argument works.
- Cleverness must pay for itself in a measurable reduction of real duplication or risk; otherwise spell it out.

## Gotchas

- N=2 extraction needs a compelling reason you can name out loud — subtle, must-stay-in-sync, or certain-to-spread duplication — not just "it appears twice".
- Do not rewrite or reflow comments in code you are not otherwise changing.
- Mechanical renames and reformatting are not rework; do not reach for this skill for them.
- If a test fails after a rework, either the rework changed behavior (fix the code) or the test pinned the old structure (update it deliberately) — never silently bend the test to match.
