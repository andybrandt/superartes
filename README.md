# Superartes

Superartes ("super skills" in Latin) is a composable skills library that provides structured development workflows for AI coding agents (primarily Claude Code, Cursor, and OpenAI's Codex). It enforces discipline through skills that trigger automatically: brainstorming before coding leading to designs & plans, reviews including reviews by another model (very helpful!), TDD, systematic debugging, subagent-driven development with two-stage review and code review by another model, and feature branch isolation.

## How it works

The process is:

1. Brainstorm with AI what we are building -> SPEC
2. Other AI model reviews the spec -> improved SPEC
3. YOU review the spec -> approved SPEC
4. AI creates a detailed implementation plan -> PLAN
5. Other AI model reviews the plan -> improved PLAN
6. YOU reviews the plan -> approved PLAN
7. AI codes (different approaches - most often using subagents), with TDD and regression tests as well as code review at each step -> code
8. Other AI model reviews the code -> code reviewed
9. YOU review the code and approve it to be merged or PR created

## Installation

### Claude Code

Register this repository as a marketplace, then install:

```bash
/plugin marketplace add andybrandt/superartes
/plugin install superartes@superartes
```

To update after new commits are pushed:

```bash
/plugin marketplace update superartes
```

For local development/testing without pushing to GitHub:

```bash
claude --plugin-dir /path/to/superartes
```

#### Recommended configuration

Superartes skills track multi-step work on a visible checklist. On current Claude models
(Opus 4.8, Sonnet 5, Fable 5, Mythos 5 and later) Claude Code leaves the task-tracking
tools out of sessions unless you opt in — those models handle multi-step work without a
written list, so the list is there for **you**, not for the model. Without it, skills
fall back to a plain Markdown checklist you never see.

Add this to the `env` block of `~/.claude/settings.json`:

```json
{
  "env": {
    "CLAUDE_CODE_ENABLE_TODO_TOOLS": "1"
  }
}
```

Claude Code picks the change up without a restart. `CLAUDE_CODE_ENABLE_TASKS` is a
*different* switch — it chooses between the `Task*` family and `TodoWrite` on models that
provide them by default, and does nothing on the models listed above. See
[Track todos](https://code.claude.com/docs/en/agent-sdk/todo-tracking) for the underlying
behaviour.

### Codex

Register this repository as a Codex plugin marketplace:

```bash
codex plugin marketplace add andybrandt/superartes
```

Then open the plugin directory and install Superartes:

```bash
/plugins
```

To update after new commits are pushed:

```bash
codex plugin marketplace upgrade superartes
```

Independent Claude reviews from Codex send review-relevant project material to
Claude. Installing the plugin does not authorize that disclosure. You can opt in
once for all your Codex projects through a global instruction file, or authorize
reviews per project or request. See [Codex review setup](docs/README.codex.md#independent-claude-reviews).

*(I test & use this plugin under both `claude` and `codex`)*

### OpenCode

*Caveat: Superartes is not tested with OpenCode. No guarantees it will work.*

Add to your `opencode.json`:

```json
{
  "plugin": ["superartes@git+https://github.com/andybrandt/superartes.git"]
}
```

### Gemini CLI

Gemini support was removed after Google discontinued it in June 2026.

### Verify Installation

Start a new session and ask for something that should trigger a skill (for example, "help me plan this feature" or "let's debug this issue"). The agent should automatically invoke the relevant superartes skill.

## The Basic Workflow

The agent walks through a sequence of skills, each triggering automatically at its phase. Spec, plan, and feature branch each sit at known points in the lifecycle:

1. **brainstorming** — Activates when you describe an idea or openly state that you begin brainstorming sessions. The AI will refine your idea / concept through one-question-at-a-time dialogue, explore 2-3 alternative approaches, then present the design in chunks short enough to read. The resulting specification is then written to `docs/specs/` and committed on the **trunk branch** (`main`/`master`). External review by the other model family (Codex when you are on Claude Code, Claude when you are on Codex), then a user review-gate, before moving on. If neither is reachable it falls back to a same-model subagent, with your consent and labelled degraded.

2. **writing-plans** — Activates with the approved spec. Breaks the work into bite-sized tasks (2-5 minutes each), each with exact file paths, complete code, and verification steps — clear enough for an enthusiastic junior engineer with poor taste, no judgement, and no project context to follow. The plan is saved to `docs/plans/` and committed **on trunk**, next to the spec. External review by the other model family and a user review-gate again, with the same degraded fallback.

3. **Execution handoff** — After the plan is approved, you pick one of three execution modes:
   - **Subagent-driven (recommended)** — a fresh subagent implements each task, with two-stage review (spec compliance, then code quality) running after each. All in this session.
   - **Inline execution** — all tasks executed in this session with checkpoints for human review.
   - **Handover to a fresh thread** — the agent prints a copy-paste prompt that lets a new session pick up the plan with a clean context window. Useful when brainstorming and planning have consumed a lot of context.

4. **using-feature-branches** — The chosen executor's first step. Creates the feature branch from trunk, runs project setup, verifies the test baseline is clean. The branch only exists from this point forward — spec and plan stay on trunk.

5. **subagent-driven-development** or **executing-plans** — Carries out the tasks on the new branch. **test-driven-development** drives each task (RED-GREEN-REFACTOR: write failing test, watch it fail, write minimal code, watch it pass). **requesting-code-review** runs at task boundaries, reporting issues by severity. **commit-message** ensures consistent message formatting.

6. **finishing-a-development-branch** — Activates when all tasks are done. Verifies tests, presents options (merge / PR / keep / discard).

**The agent checks for relevant skills before any task.** Mandatory workflows, not suggestions. It's not uncommon for the agent to work autonomously for a couple of hours at a time without deviating from the plan you put together.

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

## What's Inside

### Skills Library

**Testing**
- **test-driven-development** - RED-GREEN-REFACTOR cycle (includes testing anti-patterns reference)

**Debugging**
- **systematic-debugging** - 4-phase root cause process (includes root-cause-tracing, defense-in-depth, condition-based-waiting techniques)
- **verification-before-completion** - Ensure it's actually fixed

**Collaboration**
- **brainstorming** - Socratic design refinement (integrates with Stitch for UI/UX work when available)
- **using-stitch** - UI/UX design via [Google Stitch](https://stitch.withgoogle.com/) MCP (requires [Stitch MCP server](https://stitch.withgoogle.com/docs/mcp/))
- **writing-plans** - Detailed implementation plans
- **executing-plans** - Batch execution with checkpoints
- **dispatching-parallel-agents** - Concurrent subagent workflows
- **requesting-code-review** - Pre-review checklist
- **receiving-code-review** - Responding to feedback
- **using-feature-branches** - Feature branch isolation
- **finishing-a-development-branch** - Merge/PR decision workflow
- **subagent-driven-development** - Fast iteration with two-stage review (spec compliance, then code quality)
- **external-review** - Independent external document review of specs and plans: Claude Code hosts invoke [Codex CLI](https://developers.openai.com/codex/); Codex hosts invoke Claude Code with `claude -p`. Falls back to a same-model subagent only with your consent, labelled degraded
- **external-code-review** - Independent external review of *code changes*: Claude Code hosts invoke [Codex CLI](https://developers.openai.com/codex/)'s `codex exec review`; Codex hosts invoke Claude Code headlessly with `claude -p`
- **commit-message** - Consistent commit message formatting
- **coordinating-epic-delivery** (plugin `superartes-projects`) - The Claude Code project coordinator as Delivery Manager for an epic: shaping, sequencing, one thread per PBI, acceptance gate. See [Superartes Projects](#superartes-projects-claude-code-projects)

**Meta**
- **writing-skills** - Create new skills following best practices (includes testing methodology)
- **using-superartes** - Introduction to the skills system

## Optional Dependencies

Some skills integrate with external tools when available. They are not required — when a tool is absent a skill either degrades explicitly, saying so, or stops and tells you.

| Tool | Skill | Purpose |
|------|-------|---------|
| [Google Stitch MCP](https://stitch.withgoogle.com/docs/mcp/) | using-stitch, brainstorming | AI-powered UI/UX design generation, iteration, and preview |
| [Codex CLI](https://developers.openai.com/codex/) | external-review, external-code-review, brainstorming, writing-plans | Independent second-model review when **Claude Code** is the host - design specs and plans (`external-review`) and code changes (`external-code-review`, via `codex exec review`). Linux tested; macOS (its `setsid`-free fallback is exercised on Linux) and WSL unverified; native Windows via a PowerShell runner not yet verified on a native Windows host. |
| Claude Code CLI | external-review, external-code-review | Independent second-model review when **Codex** is the host, via direct foreground `claude -p`. Linux tested; macOS and WSL unverified; native Windows unavailable. |

## Philosophy

- **Test-Driven Development** - Write tests first, always
- **Systematic over ad-hoc** - Process over guessing
- **Complexity reduction** - Simplicity as primary goal
- **Evidence over claims** - Verify before declaring success

## Changes from upstream superpowers

- **Asking second model for reviews**: Both spec and plan documents are reviewed by Codex automatically (if `codex` CLI is installed/available) when running under Claude Code - or by Claude Code (if `claude` CLI is installed/available) when running under Codex.
- **Feature branches instead of worktrees**: Replaced the `using-git-worktrees` skill with `using-feature-branches`. Uses standard `git checkout -b` instead of `git worktree add`. *Worktrees did not behave correctly in my projects which use dockerized components heavily*
- **Commit at releasable checkpoints**: Replaced the "frequent commits" philosophy with a policy of committing only at releasable checkpoints (keeping the code in "DONE" state at every commit).
- **Simplified doc paths**: Default paths changed from `docs/superpowers/specs/` and `docs/superpowers/plans/` to `docs/specs/` and `docs/plans/`.
- **Commit message skill**: Bundled `commit-message` skill for consistent commit message formatting across all artifacts (code, design docs, plans).
- **AI attribution in commits**: The `commit-message` skill records which model and session produced each commit — a `Model:`/`Session:`/`Session-URL:` footer trailer (session id and URL included only when the platform exposes them), replacing the conventional `Co-Authored-By:` trailer. Lets a commit be traced back to the exact model and thread and reopened via `claude --resume`  / `codex --resume` or, when available, in the browser.
- **Using Google Stitch for UX/UI design**: If [Google Stitch MCP](https://stitch.withgoogle.com/docs/mcp/) is installed in the harness it will be automatically used for UI/UX design work.
- **Controller-only commits**: In subagent-driven development, only the main agent commits — after reviews pass. Subagents focus on implementation.

## Attribution

Superartes is a fork of [superpowers](https://github.com/obra/superpowers) by [Jesse Vincent](https://blog.fsck.com) and the team at [Prime Radiant](https://primeradiant.com). The name "Super Artes" is Latin for "super skills" — chosen to avoid marketplace name collision with the original while preserving the spirit. If you find this work useful, consider [sponsoring Jesse's open source work](https://github.com/sponsors/obra).

## License

MIT License - see LICENSE file for details
