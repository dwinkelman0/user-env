#!/bin/bash
set -euo pipefail

# Install version-controlled git hooks from <root>/.hooks into <root>/.git/hooks
# via relative symlinks (.git/hooks/<name> -> ../../.hooks/<name>).
# Idempotent: safe to re-run; refreshes symlinks and re-applies the executable
# bit. Refuses to clobber a real (non-symlink) file in .git/hooks/.

log()  { printf '%s\n' "$1"; }
ok()   { printf 'OK: %s\n' "$1"; }
warn() { printf 'warn: %s\n' "$1" >&2; }
err()  { printf 'error: %s\n' "$1" >&2; }

usage() {
    printf 'usage: install-hooks.sh [repo-root]\n' >&2
    printf '  repo-root  defaults to the toplevel of the repo containing cwd\n' >&2
    printf '  installs <root>/.hooks/{pre-commit,pre-push[,commit-msg]} into <root>/.git/hooks/\n' >&2
}

case "${1:-}" in
    -h|--help) usage; exit 0 ;;
esac

root="${1:-}"
if [[ -z "$root" ]]; then
    root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
fi
if [[ -z "$root" ]]; then
    err "not inside a git repository; pass a repo-root argument"
    usage
    exit 1
fi
if [[ ! -d "$root/.hooks" ]]; then
    err "no .hooks directory in: $root"
    err "expected <root>/.hooks/pre-commit and/or pre-push to exist"
    exit 1
fi
hooks_dir="$root/.hooks"

git_dir="$(git -C "$root" rev-parse --git-dir 2>/dev/null || true)"
if [[ -z "$git_dir" ]]; then
    err "$root is not a git repository"
    exit 1
fi
# Resolve a relative git-dir (e.g. ".git") against the repo root.
if [[ "$git_dir" != /* ]]; then
    git_dir="$root/$git_dir"
fi
if [[ "$git_dir" != "$root/.git" ]]; then
    warn "git dir is $git_dir, not $root/.git; relative hook targets may not resolve"
fi
mkdir -p "$git_dir/hooks"

# Hooks to install: the two gates, plus commit-msg when the repo ships one.
hook_names=(pre-commit pre-push)
if [[ -f "$hooks_dir/commit-msg" ]]; then
    hook_names+=(commit-msg)
fi

installed=0
for name in "${hook_names[@]}"; do
    src="$hooks_dir/$name"
    if [[ ! -f "$src" ]]; then
        log "skip: $src not present"
        continue
    fi
    chmod +x "$src"
    dest="$git_dir/hooks/$name"
    if [[ -e "$dest" && ! -L "$dest" ]]; then
        err "$dest exists and is not a symlink; refusing to clobber it"
        err "remove it (or move it into $hooks_dir) and re-run"
        exit 1
    fi
    if [[ -L "$dest" ]]; then
        rm "$dest"
        ok "removed stale symlink: $dest"
    fi
    ln -s "../../.hooks/$name" "$dest"
    ok "installed: $dest -> ../../.hooks/$name"
    installed=$((installed + 1))
done

if [[ "$installed" -eq 0 ]]; then
    warn "no hooks found in $hooks_dir (expected pre-commit and/or pre-push)"
fi

# Suggested tools for the format/lint/test gates; probe and warn only.
suggested=(
    "shfmt:shfmt (shell formatting)"
    "shellcheck:shellcheck (shell linting)"
    "ruff:ruff (Python format + lint)"
    "prettier:prettier (JS/TS/JSON/Markdown formatting)"
    "jq:jq (JSON formatting)"
    "taplo:taplo (TOML formatting)"
    "yq:yq (YAML formatting)"
    "cargo:cargo (Rust fmt/clippy/test)"
    "pytest:pytest (Python tests)"
    "npm:npm (JS/TS tests via npm test)"
    "go:go (Go tests)"
)
missing=0
for entry in "${suggested[@]}"; do
    tool="${entry%%:*}"
    desc="${entry#*:}"
    if ! command -v "$tool" >/dev/null 2>&1; then
        warn "missing suggested tool: $desc"
        missing=$((missing + 1))
    fi
done
if [[ "$missing" -gt 0 ]]; then
    log "$missing suggested tool(s) missing; hooks will warn and skip those checks"
fi

ok "done: $installed hook(s) installed into $git_dir/hooks"
