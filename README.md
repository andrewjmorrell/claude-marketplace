# Claude Skills Marketplace

A curated collection of skills, commands, and agents for [Claude Code](https://claude.ai/code) that automate development workflows and enforce code quality through multi-agent reviews.

## What's Inside

### Development Workflow Skills

| Skill | Command | Description |
|-------|---------|-------------|
| **Commit Work** | `/commit_work` | Stage and commit changes with an auto-generated message |
| **Commit and Push** | `/commit_push` | Commit and push in one step |
| **PWD Branch** | `/pwd_branch` | Print current working directory and branch |
| **Start Branch** | `/start_branch` | Create a new branch and worktree from an up-to-date base |
| **PR Summary** | `/pr_summary` | Generate a PR description from the branch diff |
| **Start Ticket** | `/start_ticket` | Pick up a Jira ticket, create branch and worktree |
| **Process Ticket** | `/process-ticket` | Full ticket-to-PR automation (Jira + GitHub) |

### Code Quality

| Skill | Command | Description |
|-------|---------|-------------|
| **Code Check** | `/code_check` | Multi-agent code review with up to 12 specialized agents |

`code_check` runs specialized agents in parallel, each focused on a different dimension of quality:

**General agents** (run on every project):

| Agent | Focus |
|-------|-------|
| code-reviewer | Bugs, security vulnerabilities, CLAUDE.md compliance |
| code-simplifier | Clarity, redundancy, maintainability |
| test-analyzer | Test coverage gaps and test quality |
| comment-analyzer | Comment accuracy and long-term value |
| silent-failure-hunter | Swallowed errors, empty catches, hidden failures |
| type-design-analyzer | Type invariants, encapsulation, enforcement |
| documentation-reviewer | Missing, stale, or inaccurate documentation |

**Platform agents** (auto-detected from file types):

| Agent | Detects | Focus |
|-------|---------|-------|
| android-reviewer | `.kt`, `.kts` | Kotlin idioms, Jetpack Compose best practices |
| ios-reviewer | `.swift` | Swift idioms, SwiftUI best practices |
| react-native-reviewer | `.js`, `.ts`, `.tsx` + RN | React Native patterns, bridge performance |
| flutter-reviewer | `.dart` | Dart idioms, Flutter widget lifecycle |
| web-reviewer | `.js`, `.ts`, `.html`, `.css`, `.vue`, `.svelte` | Accessibility, web performance, security |

## Installation

### Install Everything

Clone this repository and add it as a Claude Code skill source:

```bash
git clone https://github.com/andrewjmorrell/claude-marketplace.git
```

Then add it to your project's `.claude/settings.json`:

```json
{
  "permissions": {
    "allow": []
  },
  "skills": [
    {
      "path": "/path/to/claude-marketplace"
    }
  ]
}
```

### Install Individual Skills

Use the install script to copy specific skills into your project:

```bash
# Install a single skill
./scripts/install.sh commit-work /path/to/your/project

# Install multiple skills
./scripts/install.sh commit-work,commit-push,pr-summary /path/to/your/project

# Install all workflow skills
./scripts/install.sh --category workflow /path/to/your/project

# Install code-check with all its agents
./scripts/install.sh code-check /path/to/your/project

# List available skills
./scripts/install.sh --list
```

### Manual Installation

Copy the files you need into your project's `.claude/` directory:

```bash
# For a skill (copy both the skill definition and command)
cp -r skills/commit_work /path/to/your/project/.claude/skills/
cp commands/commit-work.md /path/to/your/project/.claude/commands/

# For code-check (includes agents)
cp -r skills/code_check /path/to/your/project/.claude/skills/
cp commands/code-check.md /path/to/your/project/.claude/commands/
cp -r agents /path/to/your/project/.claude/agents/
```

## Requirements

Some skills have external dependencies:

| Requirement | Skills That Need It |
|------------|-------------------|
| `git` | All skills |
| `gh` (GitHub CLI) | commit-push, pwd-branch, start-ticket, process-ticket |
| `JIRA_CLOUD_ID` env var | start-ticket, process-ticket |
| `GITHUB_REPO_OWNER` env var | process-ticket |
| `GITHUB_REPO_NAME` env var | process-ticket |
| Atlassian MCP plugin | start-ticket, process-ticket |
| GitHub MCP plugin | process-ticket |

## Repository Structure

```
catalog/                 Marketplace metadata and search index
  catalog.json           Master catalog of all plugins
skills/                  Skill definitions (SKILL.md files)
  commit_work/
  commit_push/
  pwd_branch/
  start_branch/
  pr_summary/
  start_ticket/
  process-ticket/
  code_check/
commands/                Command workflows
  commit-work.md
  commit-push.md
  pwd-branch.md
  start-branch.md
  pr-summary.md
  start-ticket.md
  process-ticket.md
  code-check.md
agents/                  Specialized review agents
  code-reviewer.md       (general)
  code-simplifier.md     (general)
  test-analyzer.md       (general)
  comment-analyzer.md    (general)
  silent-failure-hunter.md (general)
  type-design-analyzer.md  (general)
  documentation-reviewer.md (general)
  android-reviewer.md    (platform)
  ios-reviewer.md        (platform)
  react-native-reviewer.md (platform)
  flutter-reviewer.md    (platform)
  web-reviewer.md        (platform)
scripts/                 Installation and management tooling
  install.sh             Install skills into a target project
.claude-plugin/          Plugin metadata for Claude Code
```

## Contributing

To add a new skill:

1. Create `skills/{skill_name}/SKILL.md` with YAML frontmatter (`name`, `description`, `version`)
2. Create `commands/{skill-name}.md` with the full workflow steps
3. If the skill uses agents, add them to `agents/` with frontmatter (`name`, `description`, `model`, `color`)
4. Add an entry to `catalog/catalog.json`
5. Add an entry to `.claude-plugin/marketplace.json`
6. Update this README

## License

MIT
