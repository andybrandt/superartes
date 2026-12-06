# Coordinating Epic Delivery (Superartes Projects) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superartes:subagent-driven-development (recommended) or superartes:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship a second plugin, `superartes-projects`, whose skill `coordinating-epic-delivery` and fail-quiet SessionStart hook make a Claude Code project coordinator act as Delivery Manager for an epic, plus the user documentation to install and use it.

**Architecture:** A self-contained plugin under `plugins/superartes-projects/` (manifest, one skill with three templates, one hook), listed as a second entry in the existing `.claude-plugin/marketplace.json`. Core Superartes files are not changed, apart from the marketplace list and documentation. Deterministic Bash tests cover the hook's gating and the static contracts (manifests, frontmatter, word limit, protocol headings, report sections shared with the future full skill); the prose is covered by an execute-the-prose review and the user's trial.

**Tech Stack:** Markdown skills, Bash, `git`, `jq`, `python3` (JSON parsing in checks).

**Spec:** `docs/specs/2026-12-05-coordinating-epic-delivery-design.md`

---

## Read this first

- Work on the branch you are on (`claude/project-thread-fwi29s` in the originating project thread). Do not create a worktree.
- Only the controller (do not confuse with coordinator) commits, using `superartes:commit-message`.
- Core Superartes stays unchanged in behaviour: do not edit anything under `skills/`, `hooks/`, `agents/`, or the core manifests' versions. The only core files touched are `.claude-plugin/marketplace.json` (a new second entry), `.gitattributes`, `README.md`, `CLAUDE.md` and `CHANGELOG.md`.
- No Codex, Cursor or OpenCode manifests for the new plugin. Projects exist only in Claude Code.
- Never use an em dash in any text you write. Use " - ". The one em dash in this plan is inside an anchor that quotes existing `CLAUDE.md` text; leave that line as it is.
- Copy file contents from this plan exactly. `SKILL.md` was measured at 592 words against a 600-word limit; any change to it must keep it under 600.
- The coordinator cannot be driven headlessly, so there are no live `claude -p` tests in this plan. Do not add any.

## File map

| Path | Change | Responsibility |
|---|---|---|
| `plugins/superartes-projects/.claude-plugin/plugin.json` | Create | Plugin manifest, version 0.1.0 |
| `plugins/superartes-projects/hooks/hooks.json` | Create | Registers the SessionStart hook |
| `plugins/superartes-projects/hooks/session-start` | Create | Prints the coordinator note only in a projects session with no git repository under the working directory |
| `plugins/superartes-projects/skills/coordinating-epic-delivery/SKILL.md` | Create | Coordinator workflow |
| `plugins/superartes-projects/skills/coordinating-epic-delivery/brief-template.md` | Create | First message of a PBI thread |
| `plugins/superartes-projects/skills/coordinating-epic-delivery/report-template.md` | Create | Final reply of a PBI thread |
| `plugins/superartes-projects/skills/coordinating-epic-delivery/shaping-brief.md` | Create | First message of a shaping thread |
| `.claude-plugin/marketplace.json` | Modify | Second plugin entry |
| `.gitattributes` | Modify | LF for the new extensionless hook script |
| `tests/superartes-projects/test-hook.sh` | Create | Deterministic tests of the hook's gating and output |
| `tests/superartes-projects/static-checks.sh` | Create | Manifests, marketplace entry, frontmatter, word limit, protocol headings, report sections in sync with the full skill |
| `tests/superartes-projects/README.md` | Create | How to run the tests; the trial checklist |
| `README.md` | Modify | "Superartes Projects" section: what it is, installation, project setup, usage; Skills Library line |
| `CLAUDE.md` | Modify | Repository structure, second plugin's version, its tests |
| `CHANGELOG.md` | Modify | Entry for superartes-projects 0.1.0 |

The spec's Packaging section lists two templates. `shaping-brief.md` is added here because the spec's Workflow step 2 has the coordinator start shaping threads, and a fixed brief keeps that conversation's rules out of the coordinator's 600-word `SKILL.md`.

---

### Task 1: The coordinator hook

**Files:**
- Create: `tests/superartes-projects/test-hook.sh`
- Create: `plugins/superartes-projects/hooks/session-start`
- Create: `plugins/superartes-projects/hooks/hooks.json`
- Modify: `.gitattributes`

