#!/usr/bin/env bash
# Deterministic checks for the superartes-projects plugin: manifests, the
# marketplace entry, skill frontmatter, the word limit, protocol headings shared
# between files, and report sections kept in sync with the full
# managing-epic-delivery skill once it exists. No model, no network.
set -uo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/../.." && pwd)
PLUGIN="$ROOT_DIR/plugins/superartes-projects"
SKILL="$PLUGIN/skills/coordinating-epic-delivery"
MARKET="$ROOT_DIR/.claude-plugin/marketplace.json"
FULL_REPORT="$ROOT_DIR/skills/managing-epic-delivery/report-template.md"

passed=0
failed=0
check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then passed=$((passed + 1)); printf 'PASS: %s\n' "$name"
    else failed=$((failed + 1)); printf 'FAIL: %s\n' "$name" >&2; fi
}

json() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2], {"d": d}))' "$@"; }

# --- Manifest and marketplace ---
check "plugin.json parses" json "$PLUGIN/.claude-plugin/plugin.json" "d['name']"
check "plugin is named superartes-projects" test "$(json "$PLUGIN/.claude-plugin/plugin.json" "d['name']")" = "superartes-projects"
check "core plugin stays first in the marketplace" test "$(json "$MARKET" "d['plugins'][0]['name']")" = "superartes"
check "marketplace lists superartes-projects second" test "$(json "$MARKET" "d['plugins'][1]['name']")" = "superartes-projects"
check "marketplace source points at the plugin" test "$(json "$MARKET" "d['plugins'][1]['source']")" = "./plugins/superartes-projects"
check "marketplace version matches plugin.json" test "$(json "$MARKET" "d['plugins'][1]['version']")" = "$(json "$PLUGIN/.claude-plugin/plugin.json" "d['version']")"
check "hooks.json parses" json "$PLUGIN/hooks/hooks.json" "d['hooks']['SessionStart'][0]['hooks'][0]['command']"
check "hook script is executable" test -x "$PLUGIN/hooks/session-start"

# --- Skill files ---
check "SKILL.md exists" test -f "$SKILL/SKILL.md"
check "name matches directory" grep -qx "name: coordinating-epic-delivery" "$SKILL/SKILL.md"
check "description starts with Use when" grep -q "^description: Use when" "$SKILL/SKILL.md"
check "description names the coordinator role" grep -q "^description: .*coordinator of a Claude Code project" "$SKILL/SKILL.md"
check "SKILL.md under 750 words" test "$(wc -w < "$SKILL/SKILL.md")" -lt 750
check "SKILL.md names the plan heading" grep -q "Delivery Manager plan" "$SKILL/SKILL.md"
for f in brief-template.md report-template.md shaping-brief.md housekeeping-brief.md; do
    check "SKILL.md points at $f" grep -q "\`$f\`" "$SKILL/SKILL.md"
    check "$f exists" test -f "$SKILL/$f"
done
check "brief heading" grep -q "^# Delivery Manager brief NN" "$SKILL/brief-template.md"
check "brief asks for the report heading" grep -q "Executor report" "$SKILL/brief-template.md"
check "report heading" grep -q "^# Executor report" "$SKILL/report-template.md"
check "shaping brief leaves the plan comment to the coordinator" grep -q "Delivery Manager plan" "$SKILL/shaping-brief.md"
check "no em dashes in the plugin" test -z "$(grep -rl $'\xe2\x80\x94' "$PLUGIN")"

# --- Report sections in sync with the full skill ---
sections() { grep '^## ' "$1"; }
if [ -f "$FULL_REPORT" ]; then
    check "report sections match managing-epic-delivery" test "$(sections "$SKILL/report-template.md")" = "$(sections "$FULL_REPORT")"
else
    printf 'SKIP: report sections sync (skills/managing-epic-delivery not built yet)\n'
fi

printf '\nPassed: %d  Failed: %d\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
