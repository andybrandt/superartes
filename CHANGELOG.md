# Changelog

## [1.5.6] - 2026-12-18

### Changed

- **Brainstorming asks until nothing is left to assume:** clarifying questions continue until no open decision blocks the design and nothing is silently assumed, and the flowchart now loops back to questions until then. The agent follows the user when an answer reshapes the idea (flagging it for decomposition if it has grown beyond a single spec), and looks facts up in code or documentation instead of asking the user. Questions are still asked one at a time; batched "grilling" rounds were considered and deliberately not adopted.

## superartes-projects [0.1.2] - 2026-12-07

### Fixed

- **superartes-projects was skipped by claude.ai sync** ("requires .claude-plugin/plugin.json ... set strict: false in marketplace.json to use inline manifest"). Its marketplace entry now sets `"strict": false`, so claude.ai accepts the entry as the plugin's manifest.

## superartes-projects [0.1.1] - 2026-12-07

### Fixed

- **Core Superartes failed to sync on claude.ai** ("plugin.json must be at .claude-plugin/plugin.json at the plugin root ... found nested") because 0.1.0 shipped `plugins/superartes-projects/.claude-plugin/plugin.json` inside the core plugin's tree. The nested manifest is removed; the marketplace entry is now the projects plugin's manifest, and a static check forbids nested manifests.

## superartes-projects [0.1.0] - 2026-12-06

### Added

- **New plugin `superartes-projects`** for Claude Code projects, listed as a second entry in this marketplace. Its skill `coordinating-epic-delivery` makes the project coordinator act as Delivery Manager for an epic: shaping (in a shaping thread for decomposition), sequencing, one thread per PBI from a brief, an acceptance gate that reads your own acceptance in the thread, re-planning and close-out. A SessionStart hook in this plugin only points the coordinator at the skill and stays silent in threads and outside projects. Core Superartes is unchanged.

## [1.5.5] - 2026-11-19

### Changed

- **Code reviewers back every finding with a concrete case:** the `requesting-code-review` reviewer template now requires "this input or situation leads to this wrong result" for each issue ("No case, no issue"), asks the reviewer to re-read the lines before reporting (the caller exists, the code really is unused across the whole repository, configuration and string references included), and forbids vague advice, personal style preferences and layers the problem does not need. The `subagent-driven-development` spec reviewer likewise needs a concrete case per issue.
- **Reviews use a numbered, plain-language format:** issues are numbered consecutively across Critical, Important and Minor, so the user can answer "fix 2 and 5". Each issue says what the code does, the problem, the fix and what happens if it is skipped. The reviewer's final message must be the whole review, not a summary of it.
- **Reviews judge scale against the stated load:** the reviewer reads the README, judges scalability against the load it finds there or in the deployment configuration (check-then-write races, repeated work, ever-growing lists, a query per item), and reports the **Assumed load** and its source, plus what it did **Not check**.

## [1.5.4] - 2026-11-19

### Changed

- **Commit attribution names the model that made the changes:** the `commit-message` skill's `Model:` line now records the model that did the work, not the one composing the message, since the skill may run on a different model. Several models are listed comma-separated.

## [1.5.3] - 2026-11-19

### Changed

