# Commit Work

Commit all uncommitted changes to the current branch with an auto-generated commit message based on the actual changes.

## Arguments

None.

## Allowed Tools

Bash, Read, Glob, Grep

## Error Handling

**IMPORTANT**: If any step fails (command failure, unexpected result), **stop immediately**. Report what failed, which step it occurred on, and any error details to the user. Do NOT attempt to continue with subsequent steps.

## Workflow

### Step 1 — Check current state

Run the following commands in parallel using Bash:

1. Get the current branch name:
   ```
   git rev-parse --abbrev-ref HEAD
   ```
2. Check for staged changes:
   ```
   git diff --cached --stat
   ```
3. Check for unstaged changes to tracked files:
   ```
   git diff --stat
   ```
4. Check for untracked files:
   ```
   git ls-files --others --exclude-standard
   ```

If the branch is `HEAD` (detached HEAD state), **stop immediately** and tell the user: "You are in a detached HEAD state. Please checkout a branch before committing."

If there are no staged changes, no unstaged changes, and no untracked files, **stop immediately** and tell the user: "No changes to commit."

### Step 2 — Handle untracked files

If there are untracked files:

1. Present the list of untracked files to the user.
2. Ask: "There are untracked files that are not yet tracked by git. Should these be included in the commit?"
3. Wait for the user's response before continuing.
4. Store their answer for use in Step 3.

If there are no untracked files, proceed directly to Step 3.

### Step 3 — Stage files

**If the user confirmed untracked files should be included**:
- Stage all changes including untracked files:
  ```
  git add -A
  ```

**If the user said no to untracked files, or there were no untracked files**:
- Stage only tracked files with changes:
  ```
  git add -u
  ```

If after staging there is nothing in the index (e.g., the user declined untracked files and there were no tracked changes), **stop** and tell the user: "No changes staged for commit."

### Step 4 — Analyze changes for commit message

Run the following commands in parallel:

1. Get the staged diff for analysis:
   ```
   git diff --cached
   ```
2. Get a summary of staged files:
   ```
   git diff --cached --stat
   ```
3. Get recent commit messages for style reference:
   ```
   git log --oneline -10
   ```

### Step 5 — Generate the commit message

Analyze the staged diff and compose a commit message following these rules:

**Subject line** (first line):
- Start with a verb in imperative mood (Add, Fix, Update, Remove, Refactor, Implement, etc.)
- Summarize the overall intent of the changes — the "why", not just the "what"
- Keep under 72 characters
- Do not end with a period
- Match the style of recent commits from the log (if a pattern exists)

**Body** (after a blank line):
- Include only if the changes are non-trivial (more than a simple one-file edit)
- Summarize what was changed and why in 2-5 bullet points
- Each bullet should describe a meaningful change, not list every file
- Reference specific components, functions, or behaviors that changed
- Keep each line under 72 characters

**Examples of good commit messages**:
```
Add user authentication to API endpoints

- Implement JWT-based auth middleware for protected routes
- Add login and refresh token endpoints
- Include rate limiting on auth endpoints
```

```
Fix race condition in order processing queue
```

```
Refactor database connection pooling for better resource management

- Replace manual connection tracking with pgBouncer integration
- Add connection health checks on checkout
- Reduce default pool size from 20 to 10 based on load testing
```

### Step 6 — Commit

Create the commit using the generated message. Pass the message via a HEREDOC to preserve formatting:

```
git commit -m "$(cat <<'EOF'
{subject line}

{body if applicable}
EOF
)"
```

### Step 7 — Confirm success

Run `git log --oneline -1` to verify the commit was created, then report to the user:

- The commit hash and message
- The branch it was committed to
- A summary of what was included (number of files changed, insertions, deletions)
- Whether untracked files were included

Do NOT push to the remote. If the user wants to push, they can do so separately.
