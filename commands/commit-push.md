# Commit and Push

Commit all uncommitted changes to the current branch using the `commit_work` skill, then push to the remote.

## Arguments

None.

## Allowed Tools

Bash, Read, Glob, Grep

## Error Handling

**IMPORTANT**: If any step fails (command failure, unexpected result), **stop immediately**. Report what failed, which step it occurred on, and any error details to the user. Do NOT attempt to continue with subsequent steps.

## Workflow

### Step 1 — Commit changes using commit_work

Execute the full `commit_work` command workflow (Steps 1–7 from `commands/commit-work.md`):

1. Check current state (branch, staged, unstaged, untracked files)
2. If untracked files exist, ask the user whether to include them
3. Stage the appropriate files
4. Analyze the staged diff and recent commit log
5. Generate a commit message
6. Commit
7. Verify the commit succeeded

If `commit_work` stops early (no changes, detached HEAD, user declines and nothing else to stage), **stop here** — there is nothing to push.

### Step 2 — Check remote state

Run the following commands in parallel:

1. Check if the branch has an upstream tracking branch:
   ```
   git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>&1
   ```
2. Get the remote URL to determine the GitHub owner/repo:
   ```
   git remote get-url origin
   ```
3. Get the current branch name:
   ```
   git rev-parse --abbrev-ref HEAD
   ```

Parse the GitHub owner and repo from the origin URL (handles both `https://github.com/owner/repo.git` and `git@github.com:owner/repo.git` formats).

### Step 3 — Push

**If the branch already has an upstream**:
```
git push
```

**If the branch does not have an upstream** (new branch, never pushed):
```
git push -u origin {branch-name}
```

### Step 4 — Confirm success

Run `gh browse -n --branch {branch-name}` to get the branch URL on GitHub, then report to the user:

- The commit hash and message (from the commit_work step)
- The branch it was pushed to
- The branch URL on GitHub
- A summary of what was included (files changed, insertions, deletions)
