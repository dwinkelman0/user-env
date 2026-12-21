---
name: test-coverage
description: Unit and integration test coverage principles. Load when writing, reviewing, or pruning tests.
---

# Test Coverage

Be stingy with coverage: skip tests for simple code with a high probability of working — a passing test there documents nothing you could not verify by reading the code. Spend coverage where breakage is likely or costly, and bind each test tightly to the unit it tests.

## Match the phase, not your appetite

Effort scales with a codebase's maturity:

- Phase 1 (early): a handful of medium-complexity tests that exercise the happy path and prove the core pieces wire together.
- Phase 2 (starting to lock down): high-complexity, integrative tests that cover interactions across modules.
- Phase 3 (mature): cover every little edge case, including error paths and boundary conditions.

## Skip trivial and transparent code

- Skip wrappers that add no assumptions or mutations: pure delegation, pass-through overloads, constructors that only assign fields.
- Skip getters, setters, and simple accessors with no logic worth asserting.
- Skip transparent code: fits on one screen, simple, does what its name implies, and is widely consumed so other tests exercise it incidentally.

OK — no dedicated test for `get_name` returning `self.name`, or for `format_user` that only interpolates already-tested fields.

Not OK — leaving a hand-rolled parser untested because a thin wrapper around it is covered.

## Test functionality resting on assumptions likely to evolve

- Explicitly test behavior that depends on assumptions likely to change: ordering, string formats, boundary values, error mappings, retry and timeout policy.
- Each such test pins one assumption so breakage surfaces as a failing test, not a silent behavior change.
- When the assumption changes deliberately, update the test alongside the code.

OK — asserting the exact retry count and backoff for a flaky downstream call.

Not OK — asserting the exact wording of a user-facing message that churns weekly.

## Cover hot and warm branches only

- Cover hot branches (the paths production takes most) and warm branches (likely failure modes, meaningful alternatives); skip cold edges unless the phase demands it.
- When coverage is scarce, prioritize paths your change touched, then user-facing and error paths, then the rest.
- One test per behavior; no overlapping tests that fail for the same reason.

OK — `parse_input` tests for the happy path, one malformed input, and one boundary value.

Not OK — ten near-identical parametrizations of the same malformed-input path.

## Keep integration tests light and high-value

- Apply the same principles at integration scope: test likely-to-break seams (schema migrations, API contracts, queue and job wiring) and hot-path end-to-end flows.
- Prefer one test proving the pieces wire together over many tests re-proving unit-covered logic through the full stack.
- Avoid drowning in low-value tests for low-value or low-probability failure modes; delete integration tests that only ever fail for the same reason as a cheaper unit test.

## Gotchas

- Do not test framework or library code; test your code's contract with it.
- A flaky test is telling you something: fix it or delete it, never paper over it with retries.
- Test behavior and contracts, not implementation details; use the assumptions section to decide what deserves pinning.
