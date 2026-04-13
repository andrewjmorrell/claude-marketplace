# Code Check

Run a comprehensive, multi-agent code review on the current branch's changes compared to the base branch. Optionally includes uncommitted changes.

## Arguments

`[review-aspects]` — Optional space-separated list of aspects to review. Defaults to `all`.

Available aspects:
- `code` — code-reviewer agent (bugs, guidelines, quality)
- `simplify` — code-simplifier agent (clarity, maintainability)
- `tests` — test-analyzer agent (coverage quality, gaps)
- `comments` — comment-analyzer agent (accuracy, long-term value)
- `errors` — silent-failure-hunter agent (silent failures, error handling)
- `types` — type-design-analyzer agent (invariants, encapsulation)
- `docs` — documentation-reviewer agent (missing, stale, or inaccurate documentation)
- `android` — android-reviewer agent (Kotlin idioms, Jetpack Compose best practices)
- `ios` — ios-reviewer agent (Swift idioms, SwiftUI best practices)
- `react-native` — react-native-reviewer agent (JS/TS idioms, React Native best practices)
- `flutter` — flutter-reviewer agent (Dart idioms, Flutter best practices)
- `web` — web-reviewer agent (JS/TS idioms, React/Next.js/Vue/Svelte/Angular, accessibility, web performance, security)
- `all` — run all applicable agents (default)

## Allowed Tools

Bash, Glob, Grep, Read, Agent

## Workflow

### Step 1 — Determine the base branch and current branch

Run the following commands in parallel using Bash:

1. Get the current branch name:
   ```
   git rev-parse --abbrev-ref HEAD
   ```
2. Detect the base branch. Try `main` first, then `master`:
   ```
   git show-ref --verify --quiet refs/heads/main && echo "main" || (git show-ref --verify --quiet refs/heads/master && echo "master" || echo "UNKNOWN")
   ```
3. Check for uncommitted changes (staged + unstaged + untracked):
   ```
   git status --porcelain
   ```

If the current branch IS the base branch, **stop immediately** and tell the user: "You are on the base branch. Please checkout a feature branch with changes to review."

If the base branch is `UNKNOWN`, **stop immediately** and tell the user: "Could not detect a base branch (tried `main` and `master`). Please specify the base branch."

### Step 2 — Handle uncommitted changes

If `git status --porcelain` returned output (there are uncommitted changes):

1. Present the list of uncommitted files to the user.
2. Ask: "There are uncommitted changes in the working directory. Should these be included in the code check?"
3. Wait for the user's response before continuing.
4. Store their answer for use in Step 3.

If there are no uncommitted changes, proceed directly to Step 3.

### Step 3 — Gather the diff

Compute the merge base:
```
git merge-base {base-branch} HEAD
```

**If uncommitted changes should be included** (user said yes in Step 2):
- Get the combined diff (committed branch changes + uncommitted working tree changes vs the merge base). Run both commands and concatenate their output:
  ```
  git diff {merge-base}...HEAD
  ```
  ```
  git diff HEAD
  ```
- Also get the list of all changed files:
  ```
  git diff --name-only {merge-base}...HEAD
  ```
  ```
  git diff --name-only HEAD
  ```
  Deduplicate the combined file lists.

**If uncommitted changes should NOT be included** (user said no, or there were none):
- Get the committed diff only:
  ```
  git diff {merge-base}...HEAD
  ```
- Get the list of changed files:
  ```
  git diff --name-only {merge-base}...HEAD
  ```

If the diff is empty, **stop immediately** and tell the user: "No changes found between the current branch and `{base-branch}`."

### Step 4 — Determine applicable review agents

Based on the changed files and the user's requested aspects, determine which agents to launch.

