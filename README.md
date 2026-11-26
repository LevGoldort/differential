# agent-team

A small toolkit for running a named team of Claude Code sessions in Warp tabs: an orchestrator,
workers, an independent PR reviewer and a product-acceptance checker, each restartable from a
handoff file.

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
| `bin/warp_launch.py` | open one Warp tab running a command (fallback path) |
| `bin/agent_config.py` | loads `config.json` |
| `shell/autostart.zsh` | precmd hook that runs the session queued for a new tab |
| `claude/statusline.sh` | status line with context %; writes `~/.claude/ctx/<name>` for the orchestrator |
| `claude/hooks/warp-status.sh` | Warp tab badges when a session waits for input |
| `claude/settings.example.json` | the `statusLine` and `hooks` blocks to merge into `~/.claude/settings.json` |
| `claude/CLAUDE.team.md` | team rules for `~/.claude/CLAUDE.md` |
| `skills/` | `pr-review-agent`, `spec-gaps`, `cleanup-worktrees` |

## Setup

1. `cp config.example.json config.json` and fill it in (or point `$AGENT_TEAM_CONFIG` elsewhere).
2. Put `bin/` on your `PATH` (symlinks into `~/bin` work).
3. Add `source <repo>/shell/autostart.zsh` to `~/.zshrc`.
4. Copy `claude/statusline.sh` and `claude/hooks/` into `~/.claude/`, merge
   `claude/settings.example.json` into `~/.claude/settings.json`.
5. Link or copy `skills/*` into `~/.claude/skills/`.
6. Export `BITBUCKET_EMAIL` and `BITBUCKET_TOKEN` (keychain or a secrets manager; never commit
   them).

`cuddy` needs an acceptance skill named by `team.acceptance_skill`; none ships here yet.

## Never committed

`config.json`, `private/` (project-specific skills) and `work/` (handoffs, plans, briefs,
findings) are git-ignored.
