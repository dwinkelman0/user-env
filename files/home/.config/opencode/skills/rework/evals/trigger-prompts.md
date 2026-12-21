# Rework skill trigger prompts

## should-trigger

"Refactor the user service into smaller modules."
"Clean this up — the render function is a mess."
"There's a lot of dead code left from the old billing flow; get rid of it."
"These three functions all build the same query; consolidate them."
"Restructure the package layout so core doesn't depend on the CLI."
"Tighten this module, it's doing too many things."

## should-not-trigger

"Write a new export function for the reports module." (new feature — coding)
"Fix the race condition in the job runner." (bug fix — coding)
"Run gofmt over the repo and commit." (mechanical formatting — none)
"Rename getUser to fetchUser everywhere." (mechanical rename — none)
"Review the test plan for the new API." (test-coverage)