**Aspect-to-agent mapping:**
| Aspect     | Agent                  | Applies when                                      |
|------------|------------------------|---------------------------------------------------|
| code       | code-reviewer          | Any code files changed                             |
| simplify   | code-simplifier        | Any code files changed                             |
| tests      | test-analyzer          | Any code files changed (checks for test coverage)  |
| comments   | comment-analyzer       | Any code files changed                             |
| errors     | silent-failure-hunter  | Files contain error handling (try/catch, .catch, error callbacks, fallback logic) |
| types      | type-design-analyzer   | Files contain type/interface/class definitions      |
| docs       | documentation-reviewer | Any documentation files changed, or code changes that add public APIs, features, config, or dependencies |
| android    | android-reviewer       | Any `.kt` or `.kts` files changed                  |
| ios        | ios-reviewer           | Any `.swift` files changed                         |
| react-native | react-native-reviewer | Any `.js`, `.jsx`, `.ts`, `.tsx` files changed in a React Native project (detect via `react-native` in `package.json` dependencies) |
| flutter    | flutter-reviewer       | Any `.dart` files changed                          |
| web        | web-reviewer           | Any `.js`, `.jsx`, `.ts`, `.tsx`, `.html`, `.css`, `.scss`, `.vue`, `.svelte` files changed in a web project (NOT React Native) |

**Platform detection**: When the user specifies `all` (default), automatically detect the platform from the changed files. Check `package.json` to distinguish between web and React Native projects:
- If any `.kt` or `.kts` files are in the changed file list, include the `android-reviewer` agent
- If any `.swift` files are in the changed file list, include the `ios-reviewer` agent
- If any `.dart` files are in the changed file list, include the `flutter-reviewer` agent
- If any `.js`, `.jsx`, `.ts`, `.tsx` files are in the changed file list:
  - If `react-native` appears as a dependency in `package.json`, include the `react-native-reviewer` agent
  - Otherwise, include the `web-reviewer` agent
- If any `.html`, `.css`, `.scss`, `.vue`, `.svelte` files are in the changed file list, include the `web-reviewer` agent
- Multiple platform agents can run simultaneously if the changes span multiple platforms

If the user specified aspects, only run those agents. If `all` (default), run every agent whose applicability condition is met.

If no agents are applicable, inform the user and stop.

### Step 5 — Launch review agents

Launch all applicable agents using the Agent tool. **Launch them in parallel** — include all agent invocations in a single message.

For each agent, provide this context in the prompt:
- The base branch name and current branch name
- The full diff output from Step 3
- The list of changed files
- Whether uncommitted changes are included
- Instruct the agent to read the full content of any file it needs additional context on
- Instruct the agent to check for a CLAUDE.md file in the repository root and follow any project-specific guidelines found there

Use the agents defined in `agents/`:

**General agents:**
- `code-reviewer`
- `code-simplifier`
- `test-analyzer`
- `comment-analyzer`
- `silent-failure-hunter`
- `type-design-analyzer`
- `documentation-reviewer`

**Platform agents** (launched automatically when platform files are detected, or explicitly via aspect):
- `android-reviewer`
- `ios-reviewer`
- `react-native-reviewer`
- `flutter-reviewer`
- `web-reviewer`

### Step 6 — Aggregate results

Collect results from all agents. Categorize every finding into one of four buckets:

1. **Critical** — Must fix. Bugs, security issues, silent failures, CLAUDE.md violations with high confidence.
2. **Important** — Should fix. Code quality issues, meaningful test gaps, misleading comments, weak type invariants.
3. **Suggestions** — Consider fixing. Simplification opportunities, minor improvements, nice-to-have test cases.
4. **Strengths** — Positive observations. Well-written code, good patterns, strong test coverage.

### Step 7 — Present the report

Output a structured report in this format:

```
## Code Check Results

**Branch**: `{current-branch}` vs `{base-branch}`
**Files changed**: {count}
**Uncommitted changes included**: Yes / No
**Agents run**: {list of agents that ran}

---

### Critical ({count})
{Findings with file:line references and recommended fixes}

### Important ({count})
{Findings with file:line references and recommended fixes}

### Suggestions ({count})
{Findings with file:line references}

### Strengths ({count})
{Positive observations}

---

### Recommended Action Plan
{Prioritized list of actions, starting with critical items}
```

If there are no findings in a category, omit that section.