- **Brainstorming weighs DRY and fitting design patterns (fixes #3):** a new key principle applies a well-known design pattern when one fits, within YAGNI, and YAGNI now also removes overengineering. The fallback spec reviewer checks for designs that rebuild what already exists or miss a fitting pattern.

## [1.5.2] - 2026-11-19

### Changed

- **Plans are verified by reading, not by running them:** `writing-plans` forbids applying a plan's edits, running its tests or writing its code to "prove" the plan, which implemented the work twice. Cheap reading checks remain allowed, and a short throwaway spike is allowed for a genuine design unknown, with the user told.
- **Plans state a confidence level:** the plan is presented with a 0–100% confidence assessment based on reading alone, explained when it is below 90%.
- **New plugin icon (fixes #6):** a vector mosaic icon replaces the old one; Codex uses `assets/icon.svg` for the composer and `assets/icon.png` as its logo.

## [1.5.1] - 2026-10-16

### Changed

- **External document reviews ask for proportionate design:** `external-review` now includes the product's purpose, intended users, scale and roadmap in the reviewer prompt; asks spec reviewers about proven patterns and plan reviewers about tests in each task; calibrates logic, security and edge-case gaps as issues and unreasoned design preferences as not; and asks whether the design is more complex than the requirements and current scale need, blocks stated future directions, or adds unnecessary dependencies or special cases.
- **Code reviewers check cyclomatic complexity:** the `requesting-code-review` reviewer checklist now asks about unnecessary deep nesting and branch-heavy functions.

## [1.5.0] - 2026-09-28

### Changed

- **Independent reviews work in both controller directions:** Claude Code invokes Codex for document and code reviews through background runners with completion files; Codex invokes Claude Code through a direct, foreground `claude -p` command. The Codex direction replaces the earlier managed adapter and keeps the user's Claude model selection. Linux behavior and deterministic runner tests were verified; native Windows remains unavailable for the Codex direction.
- **Codex review disclosure is explicit:** Installation guidance explains what review material goes to Claude and how to authorize reviews globally, per repository, or per request. Installing the plugin alone does not grant that authorization.
- **Commit attribution distinguishes human and agent edits:** The `commit-message` skill now records the harness, marks mixed commits with `+ direct edits by the human user.`, and uses `Human edits by the user.` for wholly human changes.

## [1.4.5] - 2026-08-19

### Changed

- **Codex and Stitch skill guidance:** Updated the Superartes bootstrap flow for Codex task tracking and added a Claude Code design-skill choice to the Stitch workflow.
- **Gemini CLI support removed:** Removed Gemini-specific integration files and updated installation guidance after the CLI was discontinued.

## [1.4.4] - 2026-07-09

### Changed

- **`subagent-driven-development` now spells out how the *same* implementer fixes review findings**: The "If reviewer finds issues" guidance previously said only "Implementer (same subagent) fixes them" without saying how to re-engage that instance. It now tells the controller to prefer **resuming the prior subagent** where the runtime supports it (e.g. Claude Code: message it by id/name) - that instance still holds the code it just wrote, so a terse "review found X, fix it, re-run tests" is enough context - and to fall back to re-dispatching a fresh implementer with the **diff plus the findings** when the runtime cannot resume an agent. This keeps the fix -> re-review loop with the author of the code rather than the controller (reinforcing the existing "don't fix manually / context pollution" rule) while staying correct across the non-Claude-Code hosts superartes targets.

## [1.4.3] - 2026-07-07

### Added

- **`external-code-review` now works under Codex hosts**: The skill now supports the symmetric path where Codex invokes Claude Code headlessly with `claude -p` for an independent second-model review. The Codex-host process detects `claude`, selects the same review scopes as the Claude-host path, writes the review prompt to a temp file, feeds it to Claude through stdin, captures stdout/stderr separately, and falls back to the best Codex-host review isolation available when Claude is missing or fails. Production guidance explicitly does not pass `--model`; user configuration controls Claude's model and authentication.

## [1.4.2] - 2026-07-07

### Changed

- **Task-list terminology is now platform-agnostic**: Core skills now refer to the visible checklist capability as the "task-list tool" instead of hard-coding `TodoWrite` in workflow instructions and flowcharts. `using-superartes` defines the capability once, tells agents to discover the available runtime tool, and falls back to an inline checklist when no tool exists. Platform mapping docs now describe known equivalents as mappings for that capability rather than assuming Claude Code tool names are stable across harnesses.

### Fixed

- **OpenCode smoke-test setup handles the current repo layout**: `tests/opencode/setup.sh` no longer assumes a legacy `lib/` directory exists before it can install the plugin fixture.

## [1.4.1] - 2026-07-04

### Fixed

- **`external-code-review` no longer loses the review-file path in Codex's output stream**: `codex exec review` streams a large exec/event log (hundreds of KB — ~277 KB in the reported case) to stdout, which overflowed the Bash tool's output cap and buried the `REVIEW FILE:` status line. The agent then could not see — or reliably recover — the random `mktemp` path and had to guess it. Step 3 now redirects Codex's stdout/stderr to a per-run log file (`... -o "$OUT" >"$LOG" 2>&1`) and prints the exit code, review path, and log path on separate lines, so the review path is always visible even under truncation. The unique `mktemp` name is deliberately kept (parallel Claude Code sessions across projects can run reviews concurrently, so a fixed name could collide); on a failed or empty run the skill now points at the log file for the cause.

## [1.4.0] - 2026-07-04

### Added

- **External code review skill (`external-code-review`)**: A new skill that runs Codex's purpose-built `codex exec review` in headless mode to give *code changes* an independent second-model review — a genuinely different model family (OpenAI GPT vs Claude) — with a Claude `code-reviewer` subagent fallback when Codex is unavailable. It is the sibling of `external-review` (which reviews documents) and **complements — does not replace** — the per-task Claude review. Scope is chosen with Codex's native flags (`--base <trunk>` before merge, `--uncommitted` for high-risk pre-commit changes, `--commit <sha>` on request); no custom prompt is composed (Codex rejects a prompt combined with a scope flag), so the reviewer relies on repo-resident context (committed spec, plan, `CLAUDE.md`, commit messages). Recommended before merging and self-invoked by the agent for substantive high-risk changes (auth, data migrations, money, concurrency, public interfaces). Integrated into `requesting-code-review` (new "second model" subsection) and `finishing-a-development-branch` (new pre-options **Step 2.5 decision gate**: stop for the user's yes/skip before integrating, auto-run when no user is present, and it does not alter the four merge/PR options). Feedback triage reuses `receiving-code-review`.

  **Platform support in this release:** external code review is wired for **Claude Code as the host only** — Claude invokes Codex as the external reviewer. The symmetric arrangement (Codex as the host invoking `claude` headless as the reviewer) is **planned but not yet implemented**; on non-Claude-Code hosts the skill uses its Claude-subagent fallback. This release ships now so Claude Code users can use it without waiting for the Codex-host side.

- **Mixed human/AI commit marker (`commit-message`)**: Commits that also contain manual edits the user made directly (not authored by the agent) now get a final trailer line `+ direct edits by user.`, so the history distinguishes purely-AI commits from ones with hands-on human intervention. (When the work is *wholly* the user's, the existing step-0 rule still applies — no trailer at all.)

### Changed

- **Trunk detection treats `master` as first-class (`finishing-a-development-branch`)**: Base-branch determination now detects the trunk by which branch actually exists (`git rev-parse --verify master` / `main`) and yields the branch *name*, instead of a merge-base probe that tried `main` first and only produced a commit SHA. Repos that use `master` are no longer resolved behind `main`; when both exist the skill asks.

### Fixed

- **Robust session id in `commit-message` (P2)**: The `Session:` trailer value now comes primarily from the `CLAUDE_CODE_SESSION_ID` environment variable (the exact `claude --resume` UUID), falling back to a git-repository-root-based newest-transcript heuristic only when the variable is empty. This replaces the previous `pwd`-based `ls -t | head -1` derivation, which picked the wrong session when several were active or an empty value when committing from a subdirectory. When neither source yields a value the line is omitted rather than fabricated.
- **Concurrency-safe temp paths in `external-review` (P3)**: The document-review skill now uses per-invocation `mktemp` files for both the prompt and the output instead of fixed `/tmp/external-review-*.md` names, so concurrent reviews on one host no longer clobber each other. The skill also now removes the output file after reading it (the wrapper already removed the prompt file).

## [1.3.0] - 2026-07-02

### Changed

- **External review switched from Gemini CLI to Codex CLI**: The `gemini-review` skill was renamed to `external-review` and now drives [Codex CLI](https://developers.openai.com/codex/) (`codex exec`) as the default external reviewer instead of Gemini CLI. The Claude subagent fallback (used when no external CLI is available) is unchanged. Callers `brainstorming` and `writing-plans` now invoke `superartes:external-review`.
  - **Why Gemini was dropped**: the `gemini` CLI command was deprecated for private/consumer accounts and stopped working in headless mode, and its intended replacement (Antigravity CLI) has no non-interactive mode, making it unusable as an automated reviewer. [Announcementi](https://developers.googleblog.com/an-important-update-transitioning-gemini-cli-to-antigravity-cli/). 
  - Codex is invoked read-only (`--sandbox read-only`) with `--output-last-message` to capture just the final review text (chosen over `--json`, which emits a JSONL event stream that would need parsing). Authentication and model configuration are the user's responsibility — the plugin does not attempt to resolve Codex auth. If the host sandboxes Bash without network access, the wrapper must be run outside the sandbox so Codex can reach its provider.
  - The wrapper script `invoke-gemini.sh` was renamed to `invoke-codex.sh` and now feeds the prompt to `codex exec -` via stdin (still avoiding shell-escaping and the Bash "Unhandled node type: pipeline" sandbox prompt).
- **Commit attribution reversed — commits now record model and session (`commit-message`)**: The prior policy of no AI attribution (no co-author trailer) is reversed. Before composing a message the agent runs an explicit attribution check, then appends a footer trailer to every commit: `Model:` (the exact model identifier, e.g. `claude-opus-4-8[1m]`; always emitted), `Session:` (the platform's resumable session id, local transcript id, or thread id — under Claude Code the local UUID accepted by `claude --resume`, found as the newest `~/.claude/projects/<project-dir>/<uuid>.jsonl`), and `Session-URL:` (a browser/share URL for the exact thread — e.g. a `claude.ai/code` or Codex thread URL — included only when the platform actually exposes one, never invented). This lets a commit be traced back to the exact model and thread that produced it and reopened from the CLI or browser. The `Co-Authored-By:` trailer is intentionally dropped — the `Model` line supersedes it. The scheme is platform-neutral: Codex, Cursor, Gemini, and OpenCode emit `Model` plus their own session identifier and URL when available.

## [1.2.2] - 2026-04-30

### Fixed

- **Codex marketplace plugin visibility**: Changed the self-hosted Codex marketplace entry to use a Git URL source for the root plugin instead of a local `./` source. Codex could clone and register the marketplace, but skipped the plugin entry in `/plugins` when resolving the root plugin as a local source.
- **Codex plugin validation**: Updated the metadata validator to require the Git URL marketplace source shape so this install failure does not regress.

## [1.2.1] - 2026-04-30

### Added

- **Codex plugin manifest**: Added `.codex-plugin/plugin.json` so Superartes can be installed as a Codex plugin rather than only through native skill symlinks.
- **Self-hosted Codex marketplace**: Added `.agents/plugins/marketplace.json` so the repository can be registered with `codex plugin marketplace add andybrandt/superartes`.
- **Codex plugin assets**: Added a composer SVG icon and PNG logo for the Codex plugin install surface.
- **Codex plugin metadata validation**: Added `tests/codex-plugin/run-tests.sh` and validator coverage for JSON shape, referenced assets, skill paths, marketplace metadata, and version synchronization across plugin manifests.

### Changed

- **Codex installation docs**: Updated README and Codex-specific docs to make plugin marketplace installation the primary Codex install path. Manual clone/symlink instructions now live only in Codex fallback docs for older Codex versions or other tools/models that rely on native skill discovery.
- **Version sync**: Bumped package and plugin manifests to `1.2.1`, including Claude, Cursor, and Codex metadata.

## [1.2.0] - 2026-04-30

### Added

- **Handover to a fresh thread (writing-plans)**: Third execution option in the Execution Handoff. After plan approval the user now picks between (1) subagent-driven execution (recommended), (2) inline execution, or (3) handover — the agent prints a self-contained copy-paste prompt that a fresh session can use to execute the plan with a clean context window. Useful when brainstorming and plan-writing have consumed a large fraction of the original context. The handover prompt template covers plan/spec paths, trunk branch + plan commit SHA, suggested feature branch name, execution mode, required sub-skill, and project-specific notes learned in the originating session.
- **Decision rubric in Execution Handoff**: Heuristics for when to recommend handover (many turns consumed, summarization triggered, plan is self-contained) vs. staying in-session (significant project state was learned that isn't captured in the plan or spec).
- **AGENTS.md**: Top-level file mirroring `CLAUDE.md` for agent platforms (Codex, OpenCode, Gemini CLI) that look for `AGENTS.md` rather than `CLAUDE.md`.

### Changed

- **Branch-lifecycle convention made explicit**: The convention — spec on trunk (`main`/`master`), plan on trunk, feature branch created only at execution start (by `using-feature-branches`, called from `executing-plans` or `subagent-driven-development`), branch merged back at finish — is now stated explicitly in `brainstorming`, `writing-plans`, `executing-plans`, and `subagent-driven-development`. Previously this was implicit and contradicted by the wording in some skills.
- **Execution Handoff section restructured (writing-plans)**: Replaced the prose section with a structured layout — menu, decision rubric, per-option subsections, required-content checklist, and fillable handover prompt template. Voice unified to first-person across all three options.
- **README workflow walkthrough**: Rewrote the "Basic Workflow" section to reflect the corrected branch convention and to introduce the three execution choices.
- **README tagline**: Opening paragraph now mentions "designs & plans, reviews" alongside the existing TDD/debugging/subagent-driven keywords.
- **.gitignore cleanup**: Removed stale local scratch entries `inspo` and `triage/`, while keeping dependency directories ignored.

### Fixed

- **writing-plans Context line wrongly attributed branch creation to brainstorming**: The skill said "This should be run in a dedicated feature branch (created by brainstorming skill)" — but brainstorming has never invoked `using-feature-branches`. Corrected to state that writing-plans runs on trunk and the feature branch is created later, by the executor skill.
- **Phantom integration claim in using-feature-branches**: The "Called by:" list included "**brainstorming** (Phase 4) - REQUIRED when design is approved..." — but brainstorming has no Phase 4 and never invokes using-feature-branches. Removed.
- **Stale version references in CLAUDE.md and AGENTS.md**: The Project Overview paragraph in both files said "Version 1.1.2" despite the plugin being at 1.1.3 and 1.1.4 in package.json/marketplace.json. Brought into sync at 1.2.0.

### Removed

- **CODE_OF_CONDUCT.md**: Legacy file from upstream fork; not maintained.
- **RELEASE-NOTES.md**: Superseded by this `CHANGELOG.md`.

## [1.1.4] - 2026-04-30

### Fixed

- **Problem firing Gemini reviews from Codex**: Added instructions for Codex to run review script outside its sandbox always.

## [1.1.3] - 2026-04-18

### Fixed

- **Incorrect commit messages - skill not used**: Added directive in main SKILL.md to ensure `commit-message` skills is always used whenever AI commits.

## [1.1.2] - 2026-04-17

### Fixed
- **gemini-review permission prompt reduction**: Use Write tool instead of bash heredoc for creating the prompt temp file (eliminates `file_redirect` permission prompt). Inlined `review-guidelines.md` content into SKILL.md (eliminates Read tool permission prompt). Net result: invoking gemini-review now requires only one permission prompt (the `bash:*` for invoke-gemini.sh) instead of three.

## [1.1.1] - 2026-04-16

### Fixed
- **gemini-review cross-platform fix**: Replaced inline pipe invocation (`cat | gemini`) with a two-step approach using a temp file and `invoke-gemini.sh` wrapper script. Eliminates Claude Code's "Unhandled node type: pipeline" sandbox prompt that blocked every Gemini invocation with no way to permanently accept. Also changed `which gemini` to `command -v gemini` for better portability across bash variants.

## [1.1.0] - 2026-04-14

### Added
- **gemini-review skill**: New skill for automated external document review via [Gemini CLI](https://github.com/google-gemini/gemini-cli). Invokes Gemini in headless, read-only mode (`--approval-mode plan -m pro`) to independently review design specs and implementation plans. Falls back to a Claude subagent review (using existing reviewer prompt templates) when Gemini CLI is not available. Triages feedback into accept/reject/escalate buckets. This is the first feature significantly differentiating Superartes from the upstream Superpowers fork.
- **External review step in brainstorming**: After spec self-review, brainstorming now invokes `gemini-review` before the user review gate.
- **External review step in writing-plans**: After plan self-review, writing-plans now invokes `gemini-review` before offering execution options.
- **Explicit user review gate in writing-plans**: Added a proper user review gate between external review and execution handoff (previously users relied on the execution choice prompt as an ad-hoc review point).

## [1.0.4] - 2026-04-13

### Changed
- **verification-before-completion**: Added explicit "Before Committing" section requiring invocation of `commit-message` skill before any `git commit`.
- **writing-skills**: Added "Plugin Version Sync" section to deployment checklist — documents all manifest files that must be kept in sync for marketplace updates to work.

## [1.0.3] - 2026-04-13

### Added
- **using-stitch skill**: New skill for UI/UX design using [Google Stitch](https://stitch.withgoogle.com/) MCP. Covers project setup, design system creation (colors, typography, roundness), screen generation, variant exploration, and iterative preview workflow. Requires the Stitch MCP server to be connected.
- **Stitch integration in brainstorming**: Brainstorming skill now checks for Stitch MCP availability when the work involves UI/UX. If present, Stitch replaces the Visual Companion for UI design work; Visual Companion remains available for non-UI visuals (architecture diagrams, flow charts).

## [1.0.2] - 2026-04-13

### Removed
- **Deprecated commands folder**: Removed `commands/` directory (`brainstorm.md`, `execute-plan.md`, `write-plan.md`) — superseded by the Skill tool system.
- **Legacy skills migration warning**: Removed check for `~/.config/superartes/skills` from `hooks/session-start` — this was carried over from superpowers and never applied to superartes.

## [1.0.1] - 2026-03-29

### Changed
- **Controller commits, not subagents**: In subagent-driven-development, only the main agent (controller) commits — after both reviews pass, using the `commit-message` skill. Subagents no longer commit. This ensures consistent commit messages and gives the controller the opportunity to make additional modifications before committing.
- **Commit-message skill used for all artifacts**: Brainstorming design docs and implementation plans are now committed using the `commit-message` skill for consistent formatting.

## [1.0.0] - 2026-03-27 (superartes)

### Changed
- Renamed plugin from "superpowers" to "superartes" to avoid marketplace name collision with obra/superpowers
- Fresh versioning starting at v1.0.0
- Based on superpowers v5.0.6 fork (5.0.6-andy.2)
- Added commit-message skill with cross-references
- Author changed to Andy Brandt in all manifests

## [5.0.6-andy.2] - 2026-03-27 (andybrandt fork)

### Added

- **commit-message skill**: Bundled commit message formatting skill (short one-line messages, version prefix format, `fixes #N` convention, version tagging). Previously a personal skill, now part of the plugin for consistent use by all agents and subagents.
- Cross-references to `commit-message` skill in `verification-before-completion`, `finishing-a-development-branch`, and `writing-plans` skills.

## [5.0.6-andy.1] - 2026-03-27 (andybrandt fork)

### Changed

- **Feature branches instead of worktrees**: Replaced `using-git-worktrees` skill with `using-feature-branches`. Uses standard `git checkout -b` instead of `git worktree add`. Removed worktree cleanup from `finishing-a-development-branch`. Updated all cross-references.
- **Commit policy**: Replaced "frequent commits" with "commit at releasable checkpoints" — all tests pass, codebase works, change is coherent. Affects `writing-plans` and `subagent-driven-development` skills.
- **Simplified doc paths**: Default paths for specs and plans changed from `docs/superpowers/specs/` and `docs/superpowers/plans/` to `docs/specs/` and `docs/plans/`.
- **Fork metadata**: Plugin description, version, and URLs updated to identify this fork. Installation instructions point to `andybrandt/superpowers-andy`.

### Added

- `CLAUDE.md` for Claude Code project guidance
- `docs/installing-fork-in-claude-code.md` — installation guide for this fork

## [5.0.5] - 2026-03-17

### Fixed

- **Brainstorm server ESM fix**: Renamed `server.js` → `server.cjs` so the brainstorming server starts correctly on Node.js 22+ where the root `package.json` `"type": "module"` caused `require()` to fail. ([PR #784](https://github.com/obra/superpowers/pull/784) by @sarbojitrana, fixes [#774](https://github.com/obra/superpowers/issues/774), [#780](https://github.com/obra/superpowers/issues/780), [#783](https://github.com/obra/superpowers/issues/783))
- **Brainstorm owner-PID on Windows**: Skip `BRAINSTORM_OWNER_PID` lifecycle monitoring on Windows/MSYS2 where the PID namespace is invisible to Node.js. Prevents the server from self-terminating after 60 seconds. The 30-minute idle timeout remains as the safety net. ([#770](https://github.com/obra/superpowers/issues/770), docs from [PR #768](https://github.com/obra/superpowers/pull/768) by @lucasyhzhu-debug)
- **stop-server.sh reliability**: Verify the server process actually died before reporting success. Waits up to 2 seconds for graceful shutdown, escalates to `SIGKILL`, and reports failure if the process survives. ([#723](https://github.com/obra/superpowers/issues/723))

### Changed

- **Execution handoff**: Restore user choice between subagent-driven-development and executing-plans after plan writing. Subagent-driven is recommended but no longer mandatory. (Reverts `5e51c3e`)
