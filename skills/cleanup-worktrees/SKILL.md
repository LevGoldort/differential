---
name: cleanup-worktrees
description: >
  Remove finished git worktrees under the projects folder (paths.projects in the agent-team config). Reads the Jira key from each
  worktree folder name (e.g. api-PROJ-104, web-proj-97), checks the ticket status,
  and deletes the worktrees whose ticket is Done or Won't Do. Trigger on "clean up worktrees",
  "remove old worktrees", "free disk from worktrees", "delete finished worktrees".
allowed-tools: Bash, mcp__claude_ai_Atlassian__searchJiraIssuesUsingJql
---

# Cleanup worktrees

Delete sibling worktree folders whose Jira ticket is finished. One approval for the whole list.

## 1. Collect candidates

Read the agent-team `config.json` (`jira.site`, `jira.cloud_id`, `paths.projects`). For each folder in `paths.projects` (depth 1):

- Keep only folders whose name contains a Jira key: `grep -ioE '[a-z][a-z0-9]+-[0-9]+'`. Uppercase the key.
- Keep only linked worktrees: `.git` is a **file** (`gitdir: …`). A `.git` directory means a main
  checkout or a separate clone: skip it and list it under "skipped" for the user.
- Record the main repo: `git -C <wt> rev-parse --path-format=absolute --git-common-dir`, minus `/.git`.

## 2. Ask Jira once

One JQL call with all keys: `key in (PROJ-1, PROJ-2, …)`, fields `status`, `summary`
(cloudId `<jira.cloud_id>`; chunk by 100 keys).

- **Delete**: status `Done` or `Won't Do`.
- **Keep**: everything else, including `Waiting to deploy`, `Testing`, `Code Review`, and keys
  Jira doesn't return (deleted, other project, typo).

No Jira tools → stop and say so; never guess statuses.

## 3. Safety checks on each "delete" worktree

Move it to **keep (needs you)** with the reason if any check fails:

1. Uncommitted or untracked changes: `git -C <wt> status --porcelain` is not empty (ignored files
   like `node_modules` don't count).
2. Unpushed work: the branch has commits not on any remote
   (`git -C <wt> log --oneline HEAD --not --remotes | head -1` is not empty).
3. In use: a process has its cwd inside it (`lsof -d cwd 2>/dev/null | grep <wt>`), or a
   Claude session's worktree points there.
4. A stash on its branch: `git -C <main> stash list | grep <branch>`.

## 4. Propose: one screen

```
## Worktree cleanup: N to delete, ~X GB

### 🗑️ Delete (ticket finished, clean, pushed)
- api-PROJ-480 · Done · 1.2 GB
- web-proj-517 · Won't Do · 0.7 GB

### ⚠️ Finished but kept (needs you)
- mobile-PROJ-599 · Done · 2 unpushed commits

### ⏳ Still active
PROJ-709 (Code Review), PROJ-516 (To Do), …

### ⏭️ Skipped (not a worktree)
some-experiment (separate clone)
```

Sizes come from `du -sh`. Nothing is deleted until the user approves; they may drop items
("all but 599").

## 5. Delete the approved ones

For each approved worktree:

1. `git -C <main> worktree remove --force <wt>`. `--force` is only for ignored and build files;
   the checks above already proved there is no real work in it.
2. If the folder still exists (e.g. leftover `node_modules`), `rm -rf <wt>` **only after**
   `mount | grep <wt>` returns nothing.
3. `git -C <main> worktree prune`.
4. Delete the local branch only if it's merged or fully on the remote: `git -C <main> branch -d <branch>`
   (never `-D`). Never delete remote branches.

Report: deleted count, GB freed (`df -h /System/Volumes/Data` before and after), and anything that failed.

## Rules

- Never touch a main checkout, a separate clone, or a folder without a Jira key.
- Never delete when Jira is unreachable or a status is unknown.
- `Waiting to deploy` is not finished: the branch may still need a hotfix.