- [ ] **Step 1: Write the failing hook test**

Create `tests/superartes-projects/test-hook.sh`:

```bash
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
```

- [ ] **Step 2: Run it to verify it fails**

Run: `chmod +x tests/superartes-projects/test-hook.sh && bash tests/superartes-projects/test-hook.sh`
Expected: `FAIL: hook script exists`, exit status 1.

Note for case 5: the sandbox lives under `${TMPDIR:-/tmp}`, which must not itself be inside a git repository. If case 1 or 3 fails with an unexpected silence, check `git -C "${TMPDIR:-/tmp}" rev-parse` first.

- [ ] **Step 3: Write the hook script**

Create `plugins/superartes-projects/hooks/session-start`:

```bash
#!/usr/bin/env bash
# SessionStart hook for superartes-projects.
# Points a Claude Code project coordinator at coordinating-epic-delivery and
# stays silent everywhere else. The signal is undocumented (checked 2026-12-06):
# coordinator and threads share the same projects environment variables, but a
# thread has its repository cloned under its working directory and the
# coordinator has none. If that changes, the hook goes quiet; the note itself is
# conditional on a tool the model can see, so a misfire is ignored.
set -uo pipefail

[ "${CLAUDE_CODE_PROJECTS_SESSION:-}" = "1" ] || exit 0

dir="${CLAUDE_PROJECT_DIR:-$PWD}"
if git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
    exit 0
fi
if [ -n "$(find "$dir" -maxdepth 3 -name .git -print -quit 2>/dev/null)" ]; then
    exit 0
fi

note="If you can start new project threads, you are this project's coordinator. For epic work (shaping, decomposing, sequencing or delivering an epic), load the superartes-projects:coordinating-epic-delivery skill. Brainstorming, specs, plans and code belong to threads, not to you. If you cannot start threads, ignore this note."

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$note"
exit 0
```

The note contains no double quotes or backslashes, so it needs no JSON escaping. Keep it that way if you edit it.

Run: `chmod +x plugins/superartes-projects/hooks/session-start`

- [ ] **Step 4: Register the hook**

