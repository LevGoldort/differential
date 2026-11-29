# How to run our apps for an acceptance check

Copy this file next to your notes (e.g. `<paths.work>/acceptance-setup.md`) and set
`acceptance.setup_file` in `config.json` to its path. The acceptance skill reads it; keep it
private: it may name hosts, ports and test accounts.

## Test user
- Email: `qa-user@example.com`. The human logs in once per origin; the agent never logs in.

## Backend (`api` repo)
- Copy `.env.dev` from the main clone into the worktree if it's missing.
- Start: `PORT=<free port from 5100> ./scripts/run-dev.sh` (in the background).
- Shared services that must already be up: dev DB tunnel on `localhost:15432`.
- Migrations: never run them; a pending one is a blocker.

## Web (`web` repo)
- Start: `API_URL=http://localhost:<backend port> npm run dev -- --port <port> --strictPort`.
- Default port `5173`. If the task has no backend change, point `API_URL` at the shared dev API.

## Mobile (`mobile` repo)
- Only for tasks that touch it. Ask the orchestrator before booting a simulator.
