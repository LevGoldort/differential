---
name: masters
description: Explain in plain English WHAT a shipped change does - produces one short, skimmable Artifact page for a reader who no longer reads code line by line. Use when asked to explain, summarize, or "walk me through" what a ticket/PR(s) actually do (e.g. "explain PROJ-123", "what does this PR do", "masters <ticket>"). Covers one Jira task across one or more repos. NOT a code review - it describes behavior and intent, it does not judge quality or hunt for bugs.
---

# masters

Turn a finished ticket (one Jira task, its PRs across any repos) into a single Artifact page that
lets the reader understand **what the code does**, in plain, simple English, without reading the
diff. The reader (`team.human` in the agent-team `config.json`) skims; keep it short.

## Hard rules

- **Read the real diffs**, from git, never from memory or from the PR description alone. The
  branch is usually on disk as a worktree (`<paths.projects>/<repo>-<KEY>`); otherwise fetch it.
  Diff against the PR's base branch.
- **Never invent.** If you can't confirm something from the diff, Jira, or a decisions/spec page,
  say "not found", don't guess. No fabricated line numbers, method names, flags, or EXPLAIN numbers.
- **Not a review.** No quality verdicts, no bug-hunting, no style notes. Describe behavior and
  intent. The one exception: section 5 flags code that implements something nobody decided, and
  section 6 lists consciously skipped items.
- **Plain English.** Write for someone who knows the product, not the codebase. Expand a method
  into "what it now does and why", not its signature. Collapse plain CRUD to one line.
- **Short and skimmable.** Short paragraphs, tables, bullets. Link big pieces to the code host
  instead of pasting them. Only paste snippets that carry the idea (a few lines).
- Load the **artifact-design** skill before writing the page. Publish the Artifact **privately**.
  Never put secrets, tokens, or anyone's personal details in the page or in external requests.

## Inputs to gather first

1. **Jira** (Atlassian connector, `jira.cloud_id`): the ticket's summary, description, acceptance
   criteria, and the decisions in comments. Note sub-tasks.
2. **PRs**: every repo's PR: url, target branch, head commit, reviewers, approval state. Use the
   Bitbucket API with `$BITBUCKET_EMAIL`/`$BITBUCKET_TOKEN`, not the browser.
3. **Diffs**: `git -C <worktree> diff <base>...<head>` (or `git log -p`). Get the full changed-file
   list per repo; read each non-test file that carries logic.
4. **Verdicts**: acceptance (Cuddy) and PR review (Wilson) outcomes, from the handoff, the review
   notes, or the PR comments.
5. **Decisions & plan**: the ticket's spec-gaps page, decisions Artifact, and the local
   `<paths.work>/<KEY>-plan.md`, to fill sections 5-6.

For any new or changed query section 8 needs, run `EXPLAIN` on production through your read-only
database tool. Read-only; never run `EXPLAIN ANALYZE` on a statement that writes.

## Page structure (in this order)

The page is the deliverable. Keep every section tight; drop a section with an explicit "None"
rather than padding it.

0. **Header**: ticket id + title; every PR link with head commit; acceptance and review verdicts
   (one word each + date).
1. **The gist**: 2-4 sentences: what this ticket changes and why, for a product person.
2. **Flow diagram, before → after**: the main scenario as a path UI → API → service → data
   layer → DB (inline SVG or mermaid). Show before and after; highlight the nodes that changed.
   One diagram, the primary happy path.
3. **Changes by layer**: per repo, grouped migrations → models (brief) → API → service → data
   layer. Tests excluded. Per method: "added param X to M; logic now does Y; because Z". Plain
   CRUD → one line ("CRUD for X"). Short snippets inline; link bigger pieces at the commit:
   `https://bitbucket.org/<workspace>/<repo>/src/<hash>/<path>#lines-<a>:<b>`.
4. **What users notice**: per user role: before → after, including side effects. A table is good
   here.
5. **Decision → code**: each decision the human made (Jira, spec-gaps, decisions page) mapped to
   where it's implemented. **Flag** anything implemented that nobody decided.
6. **Deviations & skips**: where the build departed from the plan, and items consciously left out
   (e.g. skipped review findings), each with the reason.
7. **Flags & rollout**: new flags/config keys with defaults; the order to roll out (repos,
   migrations, backfills, what to switch on after release).
8. **Risks**: behavior changes outside the feature's scope; new auth checks; new/changed queries
   with the production EXPLAIN result.
9. **Data**: new tables/columns, each with one example row; when and who writes them.
10. **Check it yourself**: 3-5 UI steps to see the change live.

## Finish

- Keep the final chat reply to one line: the Artifact link. Findings live on the page, not in chat.
- This skill is run by the agent that owned the task, **after the PR review approves**.
