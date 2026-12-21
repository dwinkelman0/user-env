# opencode-config skill trigger prompts

## should-trigger

"Update my opencode settings so the explore agent uses a cheaper model."
"Add a permission rule so editing ~/.zshrc asks first."
"Create a new skill for database migration work and wire it up."
"My ai-journal plugin isn't journaling prompts anymore — figure out why."
"Add my new plugin to opencode.json and make sure it actually loads."
"The symlink table in setup.sh is missing the entry for my new skill file; fix it."

## should-not-trigger

"Set up pre-commit and pre-push gates for user-env." (git-hooks)
"Why is my zsh prompt slow after sourcing the tmux plugin?" (zshrc/tmux dotfiles, not opencode config)
"Make the ai-journal summarizer write shorter summaries." (ai-journal script behavior, not config wiring)
"How do I use opencode worktrees to test a plugin branch?" (OpenCode product usage — the opencode skill)
"Commit and push my new dotfile changes." (git workflow skills, not config)
