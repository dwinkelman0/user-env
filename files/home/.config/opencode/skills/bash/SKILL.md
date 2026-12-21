---
name: bash
description: Shell style guide for bash and zsh. Load when writing, editing, or reviewing shell scripts or shell/dotfile configs such as .zshrc, setup.sh, and other dotfiles — always load it before touching shell files. Also load the coding skill for cross-language conventions.
---

# Shell Style (bash & zsh)

Also load the coding skill for cross-language conventions.

## Interpreter

- Scripts target bash: start with `#!/usr/bin/env bash` (or `#!/bin/bash` where the repo already uses it) and use bash features freely (`[[ ]]`, arrays, `local`).
- Write POSIX sh only when the file is a `#!/bin/sh` script or is sourced by multiple shells; then drop bashisms (`[[ ]]`, arrays, `local`, `==` inside `[ ]`).

## Safety

- Always start scripts with `set -euo pipefail`.
- Use `[[ ]]` for conditionals, never `[ ]`, in bash and zsh files.
- Quote all variable expansions; pass arguments as `"$@"`.

OK — `if [[ -f "$cfg" ]]; then source "$cfg"; fi`

Not OK — `if [ -f $cfg ]; then . $cfg; fi` — unquoted expansion, `[ ]` in a bash file.

- Use `$(...)` for command substitution, never backticks.

OK — `now=$(date +%s)` on its own line so a failing `date` still trips `set -e`.

Not OK — capturing date output with legacy backticks instead of `$(...)`; they re-parse their contents and nest badly.

## Formatting

- Use 4-space indentation.
- Prefer `printf` over `echo` whenever the output needs format strings or escape sequences.

## Output

- Copy these helpers instead of assuming they exist; all levels print to stderr:

```bash
log()  { printf '\033[1;34mLOG\033[0m %s\n' "$*" >&2; }
ok()   { printf '\033[1;32mOK\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33mWARN\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31mERR\033[0m %s\n' "$*" >&2; }
```

- Write a script's real output and interactive messages to stdout; send logging, warnings, and errors to stderr via the helpers.

OK — `err "cannot reach $host"` keeps diagnostics out of parseable stdout.

Not OK — `echo "error: $host"` interleaved with the data a consumer pipes onward.

## zsh

- zsh never implicitly word-splits unquoted parameter expansions (globbing still happens) and arrays differ from bash (1-indexed; `$arr` spreads elements); quote anyway so snippets work in both shells.
- Word-motion binds use terminal escape sequences, as in this repo's `.zshrc`: `bindkey "^[[1;3C" forward-word` and `bindkey "^[[1;3D" backward-word` (Alt+Right / Alt+Left).
- `$WORDCHARS` lists characters treated as part of a word; the default includes `/` and `.`, so `backward-kill-word` swallows whole paths — trim `/` from it to kill one path component at a time.
- `.zshrc` is sourced by interactive zsh only: write zsh-native syntax, skip POSIX contortions, and never paste bash-only constructs (`shopt`, `declare -A`, `${var,,}`).

## Gotchas

- Unquoted expansions word-split in bash and glob in both shells: quote everything.
- Backticks re-parse their contents; `$()` nests safely.
- `local x=$(cmd)` masks the exit code of `cmd` — split it into `local x` then `x=$(cmd)`.
- The shebang determines the interpreter, never the file extension.
