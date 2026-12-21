#!/bin/bash
set -euo pipefail

RED='\033[91m'
GREEN='\033[92m'
YELLOW='\033[93m'
GREY='\033[90m'
RESET='\033[0m'

log()   { printf "${GREY}%s${RESET}\n" "$1"; }
ok()    { printf "${GREEN}%s${RESET}\n" "$1"; }
warn()  { printf "${YELLOW}%s${RESET}\n" "$1" >&2; }
err()   { printf "${RED}%s${RESET}\n" "$1" >&2; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Re-exec under a modern bash if the current one is too old
if [[ "${BASH_VERSION%%.*}" -lt 4 ]]; then
    BASH="$("$SCRIPT_DIR/src/find-bash.sh")"
    exec "$BASH" "$0" "$@"
fi

cd "$SCRIPT_DIR"
cwd="$(pwd)"

# shellcheck disable=SC2034 # consumed indirectly via install_symlinks nameref
declare -A HOME_SYMLINKS=(
    ["$HOME/.vimrc"]="files/home/.vimrc"
    ["$HOME/.tmux.conf"]="files/home/.tmux.conf"
    ["$HOME/.zshrc"]="files/home/.zshrc"
)

# shellcheck disable=SC2034 # consumed indirectly via install_symlinks nameref
declare -A OPENCODE_SYMLINKS=(
    ["$HOME/.config/opencode/AGENTS.md"]="files/home/.config/opencode/AGENTS.md"
    ["$HOME/.config/opencode/opencode.json"]="files/home/.config/opencode/opencode.json"
    ["$HOME/.config/opencode/skills/bash/SKILL.md"]="files/home/.config/opencode/skills/bash/SKILL.md"
    ["$HOME/.config/opencode/skills/bash/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/bash/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/coding/SKILL.md"]="files/home/.config/opencode/skills/coding/SKILL.md"
    ["$HOME/.config/opencode/skills/coding/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/coding/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/rework/SKILL.md"]="files/home/.config/opencode/skills/rework/SKILL.md"
    ["$HOME/.config/opencode/skills/rework/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/rework/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/rebase/SKILL.md"]="files/home/.config/opencode/skills/rebase/SKILL.md"
    ["$HOME/.config/opencode/skills/rebase/scripts/check-prereqs.sh"]="files/home/.config/opencode/skills/rebase/scripts/check-prereqs.sh"
    ["$HOME/.config/opencode/skills/rebase/scripts/check-finish.sh"]="files/home/.config/opencode/skills/rebase/scripts/check-finish.sh"
    ["$HOME/.config/opencode/skills/rebase/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/rebase/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/rust/SKILL.md"]="files/home/.config/opencode/skills/rust/SKILL.md"
    ["$HOME/.config/opencode/skills/rust/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/rust/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/test-coverage/SKILL.md"]="files/home/.config/opencode/skills/test-coverage/SKILL.md"
    ["$HOME/.config/opencode/skills/test-coverage/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/test-coverage/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/opencode-config/SKILL.md"]="files/home/.config/opencode/skills/opencode-config/SKILL.md"
    ["$HOME/.config/opencode/skills/opencode-config/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/opencode-config/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/git-hooks/SKILL.md"]="files/home/.config/opencode/skills/git-hooks/SKILL.md"
    ["$HOME/.config/opencode/skills/git-hooks/scripts/install-hooks.sh"]="files/home/.config/opencode/skills/git-hooks/scripts/install-hooks.sh"
    ["$HOME/.config/opencode/skills/git-hooks/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/git-hooks/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/skills/unslop/SKILL.md"]="files/home/.config/opencode/skills/unslop/SKILL.md"
    ["$HOME/.config/opencode/skills/unslop/references/patterns.md"]="files/home/.config/opencode/skills/unslop/references/patterns.md"
    ["$HOME/.config/opencode/skills/unslop/evals/trigger-prompts.md"]="files/home/.config/opencode/skills/unslop/evals/trigger-prompts.md"
    ["$HOME/.config/opencode/opencode-model-router.overrides.jsonc"]="files/home/.config/opencode/opencode-model-router.overrides.jsonc"
    ["$HOME/.config/opencode/cli.json"]="files/home/.config/opencode/cli.json"
    ["$HOME/.config/opencode/plugins/ai-journal"]="files/home/.config/opencode/plugins/ai-journal"
)

# shellcheck disable=SC2034 # consumed indirectly via install_symlinks nameref
declare -A LOCAL_BIN_SYMLINKS=(
    ["$HOME/.local/bin/opencode-cost"]="files/home/.local/bin/opencode-cost"
    ["$HOME/.local/bin/tmux-colors"]="files/home/.local/bin/tmux-colors"
    ["$HOME/.local/bin/ai-journal"]="files/home/.local/bin/ai-journal"
)

# VS Code user keybindings. The repo copy is strict JSON (no comments).
# It binds Ctrl+= to workbench.action.navigateForward, the opposite of
# Ctrl+- (navigateBack).
# shellcheck disable=SC2034 # consumed indirectly via install_symlinks nameref
declare -A VSCODE_SYMLINKS=(
    ["$HOME/Library/Application Support/Code/User/keybindings.json"]="files/home/.config/vscode/keybindings.json"
)

# Install symlinks defined in a table (a path map of dest -> repo-relative target).
# Fails the run if anything cannot be resolved, but processes the whole table.
install_symlinks() {
    local -n table="$1"
    local failed=0
    local dest target link_target
    for dest in "${!table[@]}"; do
        target="${table[$dest]}"
        mkdir -p "$(dirname "$dest")"
        if [[ -e "$dest" || -L "$dest" ]]; then
            if [[ -L "$dest" ]]; then
                link_target="$(readlink "$dest")"
                if [[ "$link_target" == "$cwd/$target" ]]; then
                    log "Symlink already correct: $dest -> $target"
                    continue
                fi
                case "$link_target" in
                    "$cwd"/*)
                        rm "$dest"
                        ok "Replaced existing symlink: $dest"
                        ;;
                    *)
                        err "error: $dest is a symlink but does not point within this repo: $link_target"
                        failed=1
                        continue
                        ;;
                esac
            else
                err "error: $dest already exists and is not a symlink."
                failed=1
                continue
            fi
        fi
        ln -s "$cwd/$target" "$dest"
        ok "Created symlink: $dest -> $target"
    done
    return "$failed"
}

log "Fetching from origin..."
git fetch origin

if git diff --quiet && git diff --cached --quiet; then
    current_branch="$(git rev-parse --abbrev-ref HEAD)"
    if [[ "$current_branch" == "main" || "$current_branch" == "master" ]]; then
        if git merge-base --is-ancestor HEAD origin/main; then
            head_commit="$(git rev-parse HEAD)"
            origin_commit="$(git rev-parse origin/main)"
            if [[ "$head_commit" == "$origin_commit" ]]; then
                ok "Already up to date"
            else
                git merge --ff-only origin/main
                ok "Fast-forwarded to latest origin/main"
            fi
        else
            warn "HEAD is not in main's history, skipping update"
        fi
    else
        warn "Not on main/master (on $current_branch), skipping update"
    fi
else
    warn "Working tree has uncommitted changes, skipping update"
fi

# ocx/worktree removed - V2 uses native plugins/worktree

failed=0

install_symlinks HOME_SYMLINKS || failed=1
install_symlinks OPENCODE_SYMLINKS || failed=1
install_symlinks LOCAL_BIN_SYMLINKS || failed=1
install_symlinks VSCODE_SYMLINKS || failed=1

if [[ $failed -eq 1 ]]; then
    err "Some symlinks failed to create"
    exit 1
fi
