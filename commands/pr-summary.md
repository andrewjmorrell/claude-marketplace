# PR Summary

Generate a PR-ready summary of all work done on the current branch compared to the base branch.

## Arguments

None.

## Allowed Tools

Bash, Read, Glob, Grep

## Error Handling

**IMPORTANT**: If any step fails, **stop immediately** and report the error to the user.

## Workflow

### Step 1 — Determine branches

Run the following commands in parallel:

1. Get the current branch name:
   ```
   git rev-parse --abbrev-ref HEAD
   ```
2. Detect the base branch:
   ```
   git show-ref --verify --quiet refs/heads/main && echo "main" || (git show-ref --verify --quiet refs/heads/master && echo "master" || echo "UNKNOWN")
   ```

If the current branch IS the base branch, **stop** and tell the user: "You are on the base branch. Please checkout a feature branch to summarize."

If the base branch is `UNKNOWN`, **stop** and tell the user: "Could not detect a base branch (tried `main` and `master`)."

### Step 2 — Gather change data

Compute the merge base, then run the following commands in parallel:

```
git merge-base {base-branch} HEAD
```

1. Get the full diff:
   ```
   git diff {merge-base}...HEAD
   ```
2. Get the list of changed files with stats:
   ```
   git diff --stat {merge-base}...HEAD
   ```
3. Get the list of changed files (names only):
   ```
   git diff --name-only {merge-base}...HEAD
   ```
4. Get all commit messages on the branch:
   ```
   git log --format="%s%n%n%b" {merge-base}..HEAD
   ```

If the diff is empty, **stop** and tell the user: "No changes found between the current branch and `{base-branch}`."

### Step 3 — Read key changed files

From the changed file list, read the full content of files that are important for understanding the changes — prioritize:
- Source files with significant diffs (not just formatting changes)
- New files added by the branch
- Test files (to understand testing changes)

Skip reading files that are clearly non-essential (lock files, generated files, large assets).

### Step 4 — Identify testing changes

From the changed file list, separate out test files (files matching common test patterns: `*test*`, `*spec*`, `*Test*`, `*Spec*`, files in `__tests__/`, `test/`, `tests/` directories).

For each test file, determine:
- Whether it is a new test file or a modification to an existing one
- What functionality it tests (based on file name, test descriptions, and the code under test)
- What kinds of test cases are covered (happy path, error cases, edge cases)

### Step 5 — Generate the summary

Analyze the diff, commit messages, and file contents to produce the summary. The output MUST follow this exact structure:

```
## Summary

{2-3 sentences describing what this branch accomplishes at a high level. Focus on the purpose and impact of the changes — the "why" — not a list of files touched. Write as if explaining to a reviewer who has no context on the ticket.}

## Key Changes

{Bulleted list of the most important changes. Each bullet should describe a meaningful behavioral or architectural change, not just "modified file X". Group related changes into a single bullet. Order from most to least important. Aim for 3-8 bullets.}

- {Change description}
- {Change description}
- ...

## Testing

{Summary of testing changes. If no test files were changed, state that explicitly. Otherwise describe:}

- {What new tests were added and what they cover}
- {What existing tests were modified and why}
- {Notable coverage: key scenarios tested, edge cases covered}
- {Any gaps: areas that may benefit from additional testing}
```

### Guidelines for writing the summary

- **Be specific**: "Add retry logic with exponential backoff to the payment API client" not "Update API client"
- **Lead with intent**: Start bullets with what the change achieves, not what file was edited
- **Skip trivial changes**: Import reordering, formatting, and minor refactors do not need their own bullet
- **Group related changes**: If three files were changed to support one feature, that is one bullet — not three
- **Testing section must be honest**: If tests are missing or thin, say so — do not inflate coverage claims
- **Do not fabricate**: Only describe changes that actually exist in the diff. Do not invent changes or test coverage.

### Step 6 — Output

Print the generated summary directly. Do not wrap it in an additional code block — output it as formatted markdown so the user can copy it directly into a PR description.
