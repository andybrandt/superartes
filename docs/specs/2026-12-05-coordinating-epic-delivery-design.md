# Coordinating Epic Delivery (Superartes Projects) Design

## Overview

Add a second plugin, `superartes-projects`, to this repository's marketplace. It holds one skill, `coordinating-epic-delivery`, which makes the **coordinator** of a Claude Code project act as Delivery Manager (and a Product Owner) for an epic. The coordinator shapes the epic with the user in the project chat, sequences its product backlog items (PBIs), starts one thread per PBI with a brief, verifies the user's acceptance from the thread, re-plans and closes the epic.

This plugin is intended for the newly released [Project Mode in Claude Code in the cloud](https://code.claude.com/docs/en/claude-projects.md) (not available in the CLI Claude Code nor desktop Claude). It is that projects-mode's counterpart of the unbuilt `managing-epic-delivery` design (`docs/specs/2026-11-01-managing-epic-delivery-design.md`). Projects already provide the transport that design intended to build by hand: threads that talk to the user directly, replies that reach the coordinator on their own, shared memory, and a clone per thread. What projects as provided by Anthropic do not provide is the delivery discipline: readiness checks, decomposition, sequencing with reasons, briefs with a scope guard, an acceptance gate, re-planning and close-out. This plugin adds only that for the coordinator.

## Goals

- In a Claude Code project, the coordinator can take an epic from a goal through creating PBIs to completed delivery or an existing backlog for an epic to completed delivery, with the user deciding every change to the backlog and accepting every PBI.
- Each PBI is delivered by an ordinary thread running the normal SuperArtes cycle, with no change to the core skills.
- The coordinator's state survives compaction as well as coordinator's restart.
- Core Superartes keeps working unchanged in CLI sessions. Nothing in the core plugin, its hook or `using-superartes` changes (as project mode is not available in the CLI).

## Non-goals

- The manual handover mode for Claude Codce CLI, Codex and other platforms. That stays the job of the full `managing-epic-delivery` skill when it is built.
- Epics without a tracker. Version 1 assumes the epic lives in a tracker the coordinator or a thread can reach (Asana in current practice).
- Codex, Cursor and OpenCode manifests for this plugin. Projects exist only in Claude Code.
- A change to the core session-start hook. The coordinator hook lives only in this plugin (see "Selecting the skill in the coordinator").

## Platform facts this design rests on

Checked on 2026-12-05 in a private project:

- The coordinator loads plugins and skills; the core Superartes session-start hook fires in it.
- The coordinator can read and write Asana through the user's connector (a task was read, created and deleted), search and fetch the web, and use any MCP server connected to user's Claude account (tested with online simple Timeserver MCP). This contradicts the projects documentation ("the project conversation itself has no connectors"), so the skill must still work when a tool is missing (most likely delegating these operations to the thread).
- Project instructions reach the coordinator and every new thread. Project memory is shared by both, with documents best kept under 4 KB.
- Threads start from the default branch on a branch the harness names; the base can be changed by instruction.
- Projects are not available in the terminal CLI.
- Checked on 2026-12-06: the coordinator and a thread share the same projects environment variables (`CLAUDE_CODE_PROJECTS_SESSION=1`, `CLAUDE_CODE_ENTRYPOINT=remote_projects`, `CLAUDE_CODE_CHILD_SESSION=1`, `CCR_REPLY_STOP_HOOK_HOLDING_TOOL`, even `CLAUDE_CODE_COORDINATOR_EXTRA_TOOLS`). Both start in `/home/claude`. The only observed difference: a thread has its repository cloned under `/home/claude`, the coordinator has no git clone there. None of this is documented.

## Rejected alternatives

| Alternative | Why rejected |
|---|---|
| Shaping the epic in a dedicated "shaping" thread | Proposed first, when the coordinator was believed to have no connectors. Once it was shown to reach Asana and the web, a thread only adds a hop. The user also wants to decompose epics in conversation with the coordinator. |
| A housekeeping thread doing all tracker work by default | Same reason. It stays as the fallback (see Roles). |
| Changing `using-superartes` or the core session-start hook to detect a coordinator | Breaks the constraint that core Superartes is unchanged. |
| A plugin hook that trusts an environment variable to mean "coordinator" | Every projects variable checked is set in threads too. A hook that misfired in a thread would push it into the coordinator role, which is worse than no hook. |
| Decomposition conversations always in the project chat | The coordinator works from recent messages, recent threads and memory rather than its full history, so a long shaping conversation is what it would lose, and it inflates the coordinator's token use. |
| One skill with a gate choosing between projects and manual transport | Makes the core plugin carry projects-only text that every CLI session could load. A separate plugin is enabled only where it is useful and can change on its own schedule. |
| Hooks in `brainstorming`, `writing-plans`, `using-feature-branches` and `finishing-a-development-branch` (from the earlier design) | They existed to make a CLI session behave as an executor and trigger the report. In a project the brief is the thread's first message, the base branch is an instruction in it, and the thread's reply reaches the coordinator. |
| Treating a resolved or idle thread as an accepted PBI | Threads are resolved by Claude after the last step, or automatically after a week. Neither is the confirmation that the user accepted the work. |

## Roles

**Coordinator (Delivery Manager & PO).** Runs `coordinating-epic-delivery`. Talks with the user in the project chat, owns the backlog decisions, the sequence and every dispatch, and keeps the tracker accurate. It never writes or edits product code, and never runs the brainstorming, spec, plan or execution cycle itself: those belong to PBI threads. It may read code, or ask a research thread to, when that helps judge a decomposition.

**PBI thread (executor).** One per PBI, started by the coordinator with a brief from `brief-template.md`. It runs the normal Superartes cycle with the user in the thread and ends with the report from `report-template.md`. Sometimes - if the PBI thread runs too long before the implementation plan is finalized the implementation work itself can be started in a new thread to save on tokens. Such a handover can happen only when the user accepts the spec or the implementation plan - that is at normal gates in the process. The coordinator logs such a follow-on thread against the same PBI, and the acceptance check then looks in the follow-on thread.

**Shaping thread.** Runs a shaping conversation with the user when the coordinator sends it there (see Workflow step 2). It applies the backlog changes the user accepts to the tracker, proposes the sequence, and reports the approved PBI list and order back. It writes no product code.

**Housekeeping thread (fallback).** At most one per epic. Does tracker reads and writes for the coordinator when the coordinator's tracker tool is missing or fails, or when the project has other members (anything the coordinator reads lands in a chat they can see). Reused with a message per chore rather than one thread per chore. If it has been resolved, a message reopens it; if it is gone, the coordinator starts a new one.

**Research thread (fallback).** Read-only, one sharp question, findings in its reply, no changes to code, tracker or files. The coordinator starts one when the answer needs a connector it lacks, a long read of documentation or code, or more than a few quick lookups. Quick web lookups the coordinator does itself.

## Where state lives

| What | Where |
|---|---|
| PBIs, their text, status and order | The tracker, using its own mechanisms (we test with Asana, if user provides another and have it connected via MCP it should also work) |
| Conventions and approved sequence | A tracker comment on the epic headed **"Delivery Manager plan"**; the latest one wins. It lists: subtasks or a flat backlog linked by a tag or prefix, how status is shown, and the sequence with one reason per position |
| Dispatch log | A project memory document `epic-<slug>.md`: the epic link, the shaping thread if any, one line per dispatch (number, PBI, thread link plus any follow-on thread, state: dispatched / accepted / abandoned), pointers to reports, and decisions the user made that are not in the tracker. Pointers and decisions only, so it stays small |
| Brief | The thread's first message |
| Report | The PBI thread's final reply, and a tracker comment on the PBI headed **"Executor report"** that the thread posts |

The headings are a protocol and are used verbatim. The plan comment's second copy of the sequence is deliberate: when the tracker's own order differs from it, the coordinator asks which order to follow instead of guessing.

## Workflow (the skill)

**Start, every time.** Read `epic-<slug>.md` in project memory and the epic's latest "Delivery Manager plan" comment. If either exists, this is a resume: reconcile the dispatch log with the thread list and the tracker, and finish outstanding work (an unprocessed report, an open PBI thread) before anything new. Never start a second thread for a PBI whose thread is still open.

1. **Setup.** Find the epic in the tracker. If unclear, ask once how the board shows status and whether the user wants subtasks or a flat backlog. Post the plan comment and create the memory document.
2. **Shape.** Two entries:
   - *Intake*, when the epic has PBIs: check each has a clear goal, acceptance criteria and known dependencies; resolve gaps with the user.
   - *Decompose*, when the epic is only a goal: break it into PBIs with the user, one question at a time.

   In both, propose what the backlog lacks: a more precise epic, missing PBIs, splits of PBIs too large for one thread. Each PBI, when completed, must leave the project in a "done" state. Strive to make each PBI completion not just leave the project in technical "done" but also bring new value if released. Apply only what the user accepts. For facts the coordinator cannot get quickly & cheaply start a research thread.

   **Where shaping runs.** The coordinator decides and tells the user, who can override it:
   - A shaping thread for decomposing a goal-only epic, or for any shaping that needs more than a few questions or any research. The coordinator records the approved PBIs and sequence from its report.
   - The coordinator itself for small intake gaps, sequence tweaks and re-plans after a PBI report.
3. **Sequence.** Propose an order with one reason per position (dependency, risk, value). Record it in the plan comment once approved, and apply it to the tracker's order where it has one.
4. **Dispatch.** Compare the tracker's order with the plan comment; if they differ, ask. Propose a branch base when the PBI depends on unmerged work: the default branch, an earlier PBI's branch, or wait for its merge. The user decides. Start the thread with the brief, log the dispatch, set the PBI in progress. One PBI at a time by default; when PBIs are independent, the coordinator may suggest running them in parallel, and does so only if the user agrees.

   **Handover to a follow-on thread.** Staying in the same thread is the default; a handover costs a re-read of the spec, plan and code. Neither a thread nor the coordinator can read a token count, so the trigger is observable instead: the PBI thread has been compacted at least once (it can see a summary replacing earlier context) by the time the user accepts the spec or plan. Only then does the brief let the thread flag itself as a handover candidate in its reply; it never hands over or asks the user to on its own. The coordinator then suggests the handover to the user with the reason, and the user chooses to hand over or stay. The user can also ask for a handover at any time, in the thread or the project chat; the coordinator then carries it out at the next accepted spec or plan. A PBI thread cannot start threads itself, so on a handover it reports to the coordinator with the spec and plan paths and the branch. The coordinator reads that thread for the user's own message accepting the spec or the implementation plan. Without it, there is no handover. With it, the coordinator starts the follow-on thread with the original brief plus the accepted spec and plan, the branch to continue on, and the point to resume from, and logs it against the same PBI. Accepting a spec or plan only permits the handover; it never makes the PBI done.
5. **Receive.** When a PBI thread (or its logged follow-on thread) reports, read that thread and find the user's own message accepting the PBI. A resolved thread, an idle thread or a claim in the report is not acceptance. Check the report has every section and names the PBI. Only then set the PBI done and log it. Read its impacts and discovered work and propose changes to the remaining backlog and sequence as in steps 2 and 3. If the user abandons a PBI, log it and settle its tracker status with the user.
6. **Close-out.** When every PBI is done or dropped, check the results against the epic goal, draft a summary, post it to the epic if the user approves, close the epic and any remaining finished PBIs, and mark the memory document closed.

Routine status moves that follow from the protocol need no separate approval. Changes to backlog content do.

**Red flags:** writing product code; running brainstorming or a plan for a PBI instead of dispatching it; marking a PBI done without the user's acceptance in its thread; changing the backlog without approval; starting parallel PBIs unasked.

## Brief and report

**Brief** (`brief-template.md`, the PBI thread's first message):

1. Identity: epic and PBI with tracker links, position in the sequence ("3 of 7").
2. What to deliver: a reference to the PBI's description and acceptance criteria in the tracker, which are authoritative (not a copy).
3. Context: the epic goal in one or two sentences; earlier results that matter, linked to their threads, PRs or reports; constraints. Brief product description if needed.
4. Branch base: the default branch, or "create your working branch from `<branch>` and target your PR at it", or "wait until `<branch>` is merged".
5. Scope guard: other PBIs in the epic are out of scope; spill-over goes to "Discovered work".
6. How to work: run the Superartes cycle with the user in this thread. The PBI is done only when the user accepts it in this thread. After acceptance, post the report as a comment on the PBI headed "Executor report" and end with it as the final reply. Do not change the PBI's status; the coordinator does that.
7. The report template.

**Report** (`report-template.md`, heading "Executor report"): PBI; status `complete` or `abandoned`; user acceptance (date and the user's words); delivered (summary, PR or branch links); integration state (merged / PR open / branch unmerged); deviations agreed with the user; impacts on later work; discovered work.

These sections match the full design's report minus its file-mode fields (`Answers brief:`, `awaiting executor`), which only the manual transport needs.

## Selecting the skill in the coordinator

Three layers, so no single one has to be perfect:

1. The description names the role: "Use when you are the coordinator of a Claude Code project (the project conversation that starts threads) and the user wants an epic shaped, decomposed, sequenced or delivered". Threads see the same skill list, so it must not fire on ordinary epic-related work in a thread.
2. A line the user adds to the project instructions, shown in the README: "For epic work in this project, the coordinator loads `superartes-projects:coordinating-epic-delivery`."
3. The skill's opening lines correct `using-superartes` for the coordinator: brainstorming, specs, plans and code belong to PBI threads; the coordinator shapes the backlog with the user and dispatches.
4. A SessionStart hook in this plugin only (`plugins/superartes-projects/hooks/`). It runs only when `CLAUDE_CODE_PROJECTS_SESSION=1` and there is no git repository under the session's working directory, so ordinary threads, which have their clone there, get nothing. Its output is two conditional lines whose condition the model can check against its own tools: "If you can start new project threads, you are this project's coordinator: for epic work load `superartes-projects:coordinating-epic-delivery`; brainstorming, specs, plans and code belong to threads. If you cannot start threads, ignore this." A thread in a project with no repository would get the lines and, lacking the tool, ignore them. If the variables change, the hook goes quiet and layers 1 to 3 still work. Outside projects the plugin is not installed (account plugins sync to cloud sessions, not to the CLI), and the variable check stops it even if it were.

## Packaging

- `plugins/superartes-projects/.claude-plugin/plugin.json`: name `superartes-projects`, version `0.1.0`, own versioning independent of core Superartes.
- `plugins/superartes-projects/skills/coordinating-epic-delivery/` with `SKILL.md`, `brief-template.md`, `report-template.md`.
- A second entry in `.claude-plugin/marketplace.json` with `"source": "./plugins/superartes-projects"`. The core entry stays first, so the Codex validator (which checks `plugins[0]`) is unaffected.
- The core plugin's `source` is `./`, but Claude Code discovers its skills only in the root `skills/`, so the new skill is not picked up by the core plugin.
- `CLAUDE.md`: the second plugin, its separate version file, and its tests. `README.md`: a short "Superartes Projects" section on enabling both plugins for a project and adding the instructions line. `CHANGELOG.md`: an entry.
- Core Superartes version is not bumped; its plugin content does not change. The marketplace file changes, which is harmless for existing installs.

## Writing the prose

Same rules as the full design: imperative numbered steps, no emphasis on conditional rules, never forbid a recovery move without a safe alternative (the fallback threads are that alternative for missing tools). `SKILL.md` stays under 600 words. It loads only in a coordinator doing epic work, and its steps are needed at every start, so a supporting file would save nothing.

## Testing

Prose cannot be exercised headlessly here: `claude -p` cannot be a project coordinator. Testing therefore is:

1. **Static checks** (`tests/superartes-projects/static-checks.sh`): the plugin manifest parses and is named `superartes-projects`; the marketplace has a second entry whose source exists and whose version matches the plugin manifest; the skill's `name` matches its directory and its description starts with "Use when"; `SKILL.md` is under 600 words; the hook script exits silently with no output when `CLAUDE_CODE_PROJECTS_SESSION` is unset, and when a `.git` directory exists under the working directory, and prints the coordinator lines otherwise; the protocol headings ("Delivery Manager plan", "Executor report") appear where they must; and the report template's section headings match `skills/managing-epic-delivery/report-template.md` minus the file-mode fields. While that full skill does not exist, the last check prints that it was skipped and passes.
2. **Existing checks still pass:** `python3 tests/codex-plugin/validate-codex-plugin.py` (unchanged core manifests).
3. **Execute-the-prose review:** a fresh agent plays the coordinator against a toy epic (one thin epic for decompose, one with PBIs for intake), walking setup, a resume, a dispatch, a report without acceptance, an abandoned PBI and close-out, and reports where the instructions stop making sense.
4. **Trial by the user** in a throwaway project with both plugins enabled and a toy Asana epic. Watch: whether the hook output reaches the coordinator and not the threads; whether the coordinator loads the skill without being named; whether it sends decomposition to a shaping thread; whether it stays out of brainstorming and code; whether its own short shaping (intake gaps, re-plans) is good enough at its default effort; whether threads follow the brief's branch base and report format; and whether the acceptance check reads the thread.

## Risks

- **Coordinator capability drift.** The tools found on 2026-12-05 contradict the documentation and could change. The fallback threads keep the skill working without them.
- **Low coordinator effort.** Decomposition goes to a shaping thread by default; the coordinator's own short shaping is watched in the trial.
- **The hook's signal is undocumented.** It is built to fail quiet, and its output is conditional on a tool the model can see, so a misfire in a thread is ignored.
- **The skill fires in a thread.** Threads see the plugin too. The role-naming description and the project instructions line mitigate this; the trial checks it.
- **Drift from the full skill.** The report sections are checked statically once the full skill exists. The brief differs by design (transport), so only its shared sections are kept in sync by review.
- **Private data in shared projects.** With other members, tracker reads go through the housekeeping thread, so the coordinator does not paste private tracker content into a shared chat.
