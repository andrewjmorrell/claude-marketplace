# PWD Branch

Print the current working directory and the current git branch.

## Arguments

None.

## Allowed Tools

Bash

## Workflow

### Step 1 — Get directory and branch

Run the following commands in parallel:

1. Get the current working directory:
   ```
   pwd
   ```
2. Get the current branch via gh:
   ```
   gh repo view --json nameWithOwner --jq '.nameWithOwner' 2>/dev/null; git rev-parse --abbrev-ref HEAD
   ```

### Step 2 — Report

Display the results to the user in this format:

```
Directory: {working directory}
Branch:    {branch name}
```
