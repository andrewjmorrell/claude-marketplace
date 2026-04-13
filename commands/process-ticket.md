# Process Ticket Workflow

Search Jira for tickets labeled `ai_ready` that are assigned to the current user, let the user pick one if multiple exist, then create a corresponding GitHub branch and worktree, solve the issue, commit, and open a PR.

## Required Environment Variables

Before running, ensure the following environment variables are set:
- `JIRA_CLOUD_ID` — Your Atlassian Cloud ID (UUID or site URL)
- `GITHUB_REPO_OWNER` — The GitHub repository owner (username or organization)
- `GITHUB_REPO_NAME` — The GitHub repository name

## Error Handling

**IMPORTANT**: If any step fails (API error, command failure, unexpected result), **stop the entire process immediately**. Report what failed, which step it occurred on, and any error details to the user. Do NOT attempt to continue with subsequent steps.

## Steps

1. **Load environment variables** using the Bash tool:
   - Run: `echo "$JIRA_CLOUD_ID|$GITHUB_REPO_OWNER|$GITHUB_REPO_NAME"`
   - If any of the three values is empty, **stop immediately** and tell the user which environment variable(s) are missing and that they need to be set in their shell profile (e.g. `~/.zshrc`).
   - Store the values for use in all subsequent steps.

2. **Verify all permissions before starting** — run these checks in parallel and report all failures at once. If ANY check fails, **stop immediately**, report every failure with its fix, and do NOT proceed.
   - **Jira access**: Call `mcp__plugin_atlassian_atlassian__atlassianUserInfo` to confirm the user is authenticated with Jira. Store the user's `account_id` for later use.
     - On failure tell the user: "Jira authentication failed. Re-connect the Atlassian MCP plugin or check your Atlassian credentials."
   - **GitHub CLI access**: Run `gh auth status` via Bash to confirm `gh` is authenticated.
     - On failure tell the user: "GitHub CLI is not authenticated. Run `gh auth login` in your terminal and follow the prompts to sign in."
   - **GitHub repo access**: Run `gh api repos/$GITHUB_REPO_OWNER/$GITHUB_REPO_NAME --jq '.permissions'` via Bash to confirm the user has push access to the repo.
     - On failure tell the user: "You do not have push access to $GITHUB_REPO_OWNER/$GITHUB_REPO_NAME. Ask the repo owner to grant you write permissions."
   - **Git repo access**: Run `git remote get-url origin` via Bash to confirm the current directory is a git repo with the correct remote.
     - On failure tell the user: "This directory is not a git repo or the `origin` remote does not point to $GITHUB_REPO_OWNER/$GITHUB_REPO_NAME. Run `git remote -v` to check, and `cd` into the correct repo directory."
   - If all checks pass, report: "All permissions verified ✓" and continue.

3. **Search for `ai_ready` tickets assigned to the current user** using `mcp__plugin_atlassian_atlassian__searchJiraIssuesUsingJql`:
   - cloudId: `$JIRA_CLOUD_ID`
   - jql: `labels = "ai_ready" AND assignee = "{account_id}" ORDER BY priority DESC, created ASC`
   - fields: `["summary", "description", "status", "issuetype", "priority", "labels", "assignee", "created"]`
   - responseContentFormat: `markdown`

4. **Select the ticket to process**:
   - If **no tickets** are returned: inform the user that there are no tickets with the `ai_ready` label assigned to them and stop.
   - If **exactly one ticket** is returned: automatically select it and proceed.
   - If **more than one ticket** is returned: present a numbered list of all tickets (showing key, summary, status, priority, and issue type) and ask the user which one to process. Wait for the user's response before continuing. Use the selected ticket for all subsequent steps.
   - Store the selected ticket's key as `{ticket-key}`.

5. **Update the Jira ticket label to `ai_development`** using `mcp__plugin_atlassian_atlassian__editJiraIssue`:
   - cloudId: `$JIRA_CLOUD_ID`
   - issueIdOrKey: `{ticket-key}`
   - fields: `{ "labels": ["ai_development"] }`
   - This replaces the `ai_ready` label with `ai_development` to signal work has started.

6. **Transition the Jira ticket to "Development"**:
   - First, get the available transitions using `mcp__plugin_atlassian_atlassian__getTransitionsForJiraIssue`:
     - cloudId: `$JIRA_CLOUD_ID`
     - issueIdOrKey: `{ticket-key}`
   - Find the transition whose name matches "Development" (or the closest equivalent like "Development", "Start Development", etc.)
   - Execute the transition using `mcp__plugin_atlassian_atlassian__transitionJiraIssue`:
     - cloudId: `$JIRA_CLOUD_ID`
     - issueIdOrKey: `{ticket-key}`
     - transition: `{ "id": "{transition-id}" }`

7. **Fetch full Jira ticket details** using `mcp__plugin_atlassian_atlassian__getJiraIssue`:
   - cloudId: `$JIRA_CLOUD_ID`
   - issueIdOrKey: `{ticket-key}`
   - responseContentFormat: `markdown`

8. **Get the logged-in GitHub user** using the Bash tool:
   - Run: `gh api user --jq '.login'`
   - Store the returned username — this will be used to assign the PR

