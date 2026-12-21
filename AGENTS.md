# user-env

Personal dotfiles repository. Shell configs and opencode configuration are version-controlled here and symlinked into `$HOME` via `setup.sh`.

## Structure

- `files/home/` — dotfiles that get symlinked into `$HOME`
  - `.vimrc`, `.tmux.conf`, `.zshrc` — shell/editor configs
  - `.config/opencode/` — global opencode config and skills (AGENTS.md, skills, and `opencode.json` are symlinked via the table in `setup.sh`)
  - `.local/bin/` — user-facing CLI tools symlinked into `$HOME/.local/bin` (e.g. `opencode-cost`)
- `src/` — utility scripts (e.g. `find-bash.sh`)
- `setup.sh` — main entry point; fetches latest, creates symlinks

### opencode plugins

Plugins are declared in `files/home/.config/opencode/opencode.json` under the `"plugins"` key, using opencode's native package mechanism (e.g. `opencode-model-router`, unpinned). The repo is the source-of-truth via the symlink created by `setup.sh`; edit `opencode.json` to add, remove, or pin plugins.

The older `ocx` installer and the `kdco/worktree` plugin have been retired — `kdco/worktree` was V1-only and has no V2 port. The `~/.config/opencode/plugins/` directory may still contain legacy unmanaged files from before the migration; do not add new files there. Let `opencode.json` own plugin installation.

### Conversation journal

`files/home/.local/bin/ai-journal` captures the user's thoughts from AI-assistant sessions in `~/.local/share/ai-journal/journal.jsonl` (override with `$AI_JOURNAL`). The goal is a contemporaneous record of what the user was thinking, in one place, not a faithful session trace. Each line has `ts`, `harness`, `session`, `cwd`, `role`, `text`. User messages are kept verbatim and written the moment they are sent. Each turn's assistant text becomes one entry and, if longer than 300 characters, is summarized by `claude -p` (brief for routine instruction turns, more detailed when the reply explains something) (role `assistant_summary`; set `$AI_JOURNAL_MODEL` to change the model). Tool calls and results are left out. Claude Code calls it through hooks in `~/.claude/settings.json`: `UserPromptSubmit` runs `"$HOME/.local/bin/ai-journal" claude-prompt`, and `Stop` and `SessionEnd` run `"$HOME/.local/bin/ai-journal" claude-hook`, which hands the work to a detached background worker so turns don't wait on summarization. `AI_JOURNAL_CHILD=1` marks the journal's own summarizer sessions (the Claude Code hooks and the OpenCode plugin both check it) so they don't recurse. That settings file is not managed by this repo, so add the hooks by hand on a new machine. Other tools can pipe JSONL or plain text into `ai-journal append --harness <name>`. OpenCode is covered by a plugin at `files/home/.config/opencode/plugins/ai-journal/server.ts` (registered in `opencode.json` plugins, symlinked by `setup.sh`) that hooks the user prompt via `ai-journal opencode-prompt` and flushes turns on session idle via `ai-journal opencode-turn`.

## Commits

Commit subjects start with a bracketed area prefix naming the component changed, e.g. `[opencode]`, `[claude]`, `[vscode]`, `[zshrc]`, `[tmux-colors]` followed by an imperative summary.
Use `[opencode]` for opencode config, skills, plugins and permissions (including a harness-specific ai-journal change, e.g. `[opencode] Add AI journal` or `[claude] Refine journal feature`).
Use the component's own name for a standalone tool or dotfile, e.g. `[tmux-colors]` for that local-bin script, `[zshrc]`/`[.zshrc]` for the zshrc file, `[ai-journal]` for changes to the ai-journal script itself.
When a change spans areas, pick the primary area (the one the commit is really about) rather than combining prefixes.

## Running

```bash
./setup.sh
```

### What setup.sh does

1. **Bash version check** — If running under Bash < 4, re-execs itself under a modern Bash found by `src/find-bash.sh` (checks Homebrew paths first, then system).
2. **Git auto-update** — Fetches from origin and fast-forwards `origin/main` if the working tree is clean. Warns and skips if dirty or if HEAD isn't in main's history.
3. **Symlink creation** — Creates symlinks from `files/home/*` into `$HOME`. Handles existing destinations carefully:
   - Skips if the symlink is already correct.
   - Replaces existing symlinks that point within the repo.
   - Errors if a non-symlink file exists at the destination (refuses to overwrite).
   - Errors if a symlink points outside the repo.

## Symlink targets

The table in `setup.sh` is the source-of-truth.

## Adding a new opencode skill

1. Create `files/home/.config/opencode/skills/<name>/SKILL.md` with `name` and `description` frontmatter.
2. Add a `["$HOME/.config/opencode/skills/<name>/SKILL.md"]="files/home/.config/opencode/skills/<name>/SKILL.md"` entry to the symlink table in `setup.sh`.
3. Run `./setup.sh` so the symlink is created.
4. Tell the user to quit and restart opencode for the skill to load.

Do not create symlinks or config files inside `~/.config/opencode/` directly; the repo is the source of truth.
