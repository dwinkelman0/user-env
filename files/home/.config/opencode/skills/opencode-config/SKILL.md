---
name: opencode-config
description: OpenCode global config for this machine — permissions, plugins, skills, and the setup.sh symlink workflow that keeps them version-controlled in the user-env repo. Load when editing anything under ~/.config/opencode/ (opencode.json or jsonc, agent/skill/plugin definitions, permissions) or the setup.sh symlink tables, even if the user just says "update my opencode settings".
---

# OpenCode config

## Files & source of truth

- The repo copy `files/home/.config/opencode/` is the source of truth; `setup.sh` symlinks it into `~/.config/opencode/`. Never create or edit files directly under `~/.config/opencode/`: edit the repo copy, then run `./setup.sh`.
- The symlink tables in `setup.sh` are the authority for what exists: `OPENCODE_SYMLINKS` for opencode files, plus `HOME_SYMLINKS`, `LOCAL_BIN_SYMLINKS`, `VSCODE_SYMLINKS` for the rest. No destination is managed without a table entry.
- Config edits (opencode.json, permissions, plugin list) reload live; new or changed skills are only picked up after an OpenCode restart, per the project AGENTS — tell the user to restart.
- `setup.sh` refuses to overwrite a destination that exists and is not a symlink pointing inside the repo, and errors instead of clobbering; read its output after every run.
- A dirty working tree or non-main branch makes `setup.sh` skip its auto-update step; that warning is harmless and symlink creation still runs.

OK — edit `files/home/.config/opencode/opencode.json` in the repo, run `./setup.sh`, confirm the "Created symlink" / "already correct" lines.
Not OK — creating `~/.config/opencode/skills/foo/SKILL.md` directly, or adding a repo file with no `OPENCODE_SYMLINKS` entry.

## Permissions model

- `permissions` in opencode.json is an ordered list of `{action, resource, effect}` rules; the last matching rule wins, so order matters — a broad trailing rule silently overrides earlier specific ones.
- A leading `~/` in a resource expands to the home directory for read/edit/external_directory actions.
- `external_directory` is checked before read/edit for paths outside the current location: the effective posture outside the project dir is the external_directory rule, not the read/edit ones.
- Repo-path edits are unaffected by `~/.config/opencode/*` denies: the resource is canonicalized to the real (repo) path before matching, so editing `user-env/files/home/.config/opencode/opencode.json` is allowed while addressing the same file as `~/.config/opencode/opencode.json` is denied.
- Shell rules are raw patterns matched against the command string (`git push*` blocks any command starting with `git push`); they are not expanded or tokenized.
- Current posture: opencode config and dotfiles are read-allow / edit-deny (edit the repo instead); the session temp dir `/private/var/folders/**/opencode/*` is fully writable; `AGENTS.md` edits and `git pull`/`merge`/`cherry-pick` ask; `git push`, `reset`, `clean`, `rm`, `am` and destructive branch ops are denied; OpenCode's built-in defaults still apply underneath (e.g. ask before reading `.env`).

## Plugins

- Plugins are declared in the opencode.json `"plugins"` array: a bare package name (`opencode-model-router`) comes from npm; a local plugin is a filesystem path to a directory.
- A local plugin directory needs `package.json` (`"name"`, `"type": "module"`, `"exports": { ".": "./server.ts" }`) plus the `server.ts` entry.
- The whole plugin directory must be symlinked into `~/.config/opencode/plugins/` (see the `ai-journal` entry in `OPENCODE_SYMLINKS`); per-file symlinks inside a plugin dir are silently skipped by the loader — files look missing with no error.
- `{env:HOME}`-style entries in the plugins list are ignored; use an absolute path or a plain package name.
- In `server.ts`, `Plugin.define` imported from `@opencode/plugin` may not resolve for local plugins; a bare default export `{ id, setup(ctx) { return cleanup } }` is equivalent and works.
- V2 wiring: `ctx.session.hook("prompt", handler)` intercepts prompts; `ctx.event.subscribe({ types: [...], signal })` streams events — subscribe inside `setup` and abort the signal in the returned cleanup function.
- `ctx.session.context()` returns messages without parts; accumulate assistant text from `session.text.ended` / part-level events when message bodies are needed.
- In one-shot CLI runs the process can exit milliseconds after setup: use `spawnSync` for writes that must land before exit; async `spawn` output can be lost.
- For git hooks in projects, use hook-kit instead of hand-rolling `.hooks/` scripts or installing `hk` ad hoc: submodule at `vendor/hook-kit`, project `hk.pkl` amending `./vendor/hook-kit/pkl/shared.pkl` (manifest `vendor/hk/manifest.toml`), installed via `vendor/hook-kit/install-hk.sh`; vendoring projects expose the `adding-hooks` skill.

## Skills workflow

1. Create `files/home/.config/opencode/skills/<name>/SKILL.md` with frontmatter `name` (must equal the directory name) and `description`.
2. Add one `OPENCODE_SYMLINKS` entry per managed file in `setup.sh`, including any `scripts/` files: `["$HOME/.config/opencode/skills/<name>/SKILL.md"]="files/home/.config/opencode/skills/<name>/SKILL.md"`.
3. Run `./setup.sh` and confirm the new symlinks were created.
4. Tell the user to restart OpenCode; skills do not hot-load.
- The `description` carries triggering: pushy, third-person, states what the skill covers and when to load it (e.g. "Load when ..., even if the user just says ...").
- Skill scripts are invoked by path relative to the skill's base directory; state that in the skill body so the agent resolves them from the skill dir, not from the repo root or cwd.

## Gotchas

- Per-file symlinks inside a plugin directory are silently skipped by the loader — the plugin loads but its files seem missing; always symlink the whole directory.
- A `{env:HOME}` plugins entry is ignored outright; the plugin never loads and nothing is logged.
- Async `spawn` in a plugin loses output in one-shot CLI runs — the process exits before the child finishes; use `spawnSync` there.
- `console.error` from plugin code may not reach opencode.log — when debugging a plugin, trace to a dedicated file instead of relying on the log.
- Plugins that can be re-entered by spawned OpenCode processes (e.g. the ai-journal summarizer) need an env guard like `AI_JOURNAL_CHILD=1` set in the child and checked in `setup` to avoid recursion.
