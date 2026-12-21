#!/usr/bin/env bash
# Repo test suite for user-env, run by .hooks/pre-push (and directly).
# Prints one PASS/FAIL line per check; exits nonzero if any check fails.
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  printf 'run-tests: cannot find repo root\n' >&2
  exit 1
}
cd "$REPO_ROOT" || exit 1

pass=0
fail=0
ok() { printf 'PASS  %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL  %s\n' "$1" >&2; fail=$((fail + 1)); }

require_file() {  # $1 = path
  if [ -f "$1" ]; then
    return 0
  fi
  bad "missing file: $1"
  return 1
}

check() {  # check <label> <cmd...>
  local label out
  label="$1"
  shift
  if out="$("$@" 2>&1)"; then
    ok "$label"
  else
    bad "$label"
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | sed 's/^/      /' >&2
    fi
  fi
}

# 1. bash -n over the repo's shell entry points
if require_file setup.sh; then
  check 'bash -n setup.sh' bash -n setup.sh
fi
for f in .hooks/*.sh; do
  [ -f "$f" ] || continue
  check "bash -n $f" bash -n "$f"
done
for f in files/home/.config/opencode/skills/rebase/scripts/*.sh; do
  [ -f "$f" ] || continue
  check "bash -n $f" bash -n "$f"
done

# 2. python syntax for ai-journal — compile() in-process, no __pycache__ written
AI_JOURNAL=files/home/.local/bin/ai-journal
if require_file "$AI_JOURNAL"; then
  check "python3 syntax: $AI_JOURNAL" python3 -c 'import sys
src = open(sys.argv[1], encoding="utf-8").read()
compile(src, sys.argv[1], "exec")' "$AI_JOURNAL"
fi

# 3. TypeScript plugin syntax — node parses TS via type stripping
SERVER_TS=files/home/.config/opencode/plugins/ai-journal/server.ts
if require_file "$SERVER_TS"; then
  check "node --check $SERVER_TS" node --check "$SERVER_TS"
fi

# 4. JSON validity
for f in files/home/.config/opencode/opencode.json files/home/.config/opencode/plugins/ai-journal/package.json; do
  if require_file "$f"; then
    check "json.tool $f" python3 -m json.tool "$f"
  fi
done

# 5. JSONC validity: strip full-line // comments, then strict JSON parse
OVERRIDES_JSONC=files/home/.config/opencode/opencode-model-router.overrides.jsonc
if require_file "$OVERRIDES_JSONC"; then
  check "jsonc parse $OVERRIDES_JSONC" python3 -c 'import json, re, sys
src = open(sys.argv[1], encoding="utf-8").read()
stripped = "\n".join(re.sub(r"^\s*//.*$", "", ln) for ln in src.splitlines())
json.loads(stripped)' "$OVERRIDES_JSONC"
fi

printf 'run-tests: %d passed, %d failed\n' "$pass" "$fail" >&2
if [ "$fail" -gt 0 ]; then
  exit 1
fi
exit 0
