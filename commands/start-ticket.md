# Start Ticket

Fetch a Jira ticket's details, create a git branch named after the ticket, and set up a worktree for development.

## Arguments

1. `[ticket-key]` — Optional. The Jira ticket key (e.g., `PROJ-123`). If omitted, lists the user's To Do tickets for selection.
2. `[base-branch]` — Optional. The branch to base the new branch on. Defaults to `develop` if it exists, otherwise `main`.

## Required Environment Variables

- `JIRA_CLOUD_ID` — Your Atlassian Cloud ID (UUID or site URL)

## Allowed Tools

Bash, Read

## Error Handling

**IMPORTANT**: If any step fails (API error, command failure, unexpected result), **stop the entire process immediately**. Report what failed, which step it occurred on, and any error details to the user. Do NOT attempt to continue with subsequent steps.

## Workflow

### Step 1 — Load environment variables

Run:
```
echo "$JIRA_CLOUD_ID"
```

If the value is empty, **stop immediately** and tell the user: "`JIRA_CLOUD_ID` is not set. Add it to your shell profile (e.g., `~/.zshrc`)."

### Step 2 — Verify Jira connection

Call `mcp__plugin_atlassian_atlassian__atlassianUserInfo` to confirm the user is authenticated with Jira. Store the user's `account_id` for later use.

If this fails, **stop immediately** and tell the user: "Jira authentication failed. Re-connect the Atlassian MCP plugin or check your Atlassian credentials."

### Step 3 — Verify git access

Run:
```
git remote get-url origin
```

If this fails, **stop immediately** and tell the user: "This directory is not a git repo or has no `origin` remote."

### Step 4 — Select the ticket

**If a ticket key was provided**, proceed to Step 5 with that ticket key.

**If no ticket key was provided**:

1. Search for tickets assigned to the user in To Do status using `mcp__plugin_atlassian_atlassian__searchJiraIssuesUsingJql`:
   - cloudId: `$JIRA_CLOUD_ID`
   - jql: `assignee = "{account_id}" AND status = "To Do" ORDER BY priority DESC, created ASC`
   - fields: `["summary", "status", "issuetype", "priority"]`
   - responseContentFormat: `markdown`

2. If **no tickets** are returned: **stop** and tell the user "No tickets in To Do status are assigned to you."

3. If **exactly one ticket** is returned: automatically select it and proceed.

4. If **more than one ticket** is returned: present a numbered list showing each ticket's key, summary, priority, and issue type. Ask the user to select one. Wait for their response before continuing.

Store the selected ticket key as `{ticket-key}`.

### Step 5 — Fetch ticket details

Fetch the full ticket using `mcp__plugin_atlassian_atlassian__getJiraIssue`:
- cloudId: `$JIRA_CLOUD_ID`
- issueIdOrKey: `{ticket-key}`
- responseContentFormat: `markdown`

Store the ticket summary for branch naming.

### Step 6 — Generate branch name

Create the branch name from the ticket:

1. Start with the ticket key: `{ticket-key}`
2. Append a slugified version of the summary: lowercase, replace spaces and special characters with `-`, remove consecutive hyphens
3. **Truncate the total branch name to a maximum of 50 characters**. Trim at the last complete word boundary (hyphen) before the 50-character limit — do not cut in the middle of a word.

Format: `{ticket-key}-{slugified-summary}`

Examples:
- Ticket `PROJ-123` with summary "Add user authentication" → `PROJ-123-add-user-authentication`
- Ticket `PROJ-456` with summary "Fix the payment processing error in checkout flow" → `PROJ-456-fix-the-payment-processing-error-in` (truncated at word boundary)

Do NOT prefix with `feature/`, `story/`, `bug/`, or any other type prefix.

### Step 7 — Determine the base branch

If the user provided a base branch, use it. Otherwise, detect the default:

```
git show-ref --verify --quiet refs/remotes/origin/develop && echo "develop" || (git show-ref --verify --quiet refs/remotes/origin/main && echo "main" || (git show-ref --verify --quiet refs/remotes/origin/master && echo "master" || echo "UNKNOWN"))
```

If the result is `UNKNOWN`, **stop** and tell the user: "Could not detect a base branch (tried `develop`, `main`, `master`). Please specify one explicitly."

### Step 8 — Verify branch doesn't already exist

Run the following checks in parallel:

1. Check local:
   ```
   git show-ref --verify --quiet refs/heads/{branch-name} && echo "EXISTS" || echo "OK"
   ```
2. Check remote:
   ```
   git show-ref --verify --quiet refs/remotes/origin/{branch-name} && echo "EXISTS" || echo "OK"
   ```

If either exists, **stop** and tell the user: "A branch named `{branch-name}` already exists locally or on the remote."

### Step 9 — Update the base branch

Fetch the latest from the remote:

```
git fetch origin {base-branch}
```

### Step 10 — Create the branch and worktree

Get the repository name:
```
basename "$(git rev-parse --show-toplevel)"
```

Create the worktree:
```
git worktree add -b {branch-name} ../{repo-name}-{ticket-key} origin/{base-branch}
```

If the worktree directory already exists, **stop** and tell the user: "The directory `../{repo-name}-{ticket-key}` already exists. Remove it or choose a different approach."

### Step 11 — Confirm success

Report to the user:

- **Ticket**: `{ticket-key}` — {ticket summary}
- **Branch**: `{branch-name}`
- **Based on**: `{base-branch}` (fetched latest from remote)
- **Worktree**: `../{repo-name}-{ticket-key}`
- Remind the user to `cd ../{repo-name}-{ticket-key}` to start working