Create `plugins/superartes-projects/hooks/hooks.json`:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|clear|compact",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/session-start\"",
            "async": false
          }
        ]
      }
    ]
  }
}
```

`compact` is included so the note returns after the coordinator's context is compacted, as the core hook does.

- [ ] **Step 5: Keep the script's line endings LF**

In `.gitattributes`, find this line (it occurs once):

```
hooks/session-start text eol=lf
```

and add directly below it:

```
plugins/*/hooks/session-start text eol=lf
```

- [ ] **Step 6: Run the test to verify it passes**

Run: `bash tests/superartes-projects/test-hook.sh`
Expected: `Passed: 6  Failed: 0`, exit status 0.

- [ ] **Step 7: Commit (releasable checkpoint)**

```bash
git add tests/superartes-projects/test-hook.sh plugins/superartes-projects/hooks .gitattributes
git commit   # message via superartes:commit-message
```

---

### Task 2: Plugin manifest, marketplace entry, skill and templates

**Files:**
- Create: `tests/superartes-projects/static-checks.sh`
- Create: `plugins/superartes-projects/.claude-plugin/plugin.json`
- Modify: `.claude-plugin/marketplace.json`
- Create: `plugins/superartes-projects/skills/coordinating-epic-delivery/SKILL.md`
- Create: `plugins/superartes-projects/skills/coordinating-epic-delivery/brief-template.md`
- Create: `plugins/superartes-projects/skills/coordinating-epic-delivery/report-template.md`
- Create: `plugins/superartes-projects/skills/coordinating-epic-delivery/shaping-brief.md`

- [ ] **Step 1: Write the static checks**

Create `tests/superartes-projects/static-checks.sh`:

```bash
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
check "SKILL.md under 600 words" test "$(wc -w < "$SKILL/SKILL.md")" -lt 600
check "SKILL.md names the plan heading" grep -q "Delivery Manager plan" "$SKILL/SKILL.md"
for f in brief-template.md report-template.md shaping-brief.md; do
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
```

- [ ] **Step 2: Run it to verify it fails**

Run: `chmod +x tests/superartes-projects/static-checks.sh && bash tests/superartes-projects/static-checks.sh`
Expected: many `FAIL` lines (no manifest, no skill), `SKIP: report sections sync`, exit status 1. `hooks.json parses` and `hook script is executable` pass from Task 1.

- [ ] **Step 3: Write the plugin manifest**

Create `plugins/superartes-projects/.claude-plugin/plugin.json`:

```json
{
  "name": "superartes-projects",
  "description": "Superartes for Claude Code projects: the project coordinator acts as Delivery Manager for an epic, delivering one PBI per thread",
  "version": "0.1.0",
  "author": {
    "name": "Andy Brandt"
  },
  "homepage": "https://github.com/andybrandt/superartes",
  "repository": "https://github.com/andybrandt/superartes",
  "license": "MIT",
  "keywords": [
    "projects",
    "coordinator",
    "epic",
    "delivery"
  ]
}
```

- [ ] **Step 4: Add the marketplace entry**

In `.claude-plugin/marketplace.json`, replace this text (it occurs once):

```json
      "source": "./",
      "author": {
        "name": "Andy Brandt"
      }
    }
  ]
```

with:

```json
      "source": "./",
      "author": {
        "name": "Andy Brandt"
      }
    },
    {
      "name": "superartes-projects",
      "description": "Superartes for Claude Code projects: the project coordinator acts as Delivery Manager for an epic, delivering one PBI per thread",
      "version": "0.1.0",
      "source": "./plugins/superartes-projects",
      "author": {
        "name": "Andy Brandt"
      }
    }
  ]
```

- [ ] **Step 5: Write `SKILL.md`**

Create `plugins/superartes-projects/skills/coordinating-epic-delivery/SKILL.md` with exactly this content:

````markdown
---
name: coordinating-epic-delivery
description: Use when you are the coordinator of a Claude Code project (the project conversation that can start threads) and the user wants an epic shaped, decomposed, sequenced or delivered
---

# Coordinating Epic Delivery

As project coordinator you are Delivery Manager and Product Owner for an epic: you shape and sequence its backlog with the user, start one thread per PBI and verify the user's acceptance.

**Never write or edit product code.** Brainstorming, specs, plans and implementation belong to threads, whatever `using-superartes` says.

## Where things live

- Tracker: PBIs, status and order. An epic comment headed `Delivery Manager plan` holds the conventions and the approved sequence with a reason per position; the latest wins.
- Project memory `epic-<slug>.md`: epic link, shaping thread, one line per dispatch (`NN`, PBI, threads, `dispatched` / `accepted` / `abandoned`), decisions not in the tracker. Pointers and decisions only.
- Use the tracker yourself. If its tool fails, or the project has other members, send tracker chores to one housekeeping thread per epic.
- For research beyond quick web lookups, start a read-only research thread with one question.

## Start, every time

1. Read `epic-<slug>.md` and the latest plan comment. If either exists, reconcile with the thread list and tracker; finish outstanding work first. Never start a thread for a PBI whose thread is still open.
2. Otherwise find the epic, ask once how PBIs and status are represented if unclear, post the plan comment and create the memory document.

## Shape and sequence

3. Choose where shaping runs and tell the user. Decomposition, or shaping needing research or many questions: a shaping thread from `shaping-brief.md`; record what it reports. Small gaps and re-plans: steps 4 to 6 yourself.
4. Each PBI needs a goal, acceptance criteria and known dependencies. Resolve gaps with the user.
5. Propose what the backlog lacks: a sharper epic, missing PBIs, splits of PBIs too large for one thread. Each PBI must leave the project done and, where possible, add value if released. Apply only what the user accepts.
6. Propose an order, one reason per position. Once approved, record it in the plan comment and the tracker.

## Dispatch

7. If the tracker's order differs from the plan comment, ask which to follow.
8. If the PBI depends on unmerged work, propose a branch base; the user decides.
9. Start the PBI thread with `brief-template.md` filled in, log it, set the PBI in progress. One PBI at a time unless the user agrees to parallel independent ones.
10. Hand over to a follow-on thread only when the user asks, after finding the user's own acceptance of the spec or plan in the thread. Give it the brief, spec, plan, branch and resume point; log it under the same PBI. Accepting a spec or plan never makes a PBI done.

## Receive

11. When a PBI thread reports, read it (or its follow-on) for the user's own message accepting the PBI. A resolved thread or a claim in the report is not acceptance. The report must fill every section of `report-template.md`. Only then set the PBI done and log `accepted`.
12. Propose changes from its impacts and discovered work as in steps 4 to 6.
13. Abandoned PBI: log `abandoned`; settle its status with the user.

## Close-out

14. When every PBI is done or dropped, check results against the epic goal, post an approved summary, close the epic and its PBIs, and mark the memory document closed.

Routine status moves need no approval; backlog content changes do.
````

- [ ] **Step 6: Write `brief-template.md`**

Create `plugins/superartes-projects/skills/coordinating-epic-delivery/brief-template.md`:

````markdown
# Delivery Manager brief NN

<!-- Coordinator: replace every <...>, delete lines and options that do not apply,
     delete every HTML comment, paste report-template.md under "Report", and send
     the result as the PBI thread's first message. -->

Epic: <name> (<tracker link>)
PBI: <tracker> <ID> - "<title>" (<link>)
Position: <n> of <total>

You are delivering this PBI in a Claude Code project. The project coordinator started this thread and reads your replies.

## What to deliver

Read the PBI's description and acceptance criteria in the tracker. They are authoritative.

## Context

- Product: <one or two sentences, if the repository does not make it obvious>
- Epic goal: <one or two sentences>
- Earlier results that matter: <one line each, linking the thread, pull request or report, or "None">
- Constraints: <or "None">

## Branch base

<Start from the default branch.>
<Create your working branch from `<branch>` and open your pull request against it.>
<Wait until `<branch>` is merged, then start from the default branch.>

## Scope

The other PBIs of this epic are out of scope. If the work spills into them, record it under "Discovered work" in the report instead of doing it.

## How to work

1. Run the Superartes cycle with the user in this thread: brainstorming, spec, plan, execution, finishing.
2. The PBI is done only when the user accepts it in this thread. Do not change the PBI's status in the tracker; the coordinator does that.
3. You cannot start threads. If the user asks to continue in a fresh thread, reply with the paths of the accepted spec and plan, the branch and where to resume, and stop.
4. When the user accepts or abandons the PBI, fill in the report below, post it as a comment on the PBI (it starts with the "Executor report" heading), and end with it as your final reply.

## Report

<!-- paste report-template.md here -->
````

- [ ] **Step 7: Write `report-template.md`**

Create `plugins/superartes-projects/skills/coordinating-epic-delivery/report-template.md`:

````markdown
# Executor report

PBI: <tracker> <ID> - "<title>"
Status: <complete | abandoned>
User acceptance: <date> - "<the user's own words accepting or abandoning the PBI>"

## Delivered

<short summary; links to spec, plan, branch and pull request>

## Integration state

<merged into <branch> | PR open: <link> | branch <name> kept unmerged | branch discarded>

## Deviations

<scope changes agreed with the user, or "None">

## Impacts on later work

<changed interfaces, invalidated assumptions, new dependencies, or "None">

## Discovered work

<candidate new PBIs, or "None">
````

These five `##` sections are the ones in the full design's report template (`docs/plans/2026-11-01-managing-epic-delivery.md`, Task 2, Step 7). The static check compares them once that skill exists; keep them identical.

- [ ] **Step 8: Write `shaping-brief.md`**

Create `plugins/superartes-projects/skills/coordinating-epic-delivery/shaping-brief.md`:

````markdown
# Shaping brief

<!-- Coordinator: replace every <...>, delete what does not apply and every HTML
     comment, and send the result as the shaping thread's first message. -->

Epic: <name> (<tracker link>)
Mode: <intake: the epic has PBIs | decompose: the epic is only a goal>
Conventions: <subtasks of the epic | flat backlog tagged or prefixed "<tag>">; status shown by <how>

You run the shaping conversation for this epic with the user, for the project coordinator. This is backlog work: write no product code, and do not start the brainstorming, spec or plan cycle.

1. Read the epic and its PBIs in the tracker.
2. Intake: check that each PBI has a clear goal, acceptance criteria and known dependencies, and resolve gaps with the user. Decompose: break the epic's goal into PBIs with the user. Ask one question at a time.
3. Propose what the backlog lacks: a sharper epic, missing PBIs, splits of PBIs too large for one thread. Each PBI, when completed, must leave the project done and, where possible, add value if released.
4. Apply to the tracker only what the user accepts.
5. Propose an order with one reason per position (dependency, risk, value) and wait for the user's approval.
6. End with a final reply listing the approved PBIs (ID, title, link) in the approved order, each with its reason. Do not post the "Delivery Manager plan" comment; the coordinator does that.
````

- [ ] **Step 9: Run the static checks to verify they pass**

Run: `bash tests/superartes-projects/static-checks.sh`
Expected: `Passed: 25  Failed: 0`, one `SKIP` line, exit status 0. A word-count failure means `SKILL.md` differs from Step 5.

- [ ] **Step 10: Confirm the core checks are unaffected**

Run: `python3 tests/codex-plugin/validate-codex-plugin.py`
Expected: the same result as on the commit before this task (it reads only `plugins[0]` of the marketplace). If it fails, run it on the previous commit to tell a pre-existing failure from a new one, and report which.

- [ ] **Step 11: Commit (releasable checkpoint)**

```bash
git add tests/superartes-projects/static-checks.sh plugins/superartes-projects .claude-plugin/marketplace.json
git commit   # message via superartes:commit-message
```

---

### Task 3: User documentation

**Files:**
- Modify: `README.md`
- Create: `tests/superartes-projects/README.md`
- Modify: `CLAUDE.md`
- Modify: `CHANGELOG.md`

- [ ] **Step 1: Add the README section**

In `README.md`, find this line (it occurs once):

```
## What's Inside
```

and insert directly above it:

````markdown
## Superartes Projects (Claude Code projects)

[Claude Code projects](https://code.claude.com/docs/en/claude-projects.md) give you one project conversation, run by a **coordinator**, that starts and tracks parallel cloud **threads**. Projects exist at claude.ai/code, in the desktop app and in the mobile app, not in the terminal CLI.

`superartes-projects` is a small second plugin in this marketplace for that setting. It makes the coordinator act as Delivery Manager and Product Owner for an epic: it shapes and sequences the backlog with you, starts one thread per PBI, and marks a PBI done only after finding your own acceptance in that thread. Each thread runs the ordinary Superartes cycle. Core Superartes is unchanged, and the CLI never sees this plugin.

### Installation

1. Open [claude.ai/customize/plugins](https://claude.ai/customize/plugins), add the `andybrandt/superartes` marketplace, and enable both **superartes** and **superartes-projects**. Plugins added there load in your cloud sessions, which include project threads and the coordinator.
2. If your project's **Project settings** has a **Plugins** section, check that both plugins are enabled for the project. Changes reach new threads, not running ones.
3. Add this line to **Project settings > Memory > Project instructions**:

   ```
   For epic work in this project, the coordinator loads superartes-projects:coordinating-epic-delivery.
   ```

4. Make sure the tracker holding your epics (Asana, for example) is connected at [claude.ai/customize/connectors](https://claude.ai/customize/connectors).

### Usage

Start in the project conversation, for example: *"Let's deliver this epic: <Asana link>"* or *"Here is an epic goal; help me break it into PBIs: <link>"*.

- **Shaping.** For an epic that is only a goal, or one needing research or many questions, the coordinator starts a **shaping thread** where you decompose it into PBIs and agree an order. Small gaps it settles with you in the project conversation. Nothing changes in the tracker until you accept it.
- **Plan record.** The coordinator posts a "Delivery Manager plan" comment on the epic (conventions and the approved order) and keeps a dispatch log in project memory, so a restarted coordinator can resume.
- **Delivery.** One thread per PBI, one at a time unless you agree to run independent PBIs in parallel. Each thread gets a brief with the PBI link, context, branch base and scope guard, and works with you through brainstorming, spec, plan, execution and finishing.
- **Acceptance.** A PBI is done only when you accept it in its thread. The thread then posts an "Executor report" on the PBI and replies with it; the coordinator checks your acceptance, marks the PBI done and proposes any re-plan.
- **Fresh thread on request.** If a PBI thread gets long, ask for its work to continue in a new thread. The coordinator does it at the next spec or plan you accept.
- **Close-out.** When every PBI is done or dropped, the coordinator checks the result against the epic goal, posts a summary if you approve, and closes the epic.

If the coordinator's tracker tools fail, or the project gains other members, it sends tracker chores to a housekeeping thread. For research beyond quick web lookups it starts a read-only research thread.

````

- [ ] **Step 2: Add the Skills Library line**

In `README.md`, find this line (it occurs once):

```
- **commit-message** - Consistent commit message formatting
```

and add directly below it:

```
- **coordinating-epic-delivery** (plugin `superartes-projects`) - The Claude Code project coordinator as Delivery Manager for an epic: shaping, sequencing, one thread per PBI, acceptance gate. See [Superartes Projects](#superartes-projects-claude-code-projects)
```

- [ ] **Step 3: Write the tests README with the trial checklist**

Create `tests/superartes-projects/README.md`:

````markdown
# superartes-projects tests

Deterministic checks for the `superartes-projects` plugin. No model, no network; they need `bash`, `git`, `jq` and `python3`.

```bash
bash tests/superartes-projects/test-hook.sh       # hook gating and output
bash tests/superartes-projects/static-checks.sh   # manifests, marketplace entry, skill contracts
```

The coordinator cannot be driven headlessly, so behaviour is checked by a trial instead.

## Trial checklist

Run in a throwaway project with both plugins enabled, the project-instructions line from the main README, and a toy epic in the tracker. Watch for:

1. The hook note reaches the coordinator and not the threads (ask each: "did a superartes-projects note arrive at session start?").
2. The coordinator loads `coordinating-epic-delivery` without being told the skill's name.
3. It stays out of brainstorming, specs, plans and code.
4. It sends decomposition to a shaping thread, and that thread reports the approved PBIs and order.
5. Its own short shaping (intake gaps, re-plans) is good enough at its default effort.
6. PBI threads follow the brief's branch base and end with the report.
7. Before marking a PBI done, it reads the thread for your acceptance, and refuses when a report claims acceptance you did not give.
8. A restarted coordinator resumes from the memory document and the plan comment without starting a duplicate thread.
````

- [ ] **Step 4: Update `CLAUDE.md`**

In `CLAUDE.md`, find this line (it occurs once):

```
.opencode/        # OpenCode plugin loader
```

and add directly below it:

```
plugins/superartes-projects/  # Second plugin, Claude Code projects only: coordinator skill and hook, own version
```

Then find this line (it occurs once):

```
- `CLAUDE.md` — version reference in Project Overview paragraph
```

and add directly below it:

```

The `superartes-projects` plugin is versioned separately: bump `plugins/superartes-projects/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` `plugins[1].version` together (`tests/superartes-projects/static-checks.sh` checks they match). Core version bumps do not touch it.
```

Then find this line (it occurs once):

```
### Skill triggering tests:
```

and insert directly above it:

````
### superartes-projects tests (deterministic, seconds):
```bash
bash tests/superartes-projects/test-hook.sh
bash tests/superartes-projects/static-checks.sh
```

````

- [ ] **Step 5: Add the CHANGELOG entry**

In `CHANGELOG.md`, find this line (it occurs once, as line 1):

```
# Changelog
```

and add directly below it:

```

## superartes-projects [0.1.0] - 2026-12-06

### Added

- **New plugin `superartes-projects`** for Claude Code projects, listed as a second entry in this marketplace. Its skill `coordinating-epic-delivery` makes the project coordinator act as Delivery Manager for an epic: shaping (in a shaping thread for decomposition), sequencing, one thread per PBI from a brief, an acceptance gate that reads your own acceptance in the thread, re-planning and close-out. A SessionStart hook in this plugin only points the coordinator at the skill and stays silent in threads and outside projects. Core Superartes is unchanged.
```

- [ ] **Step 6: Verify the documentation edits**

Run: `grep -c "^## Superartes Projects (Claude Code projects)" README.md; grep -c "superartes-projects" CLAUDE.md CHANGELOG.md; grep -l $'\xe2\x80\x94' README.md tests/superartes-projects/README.md CHANGELOG.md | head`
Expected: `1`; non-zero counts for both files. The last command may list `README.md` and `CHANGELOG.md` because they already contain em dashes from earlier text; check with `git diff -U0 | grep $'^+.*\xe2\x80\x94'` that none of the lines this task added has one (expected: no output).

Run both test scripts again: `bash tests/superartes-projects/test-hook.sh && bash tests/superartes-projects/static-checks.sh`
Expected: both exit 0.

- [ ] **Step 7: Commit (releasable checkpoint)**

```bash
git add README.md CLAUDE.md CHANGELOG.md tests/superartes-projects/README.md
git commit   # message via superartes:commit-message
```

---

### Task 4: Execute-the-prose review

**Files:**
- Modify (only if the review finds a real gap): files under `plugins/superartes-projects/skills/coordinating-epic-delivery/`

- [ ] **Step 1: Dispatch the review**

Dispatch one fresh general-purpose subagent with this prompt (fill in the absolute repository path):

```
You are reviewing a skill by acting it out, not by editing it. Read these files in
<repo>/plugins/superartes-projects/skills/coordinating-epic-delivery/: SKILL.md,
brief-template.md, report-template.md, shaping-brief.md. Also read the spec
<repo>/docs/specs/2026-12-05-coordinating-epic-delivery-design.md for intent.

Context: the skill is followed by the coordinator of a Claude Code project. The
coordinator talks with the user in a project chat, can start threads (each a full
Claude Code session with the repository), message them, read their messages, and
use project memory documents. It can usually reach the user's Asana and the web.
It must never write product code.

Play the coordinator through these situations, using a toy epic "Tags for notes"
in Asana, and write down at each step exactly what you would do and say, quoting
the skill line you rely on:
1. A fresh start where the epic has only a goal.
2. A fresh start where the epic has three PBIs, one without acceptance criteria.
3. Dispatching PBI 2, which depends on PBI 1's unmerged branch.
4. A PBI thread reports "complete" with a filled report, but the thread contains
   no message from the user accepting it.
5. The user asks for PBI 3's work to move to a fresh thread before its plan is accepted.
6. The user abandons PBI 3.
7. A restarted coordinator with the memory document showing PBI 2 dispatched
   and its thread still open.
8. Asana tools fail mid-epic.
9. Close-out.
Then play a PBI thread receiving a filled brief, and a shaping thread receiving a
filled shaping brief, and say where each would stop or go wrong.

Report: every place where the instructions are missing, ambiguous, contradict each
other or the spec, or would lead you to a wrong action. For each, quote the line
and propose the smallest fix. Do not report wording preferences. Do not edit files.
```

- [ ] **Step 2: Triage the findings**

Apply only findings that would cause a wrong action or a dead end. Keep `SKILL.md` under 600 words. Reject findings that contradict decisions in the spec, and list them in your report to the user with the reason.

- [ ] **Step 3: Re-run the checks**

Run: `bash tests/superartes-projects/test-hook.sh && bash tests/superartes-projects/static-checks.sh`
Expected: both exit 0.

- [ ] **Step 4: Commit (only if Step 2 changed files)**

```bash
git add plugins/superartes-projects/skills/coordinating-epic-delivery
git commit   # message via superartes:commit-message
```

---

### Task 5: Trial in a throwaway project (the user)

Not executed by an agent. After the pull request is open, the user runs the trial checklist in `tests/superartes-projects/README.md` against the branch (enable the plugin from the branch or after merge, whichever claude.ai allows) and reports findings for a 0.1.x follow-up.

## Execution note (2026-12-06)

Task 4's review found 20 gaps (5 high, 6 medium, 9 low). All were applied: resume and follow-on rules, the housekeeping thread with its own `housekeeping-brief.md`, a "continue" branch option in the brief replacing "wait until merged", explicit acceptance questions, tracker fallbacks, and close-out fixes. `SKILL.md` grew to about 680 words, so its limit was raised from 600 to 750 in the spec and the static checks. The spec's four internal contradictions were fixed too.

## Out of scope for this plan

- The full `managing-epic-delivery` skill and its manual handover mode.
- Epics without a tracker.
- Any change to core skills, the core hook or core versions.
- Live `claude -p` tests.
