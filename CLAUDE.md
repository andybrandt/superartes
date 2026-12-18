# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Superartes is a composable skills library that provides structured development workflows for AI coding agents (Claude Code, Cursor, Codex, OpenCode). It enforces discipline through skills that trigger automatically: brainstorming before coding, TDD, systematic debugging, subagent-driven development with two-stage review, and feature branch isolation. Version 1.5.6. Fork of obra/superpowers.

## Repository Structure

```
skills/           # Core product - each subdirectory is one skill with SKILL.md + optional supporting files
agents/           # Agent definitions (e.g., code-reviewer.md) with YAML frontmatter
hooks/            # Session-start hooks for Claude Code and Cursor (hooks.json, hooks-cursor.json)
  session-start   # Bash script that injects using-superartes skill content on session start
  run-hook.cmd    # Windows polyglot wrapper for hooks
tests/            # Test suites organized by test type
  claude-code/    # Automated skill tests using `claude -p` headless mode
  brainstorm-server/  # Node.js tests for the brainstorming WebSocket server
  skill-triggering/   # Tests that skills activate for correct prompts
  explicit-skill-requests/  # Tests for explicit skill invocation
  subagent-driven-dev/      # End-to-end workflow tests with scaffold projects
docs/             # Design specs, implementation plans, and platform-specific READMEs
.claude-plugin/   # Claude Code plugin manifest (plugin.json, marketplace.json)
.cursor-plugin/   # Cursor plugin manifest (plugin.json)
.codex-plugin/    # Codex plugin manifest (plugin.json)
.codex/           # Codex installation instructions
.opencode/        # OpenCode plugin loader
plugins/superartes-projects/  # Second plugin, Claude Code projects only: coordinator skill and hook, own version
```

## Key Architectural Concepts

- **Skills** are the core product. Each skill is a `SKILL.md` with YAML frontmatter (`name`, `description`) plus optional reference files. Skills are NOT code - they are structured documentation that guides agent behavior.
- **SKILL.md frontmatter** `description` must start with "Use when..." and describe only triggering conditions, never the workflow itself (agents shortcut by following descriptions instead of reading the full skill).
- **Session-start hook** (`hooks/session-start`) injects `using-superartes` skill content into every conversation. This is the bootstrap mechanism - it tells the agent to check for and invoke relevant skills before any action.
- **Multi-platform**: Plugin manifests and loaders exist for Claude Code (`.claude-plugin/`), Cursor (`.cursor-plugin/`), Codex (`.codex-plugin/`), and OpenCode (`.opencode/`). Each platform has its own integration format and tool mapping.
- **Brainstorm server**: `skills/brainstorming/scripts/server.cjs` is a Node.js WebSocket server for visual brainstorming companion. Uses CommonJS (not ESM) due to root `package.json` having `"type": "module"`.

## Running Tests

### Brainstorm server tests (Node.js, fast):
```bash
cd tests/brainstorm-server && npm test
```

### Claude Code skill tests (requires `claude` CLI in PATH):
```bash
cd tests/claude-code
./run-skill-tests.sh                    # Fast tests (~2 min each)
./run-skill-tests.sh --integration      # Full workflow tests (10-30 min)
./run-skill-tests.sh --test <file>.sh   # Single test
./run-skill-tests.sh --verbose          # Show full Claude output
```

### superartes-projects tests (deterministic, seconds):
```bash
bash tests/superartes-projects/test-hook.sh
bash tests/superartes-projects/static-checks.sh
```

### Skill triggering tests:
```bash
cd tests/skill-triggering && ./run-all.sh
cd tests/explicit-skill-requests && ./run-all.sh
```

## Version Files

Version must be updated in all of these files when bumping (the Codex plugin validator, `tests/codex-plugin/validate-codex-plugin.py`, enforces that the manifest versions all match `package.json`):
- `package.json` — `version` field
- `.claude-plugin/plugin.json` — `version` field
- `.claude-plugin/marketplace.json` — `plugins[0].version` field
- `.cursor-plugin/plugin.json` — `version` field
- `.codex-plugin/plugin.json` — `version` field
- `CLAUDE.md` — version reference in Project Overview paragraph
- `CHANGELOG.md` — a new `## [X.Y.Z] - YYYY-MM-DD` entry at the top, describing what changed for users (shipped skills and manifests, not plans or specs)

Then tag the version commit `vX.Y.Z` and push both the commit and the tag.

The `superartes-projects` plugin is versioned separately, in `.claude-plugin/marketplace.json` `plugins[1].version` only. Its marketplace entry is its manifest (`"strict": false`, which claude.ai requires for an inline manifest): never add a `.claude-plugin/plugin.json` under `plugins/`, because claude.ai then refuses to sync the core plugin (its source `./` contains the nested manifest). `tests/superartes-projects/static-checks.sh` checks this. Core version bumps do not touch it. Its releases also get a `CHANGELOG.md` entry, headed `## superartes-projects [X.Y.Z] - YYYY-MM-DD`.

## Development Guidelines

- **Line endings**: `.gitattributes` enforces LF for all text files. The `run-hook.cmd` is a polyglot (cmd + bash) and must keep LF.
- **Skill creation follows TDD**: Write failing test (baseline without skill), write minimal skill, close loopholes. See `skills/writing-skills/SKILL.md`.
- **Flowcharts use Graphviz DOT syntax** inline in skills. Render with `skills/writing-skills/render-graphs.js`.
- **Cross-references between skills**: Use `superartes:skill-name` notation, never `@` file links (which force-load and burn context).
- **Token efficiency matters**: Skills load into agent context. Target <150 words for frequently-loaded skills, <500 for others.
