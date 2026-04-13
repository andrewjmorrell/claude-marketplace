# Start Branch

Create a new git branch and worktree from an up-to-date base branch.

## Arguments

1. `<branch-name>` — **Required**. The name for the new branch.
2. `[base-branch]` — Optional. The branch to base the new branch on. Defaults to `develop` if it exists, otherwise `main`.

## Allowed Tools

Bash

## Error Handling

**IMPORTANT**: If any step fails (command failure, unexpected result), **stop immediately**. Report what failed, which step it occurred on, and any error details to the user. Do NOT attempt to continue with subsequent steps.

## Workflow

### Step 1 — Validate arguments

If no branch name was provided, **stop** and tell the user: "A branch name is required. Usage: `/start_branch <branch-name> [base-branch]`"

### Step 2 — Determine the base branch

If the user provided a base branch, use it. Otherwise, detect the default:

```
git show-ref --verify --quiet refs/remotes/origin/develop && echo "develop" || (git show-ref --verify --quiet refs/remotes/origin/main && echo "main" || (git show-ref --verify --quiet refs/remotes/origin/master && echo "master" || echo "UNKNOWN"))
```

If the result is `UNKNOWN`, **stop** and tell the user: "Could not detect a base branch (tried `develop`, `main`, `master`). Please specify one explicitly."

### Step 3 — Verify the branch doesn't already exist

Run the following checks in parallel:

1. Check if a local branch with this name already exists:
   ```
   git show-ref --verify --quiet refs/heads/{branch-name} && echo "EXISTS" || echo "OK"
   ```
2. Check if a remote branch with this name already exists:
   ```
   git show-ref --verify --quiet refs/remotes/origin/{branch-name} && echo "EXISTS" || echo "OK"
   ```

If either exists, **stop** and tell the user: "A branch named `{branch-name}` already exists locally or on the remote."

### Step 4 — Update the base branch

Fetch the latest from the remote and update the local base branch:

```
git fetch origin {base-branch}
```

### Step 5 — Get the repo name

Get the repository name for the worktree directory:

```
basename "$(git rev-parse --show-toplevel)"
```

### Step 6 — Create the branch and worktree

Create a worktree at a sibling directory of the current repo, checked out to a new branch based on the fetched base:

```
git worktree add -b {branch-name} ../{repo-name}-{branch-name} origin/{base-branch}
```

If the worktree directory already exists, **stop** and tell the user: "The directory `../{repo-name}-{branch-name}` already exists. Remove it or choose a different branch name."

### Step 7 — Confirm success

Report to the user:

- Branch name created: `{branch-name}`
- Based on: `{base-branch}` (at the fetched remote HEAD)
- Worktree location: `../{repo-name}-{branch-name}`
- Remind the user to `cd ../{repo-name}-{branch-name}` to start working in the new worktree
