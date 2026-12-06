#!/usr/bin/env bash
# Deterministic tests for the superartes-projects SessionStart hook.
# The hook must print the coordinator note only in a projects session whose
# working directory has no git repository in or under it, and stay silent otherwise.
set -uo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/../.." && pwd)
HOOK="$ROOT_DIR/plugins/superartes-projects/hooks/session-start"

passed=0
failed=0
pass() { passed=$((passed + 1)); printf 'PASS: %s\n' "$1"; }
fail() { failed=$((failed + 1)); printf 'FAIL: %s\n      %s\n' "$1" "${2:-}" >&2; }

if [ ! -f "$HOOK" ]; then
    fail "hook script exists" "$HOOK not found"
    printf '\nPassed: %d  Failed: %d\n' "$passed" "$failed"
    exit 1
fi

sandbox=$(mktemp -d "${TMPDIR:-/tmp}/sa-projects-hook.XXXXXX") || exit 1
trap 'rm -rf "$sandbox"' EXIT

# run_hook <projects-flag or "unset"> <dir>: prints stdout; exit status in $status
run_hook() {
    local flag="$1" dir="$2"
    if [ "$flag" = "unset" ]; then
        out=$(cd "$dir" && env -u CLAUDE_CODE_PROJECTS_SESSION CLAUDE_PROJECT_DIR="$dir" bash "$HOOK")
    else
        out=$(cd "$dir" && CLAUDE_CODE_PROJECTS_SESSION="$flag" CLAUDE_PROJECT_DIR="$dir" bash "$HOOK")
    fi
    status=$?
}

# 1. Not a projects session: silent.
mkdir -p "$sandbox/plain"
run_hook unset "$sandbox/plain"
[ "$status" -eq 0 ] && [ -z "$out" ] && pass "silent outside a projects session" \
    || fail "silent outside a projects session" "status=$status out=$out"

# 2. Projects session, flag not exactly 1: silent.
run_hook 0 "$sandbox/plain"
[ "$status" -eq 0 ] && [ -z "$out" ] && pass "silent when the projects flag is not 1" \
    || fail "silent when the projects flag is not 1" "status=$status out=$out"

# 3. Projects session, no repository anywhere: prints valid JSON with the note.
mkdir -p "$sandbox/coordinator/.cache"
run_hook 1 "$sandbox/coordinator"
if [ "$status" -eq 0 ] && printf '%s' "$out" | jq -e '.hookSpecificOutput.hookEventName == "SessionStart"' >/dev/null 2>&1; then
    pass "coordinator: valid SessionStart JSON"
else
    fail "coordinator: valid SessionStart JSON" "status=$status out=$out"
fi
ctx=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null)
case "$ctx" in
    *"If you can start new project threads"*"superartes-projects:coordinating-epic-delivery"*"If you cannot start threads, ignore this note."*)
        pass "coordinator: note names the condition, the skill and the opt-out" ;;
    *) fail "coordinator: note names the condition, the skill and the opt-out" "context=$ctx" ;;
esac

# 4. Projects session, repository cloned under the working directory (a thread): silent.
mkdir -p "$sandbox/thread/myrepo"
git -C "$sandbox/thread/myrepo" init -q
run_hook 1 "$sandbox/thread"
[ "$status" -eq 0 ] && [ -z "$out" ] && pass "thread with a clone under cwd: silent" \
    || fail "thread with a clone under cwd: silent" "status=$status out=$out"

# 5. Projects session, working directory is itself inside a repository: silent.
mkdir -p "$sandbox/inside/sub"
git -C "$sandbox/inside" init -q
run_hook 1 "$sandbox/inside/sub"
[ "$status" -eq 0 ] && [ -z "$out" ] && pass "cwd inside a repository: silent" \
    || fail "cwd inside a repository: silent" "status=$status out=$out"

printf '\nPassed: %d  Failed: %d\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
