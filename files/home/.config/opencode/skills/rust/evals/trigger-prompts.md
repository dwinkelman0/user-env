# Trigger prompts — rust

## Should trigger

- "Fix this cargo project: clippy complains about needless_range_loop in parser.rs."
- "Add a --json output flag to the CLI."
- "Refactor the error handling from String errors to anyhow."
- "Why does my tokio shutdown hang with tasks still running?"
- "Review this PR — it wraps the libgit2 FFI calls in an unsafe block."
- "The iterator chain in loader.rs is unreadable; clean it up."

## Should not trigger

- "Set up GitHub Actions to run cargo test on every PR." (CI config, not Rust code)
- "Add rust-analyzer check settings to my Neovim config." (editor config)
- "Write a shell script to cross-compile the binary for ARM." (bash skill)
- "Bump the version in Cargo.toml to 1.2.0 for the release." (release chores)
- "Explain git merge vs rebase for the team wiki." (git workflow)
