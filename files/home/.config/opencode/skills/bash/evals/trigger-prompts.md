# Trigger prompts — bash

## Should trigger

- "Write a script that tars up my dotfiles into a timestamped backup."
- "Add a guard to setup.sh that refuses to overwrite a non-symlink destination."
- "My .zshrc kills whole paths with ctrl-w; make backward-kill-word stop at slashes."
- "Refactor src/find-bash.sh so it fails hard on errors and quotes everything."
- "Add an opencode-cost helper under files/home/.local/bin that prints usage to stderr."
- "Why does this loop break when a filename has spaces in it?"

## Should not trigger

- "Write a Python script that renames photos by EXIF date." (different language)
- "Fix the argument parsing bug in our TypeScript CLI." (different language)
- "Document the tmux keybindings in the README." (docs, not shell files)
- "Explain what git rebase --autosquash does to my branch." (git workflow, not shell)
- "Review the Makefile targets for stale rules." (make, not shell)
