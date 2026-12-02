# differential

A small toolkit for running a named team of Claude Code sessions in Warp tabs: an orchestrator,
workers, an independent PR reviewer, a product-acceptance checker, an explainer and a self-QA
agent, each restartable from a handoff file.

Agent names are an homage to House M.D.; no affiliation.

**Platform:** macOS, Warp, zsh, Bitbucket Cloud, Jira Cloud (through the claude.ai Atlassian
connector). The scripts read Claude Code's session registry (`~/.claude/sessions/*.json`) and
transcript titles, which are not a documented interface and may change between releases.

## Pieces

| Path | What it does |
|---|---|
| `bin/sprint-team` | save the team's session ids, reopen them all as one Warp tab group |
| `bin/respawn` | stop a worker and start a fresh one from its handoff file, in a new tab |
| `bin/close-session` | stop a session, close its tab, remove its review worktrees |
| `bin/review-pr` | open an independent reviewer for a PR in a detached worktree |
| `bin/cuddy` | open a product-acceptance session for a Jira task, with a generated brief |
| `bin/masters` | open a read-only Q&A session about a Jira task, its PR heads checked out |
| `bin/taub` | open a self-QA session for a Jira task: plan, staging run, production checklist |
| `bin/warp_launch.py` | open one Warp tab running a command (fallback path) |
| `bin/agent_config.py` | loads `config.json` |
| `shell/autostart.zsh` | precmd hook that runs the session queued for a new tab |
| `claude/statusline.sh` | status line with context %; writes `~/.claude/ctx/<name>` for the orchestrator |
| `claude/hooks/warp-status.sh` | Warp tab badges when a session waits for input |
| `claude/settings.example.json` | the `statusLine` and `hooks` blocks to merge into `~/.claude/settings.json` |
| `claude/CLAUDE.team.md` | team rules for `~/.claude/CLAUDE.md` |
| `skills/` | `pr-review-agent` (Wilson), `cuddy` (acceptance), `masters` (explainer page), `taub` (self-QA), `spec-gaps`, `cleanup-worktrees` |
| `acceptance-setup.example.md` | how Cuddy runs your apps; copy it and point `acceptance.setup_file` at the copy |
| `self-qa-setup.example.md` | staging URL and read-only production DB for Taub; copy it and point `self_qa.setup_file` at the copy |

## New machine in 2 commands

```bash
git clone https://github.com/LevGoldort/differential.git ~/Documents/differential
~/Documents/differential/install.sh
```

The installer asks before each Homebrew install (Command Line Tools, Homebrew, Warp, Claude Code,
jq) and asks the questions that fill `config.json`: projects folder, notes folder, Bitbucket
workspace, Jira site, team names. If `BITBUCKET_EMAIL` and `BITBUCKET_TOKEN` aren't in your
environment it asks for them and keeps them in `~/.config/agent-team/secrets.env` (mode 600,
outside the repo). Then open a new Warp tab.

- `--dry-run` prints every step and changes nothing.
- Re-running is safe: links are refreshed, `~/.zshrc` and `~/.claude/CLAUDE.md` get one marked
  `agent-team` block that is replaced rather than appended again, and `~/.claude/settings.json`
  only gains the missing `statusLine` and hooks (backed up first; existing keys are kept).
- `--reconfigure` asks the config questions again; `--yes` takes defaults without asking.

## After the installer

1. Run `claude` once and log in.
2. At claude.ai > Settings > Connectors, connect **Atlassian** (Jira, used by `cuddy`,
   `spec-gaps` and `cleanup-worktrees`) and, for design checks, **Figma**.
3. For `cuddy`, copy `acceptance-setup.example.md`, describe how to run your apps, and set
   `acceptance.setup_file` in `config.json` to the copy.

## Manual setup

1. `cp config.example.json config.json` and fill it in (or point `$AGENT_TEAM_CONFIG` elsewhere).
2. Put `bin/` on your `PATH` (symlinks into `~/bin` work).
3. Add `source <repo>/shell/autostart.zsh` to `~/.zshrc`.
4. Copy `claude/statusline.sh` and `claude/hooks/` into `~/.claude/`, merge
   `claude/settings.example.json` into `~/.claude/settings.json`.
5. Link or copy `skills/*` into `~/.claude/skills/`.
6. Export `BITBUCKET_EMAIL` and `BITBUCKET_TOKEN` (keychain or a secrets manager; never commit
   them).

If Jira stores design links in a custom field, set `jira.design_field` in your local
`config.json` for `cuddy` and `spec-gaps`.

`cuddy` uses the skill named by `team.acceptance_skill` (`cuddy` ships here) and the
setup file named by `acceptance.setup_file`.

## The team

| Name | Role | Started by |
|---|---|---|
| Dr House | orchestrator: relays between the human and the team | you |
| Chase, Cameron, Foreman | workers: build tasks, each in its own worktree | you, `respawn` |
| Wilson | independent PR review | `review-pr <PR>` |
| Cuddy | product acceptance in the running app | `cuddy <KEY>` |
| Masters | explains a shipped task: Q&A session, or a one-page explainer via the `masters` skill | `masters <KEY>` |
| Taub | self-QA when no QA engineer owns the task; never writes, the human does | `taub <KEY>` |

Every per-key launcher takes `--dry-run` (print the brief, open nothing), `--new-window` and
`--done <KEY>` (close every round's session, tab and worktrees). Names come from `team.*` in
`config.json`.

- `masters <KEY> [--page <url>]` checks out each PR head as a detached worktree in
  `<paths.work>/masters-<KEY>/` and opens a read-only session for your questions.
- `taub <KEY>` writes a brief and opens a session that publishes a scenario plan for your
  approval; set `self_qa.setup_file` first.

## Never committed

`config.json`, `private/` (project-specific skills) and `work/` (handoffs, plans, briefs,
findings) are git-ignored.
