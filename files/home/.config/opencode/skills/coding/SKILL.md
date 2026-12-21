---
name: coding
description: General-purpose coding conventions and naming rules for any language. Load for nearly all code writing, editing, and reviewing, combined with the relevant language skill (rust, bash).
---

# Code Style

This skill is the cross-cutting preference layer for code work in any language. Language-specific skills (rust, bash) govern language mechanics and win on conflict about mechanics; this skill wins on naming, scope, and style.

## Function and method names are imperative verbs

Every function or method name must be an imperative verb or verb phrase, never a bare noun. Apply the rule in any language's casing, e.g. `get_length` / `getLength`.

OK — imperative verbs and verb phrases:

- `get_length`, `find_user`, `initialize`, `send`, `run`, `parse_input`, `compute_total`, `load_config`

Not OK — bare nouns:

- `length`, `count`, `action`, `price`, `total`, `config`

Bare nouns are fine for variables and parameters.

## Boolean-returning functions are predicates

Functions that return a boolean should be named with `is_…`, `has_…`, `can_…`, or `should_…` so they read as assertions:

- `is_valid`, `has_children`, `can_edit`, `should_retry`

## Prefer if-else when the first branch returns

When the `if` branch returns, use `if-else` for the alternative instead of falling through to code after the `if`; it makes the two mutually exclusive paths explicit. Guard clauses and early returns are for preconditions and error exits, not for choosing between two real outcomes.

OK:

- `if valid: return value / else: return default`

Not OK — fallthrough hides the second path:

- `if valid: return value / return default`

## Practices

Changes should reflect the scope and complexity of the task at hand.

Do not opportunistically change or refactor unless doing so leads to a cleaner final result.

Readability is the most important characteristic of well-written code.

- Avoid long functions.
- Use abstractions like traits and structs to clarify contract surfaces.
- Do not re-explain clear code with comments. Use docstrings sparingly.
- Do not add guards for hypothetical correctness concerns that are unlikely in any practical usage: bounds-checking an index the runtime will catch anyway, or guarding numeric overflow that cannot occur for the actual input ranges.

## Testing

For testing depth, phases, and what to test, follow the test-coverage skill.

## Gotchas

- Re-explaining clear code in comments wastes tokens; comment why, not what.
- Do not opportunistically refactor adjacent code — load the rework skill for deliberate restructuring.
- Do not run unslop-style cleanup while implementing new behavior — create first, uninhibited; unslop is a separate cleanup pass afterwards.
- Unsure whether a guard is hypothetical? Check the callers and existing tests before adding it.
