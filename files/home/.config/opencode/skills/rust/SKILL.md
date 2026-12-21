---
name: rust
description: Rust style guide and conventions. Load when writing, editing, or reviewing Rust code.
---

Note: also load the coding skill.

# Rust Style

## Use Clap for CLIs

Build command-line interfaces with the `clap` crate (derive API where practical) instead of hand-rolled argument parsing.

## Prefer imports over fully qualified names

Import with `use` and refer to items by their short name (`use std::fmt::Debug;` then just `Debug`). Use a fully qualified path only to disambiguate — two in-scope items clash after import, or the qualified form makes a call site meaningfully clearer.

## Prefer functional style over imperative

Favor iterators and combinators (`map`, `filter`, `fold`, `collect`) over explicit mutable loops and accumulators. Reserve imperative loops for cases that are genuinely clearer that way.

## Async

Tokio is the default async runtime. Do not hand-roll executors or pick async-std.

## No unsafe

- Do not use `unsafe` blocks or functions.
- Escape hatch: only when an external API forces it, with explicit user or maintainer justification and a `// SAFETY:` comment stating the invariants that make the operation sound.

OK — a `// SAFETY:` comment naming the invariant (e.g. the pointer came from `Box::into_raw` and is not aliased) above a forced block.

Not OK — `unsafe` to dodge the borrow checker or paper over a mismatched API.

## Idiomatic Rust

- Use `?` for fallible code; `expect` with a message when a panic is genuinely the intended behavior. `unwrap()` is for tests only.
- Combinator rule: use `map` / `and_then` / `ok_or` / `?` when only one side (Ok/Err or Some/None) needs handling beyond a one-liner; use an exhaustive `match` when both sides carry real logic.

OK — `let id = row.ok_or_else(|| ParseError::new(input))?;` handles only the missing case.

Not OK — a manual `match` whose `Err` arm is the only real logic wrapped around a trivially-mapped `Ok`.

- Use `let-else` to bind and bail early; use `if let` / `match` instead of defensive nesting.
- Borrow by default: take `&str` / `&[T]` parameters rather than owned types; clone only when independent ownership is truly required.
- Prefer a function reference (`Into::into`, `MyStruct::method`) over a forwarding lambda like `|x| x.into()`.

## Dependencies

Use `serde` (derive `Serialize`/`Deserialize`) for any serialization or deserialization. Never hand-write JSON parsing.

## Observability

Use `tracing` (spans, field recording) instead of `println!` for behavior you'll need to debug.

## Error handling

If the errors are well-defined and demanded by the domain, model them with an error enum (e.g. `thiserror`-derived). Otherwise — for file IO, network, tokio, and other off-the-shelf failures — use `anyhow::Result`. Don't invent enums around errors you don't control.

## Project hygiene

- Rust repos should carry git hooks for fmt/clippy; the git-hooks skill owns the hook semantics and scripts (preferably through hook-kit: `vendor/hook-kit` submodule + `hk.pkl` shared gates).
- Rust specifics: `cargo fmt` on pre-commit (autofix), `cargo clippy --all-targets -- -D warnings` on pre-push.
- Code must be `cargo fmt` clean and clippy-warning-free; run both before finishing.

## Gotchas

- `unwrap()` only in tests — reach for `?`, or `expect` with a why-it-can't-fail message.
- Fully qualified paths are a disambiguation tool, not a style — default to `use` plus short names.
- Iterator chains: break into named steps once they exceed ~3 transformations or need side effects mid-chain.
