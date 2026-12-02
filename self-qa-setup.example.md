# How self-QA reaches staging and production

Copy this file next to your notes (e.g. `<paths.work>/self-qa-setup.md`) and set
`self_qa.setup_file` in `config.json` to its path. The self-QA skill reads it; keep it private:
it may name hosts, connections and test accounts.

## Staging
- Web: `https://staging.example.com`. The human logs in; the agent never does.
- The human deploys the task branches to staging; the agent only names them.

## Production database (read-only)
- Tool: the MCP database tool, connection `prod-readonly`, schema `app`.
- SELECT and EXPLAIN only.

## Migrations
- Folder in the backend repo: `db/migrations/`.
- Applied versions: `SELECT version, success FROM app.schema_migrations WHERE version = '<v>'`.

## Safe test objects
- Test account id `1001` (internal; writes there are safe once the human confirms).
