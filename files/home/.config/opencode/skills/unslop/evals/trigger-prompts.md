# Unslop skill trigger prompts

## should-trigger

"Give this diff a quick cleanup pass before I open the PR."
"Polish this before I commit — it reads rough."
"Unslop the README."
"There's a bunch of AI slop in here: pointless comments, dead imports, wrappers everywhere. Clean this up."
"The generated docs are full of filler; tighten them."
"The feature works, but the branch has leftover debug logs and comment noise — tidy it up." (overlaps rework, but the ask is polish, not restructuring)

## should-not-trigger

"Implement the CSV export feature from scratch." (first-draft implementation — coding)
"Restructure the package so core doesn't depend on the CLI." (structural refactor — rework)
"Explain how the retry backoff works." (explanation — none)
"Fix the off-by-one in the pagination loop." (logic bug — coding)
"Write the first draft of the migration guide." (first-draft writing — none)
