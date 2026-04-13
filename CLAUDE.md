# CLAUDE.md

This file provides guidance to Claude Code when working with code in this repository.

## Repository Purpose

This is the Claude Skills Marketplace — a curated collection of reusable skills, commands, and agents for Claude Code. Users browse the catalog, select what they need, and install individual components into their own projects.

## Structure

```
catalog/         Marketplace catalog with metadata, categories, and search index
  catalog.json   Master catalog of all available plugins
skills/          Skill definitions (SKILL.md with metadata and trigger descriptions)
commands/        Command workflows (step-by-step instructions Claude follows)
agents/          Agent definitions (specialized reviewers used by code_check)
scripts/         Installation and management tooling
.claude-plugin/  Plugin metadata for Claude Code discovery
```

## How Skills Work

Each skill has two files:
- **SKILL.md** in `skills/{name}/` — YAML frontmatter with `name`, `description`, `version` plus a human-readable summary used for skill discovery and matching
- **Command file** in `commands/` — the complete step-by-step workflow Claude follows when the skill is invoked

The command filename uses hyphens (e.g., `commit-work.md`) and pairs with its skill directory using underscores (e.g., `skills/commit_work/`).

## Agents

Agents are specialized reviewers used by the `code_check` skill. They fall into two groups:
- **General agents** (7): Run on every project — code-reviewer, code-simplifier, test-analyzer, comment-analyzer, silent-failure-hunter, type-design-analyzer, documentation-reviewer
- **Platform agents** (5): Auto-detected from file types — android-reviewer, ios-reviewer, react-native-reviewer, flutter-reviewer, web-reviewer

Agent files have YAML frontmatter with `name`, `description`, `model`, and `color`.

## Conventions for Adding New Skills/Commands

- Command filenames use hyphens and must match their skill directory name (e.g., `commands/foo-bar.md` pairs with `skills/foo_bar/SKILL.md`)
- SKILL.md files must include YAML frontmatter with `name`, `description`, and `version`
- Agent files must include YAML frontmatter with `name`, `description`, `model`, and `color`
- Command files should include error handling instructions (stop on failure, report which step failed)
- Update `catalog/catalog.json` when adding or modifying any plugin
- Update `.claude-plugin/marketplace.json` when adding new plugins
- All agent definitions should specify what they should NOT report to avoid overlap between agents

## Catalog Schema

Each plugin entry in `catalog.json` includes:
- `id` — unique identifier (kebab-case)
- `name` — human-readable display name
- `version` — semver version
- `category` — one of: workflow, code-quality, agents-general, agents-platform
- `description` — one-line description
- `tags` — array of searchable tags
- `requires` — tools, environment variables, and MCP plugins needed
