# Coding skill trigger prompts

## should-trigger

"Write a function that parses the config file and returns the settings."
"Fix the off-by-one error in the pagination logic."
"Review this diff and flag anything hard to read."
"Add a cancel_order method to the orders service."
"Wire the new validator into the request pipeline."
"Update the CLI to accept a --json flag."

## should-not-trigger

"Squash these five commits and rewrite the message." (pure git history ops — no skill)
"Add a keybinding for split panes to my tmux config." (dotfile config, not code conventions)
"Prune the redundant tests in the auth suite." (test-coverage)
"Explain what this regular expression matches." (explanation only — none)
"Draft release notes for version 2.0." (prose — none)