9. **Generate branch name** from the ticket:
   - Format: `{ticket-key}-{slugified-summary}`
   - Slugify the summary: lowercase, replace spaces and special characters with `-`, max 50 chars
   - Example: `N8MATE-16-dummy-ticket`

10. **Create the branch on GitHub** using `mcp__github__create_branch`:
    - owner: `$GITHUB_REPO_OWNER`
    - repo: `$GITHUB_REPO_NAME`
    - branch: the generated branch name from step 9
    - from_branch: `main`

11. **Create a git worktree** using the Bash tool:
    - First fetch the newly created remote branch: `git fetch origin {branch-name}`
    - If the worktree directory `../$GITHUB_REPO_NAME-{ticket-key}` already exists, remove the old worktree first:
      ```
      git worktree remove ../$GITHUB_REPO_NAME-{ticket-key} --force
      ```
    - Then create the worktree with a local tracking branch:
      ```
      git worktree add -b {branch-name} ../$GITHUB_REPO_NAME-{ticket-key} origin/{branch-name}
      ```
    - This creates a new worktree directory at `../$GITHUB_REPO_NAME-{ticket-key}` (sibling of the main repo) checked out to a local branch tracking the remote
    - Example:
      ```
      git fetch origin N8MATE-16-dummy-ticket
      git worktree add -b N8MATE-16-dummy-ticket ../$GITHUB_REPO_NAME-N8MATE-16 origin/N8MATE-16-dummy-ticket
      ```

12. **Analyze and solve the issue** in the worktree directory:
    - Read the Jira ticket description and acceptance criteria carefully
    - Use the worktree path (`../$GITHUB_REPO_NAME-{ticket-key}`) as the working directory for all file reads and edits
    - Explore the codebase to understand the relevant code
    - Implement the necessary code changes to solve the issue
    - Write or update unit tests as needed

13. **Write a HANDOFF.md** in the worktree root (`../$GITHUB_REPO_NAME-{ticket-key}/HANDOFF.md`):
    - **What was done**: A concise summary of the changes made and how they address the Jira ticket
    - **Decisions made**: Key technical or design decisions and the rationale behind each one
    - **Known issues / uncertainty**: Anything that is broken, incomplete, untested, or uncertain about the implementation
    - **What to verify or fix next**: Specific things the next person should check, test, or follow up on before merging or deploying

14. **Commit the changes** using the Bash tool (run from the worktree directory):
    - Stage relevant files: `git -C ../$GITHUB_REPO_NAME-{ticket-key} add <files>`
    - Commit with a detailed message referencing the ticket:
      ```
      git -C ../$GITHUB_REPO_NAME-{ticket-key} commit -m "{ticket-key}: {summary}

      {description of what was changed and why}"
      ```

15. **Push the branch** using the Bash tool:
    - Run: `git -C ../$GITHUB_REPO_NAME-{ticket-key} push -u origin {branch-name}`

16. **Create a Pull Request** using `mcp__github__create_pull_request`:
    - owner: `$GITHUB_REPO_OWNER`
    - repo: `$GITHUB_REPO_NAME`
    - title: `{ticket-key}: {ticket summary}`
    - body: A PR description including:
      - **Summary**: What was changed and why, derived from the Jira ticket and the actual code changes made
      - **Changes**: Bullet list of specific files/components modified
      - **Testing**: How the changes were tested
      - Link to the Jira ticket
    - head: the generated branch name
    - base: `main`
    - After the PR is created, **assign it** to the GitHub user from step 8 using the Bash tool:
      ```
      gh pr edit {pr-number} --repo $GITHUB_REPO_OWNER/$GITHUB_REPO_NAME --add-assignee {github-login}
      ```

17. **Update the Jira ticket** using `mcp__plugin_atlassian_atlassian__addCommentToJiraIssue`:
    - cloudId: `$JIRA_CLOUD_ID`
    - issueIdOrKey: `{ticket-key}`
    - Add a comment with the branch name, a link to the GitHub branch, and a link to the PR

18. **MANDATORY — Transition the Jira ticket to "Done"**:
    - This step MUST be executed. Do NOT skip it.
    - First, get the available transitions using `mcp__plugin_atlassian_atlassian__getTransitionsForJiraIssue`:
      - cloudId: `$JIRA_CLOUD_ID`
      - issueIdOrKey: `{ticket-key}`
    - List all returned transitions and find the one whose name matches "Done" (or the closest equivalent like "Complete", "Resolved", etc.)
    - Execute the transition using `mcp__plugin_atlassian_atlassian__transitionJiraIssue`:
      - cloudId: `$JIRA_CLOUD_ID`
      - issueIdOrKey: `{ticket-key}`
      - transition: `{ "id": "{transition-id}" }`
    - After executing, confirm the transition succeeded. If it fails, report the error but still continue to step 19.

19. **Report results** to the user:
    - Jira ticket key and summary
    - Branch name created
    - Worktree location: `../$GITHUB_REPO_NAME-{ticket-key}`
    - Link to the branch on GitHub: `https://github.com/$GITHUB_REPO_OWNER/$GITHUB_REPO_NAME/tree/{branch-name}`
    - Link to the Pull Request
