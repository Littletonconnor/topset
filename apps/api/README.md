# Topset API

The server behind Topset: a REST API the iPhone app syncs with, and an MCP server the lifter's own AI connects to.

Both are thin layers over the same services, so the app and an AI always see the same data and follow the same rules. The server is stateless and runs as one Node process in front of Postgres. In production it is hosted on Railway, with Supabase providing the database and sign-in.

## Quick start

From the repository root, with Docker running:

```sh
pnpm install
pnpm db:reset --seed week3   # start Postgres, migrate, seed, print a token
pnpm dev                     # serve on http://localhost:8787
```

Read the seeded lifter's profile with the token `db:reset` printed:

```sh
curl http://localhost:8787/v1/me -H "Authorization: Bearer <token>"
```

List the MCP tools:

```sh
curl http://localhost:8787/v1 \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
```

Three seeds are available: `empty` (a new sign-up), `week3` (three weeks into a program) and `stalled` (week 7 of a block in kilograms, with a bench press that has stopped moving). Each run of `db:reset` drops and recreates the development database.

## How it is organized

Imports point one way, and lint enforces it:

```
src/http/  ─┐
            ├─→  src/services/  ─→  src/db/
src/mcp/   ─┘
```

| Folder           | What it holds                                                                     |
| ---------------- | --------------------------------------------------------------------------------- |
| `src/http/`      | REST routes, sign-in, rate limits, the consent page and the public web pages      |
| `src/mcp/`       | The MCP endpoint: tools, prompts, resources and the instructions sent on connect  |
| `src/services/`  | All behavior. Every function takes the caller and touches only that lifter's rows |
| `src/db/`        | Drizzle table definitions, one file per group of tables                           |
| `src/config/`    | Reads and validates the environment                                               |
| `db/migrations/` | SQL migrations, generated from the tables                                         |
| `scripts/`       | Migrating, seeding and the production probe                                       |
| `test/`          | Tests of the whole API. Unit tests sit beside the file they test in `src/`        |

`src/main.ts` starts the process and `src/server.ts` wires the layers together. Request and response shapes come from [`@topset/schema`](../../packages/schema), and the numbers come from [`@topset/training`](../../packages/training).

## REST API

Every route is under `/v1` and needs a bearer token. The full reference is [`openapi.json`](../../packages/schema/openapi.json), generated from the schema. `GET /healthz` answers 200 when the server and its database are up.

The phone creates every id and sends its own copy of each record, so repeating a request after a lost connection is safe.

## MCP server

The endpoint is `/v1`, over Streamable HTTP. In production that is `https://mcp.gettopset.app/v1`.

| Purpose          | Tools                                                                                                                                       |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| Read training    | `get_athlete`, `get_training_summary`, `get_sessions`, `get_exercise_progress`, `get_readiness`, `get_body`, `list_reports`, `list_changes` |
| Read programs    | `get_program`, `search_exercises`, `validate_program`                                                                                       |
| Propose changes  | `propose_program`, `propose_program_change`, `propose_session_adjustment`, `withdraw_proposal`                                              |
| Write to the log | `log_session`, `add_note`, `add_exercise`, `save_report`, `revert_change`                                                                   |

Eight more tools exist only for connections of the developers named in `DEVELOPER_ATHLETE_IDS`: `list_feedback` reads what lifters sent, `list_early_access` reads the emails left on gettopset.app, `list_people` and `save_people` name people and put them in groups, `list_features` and `set_feature` turn a feature on for a person, a group, a number of lifters in 100 or everyone, and `list_free_access` and `set_free_access` choose who trains without paying.

An AI's writes have limits by design:

- **Programs are proposals.** A new program or a program change waits for the lifter to accept it in the app. A lifter can choose to accept changes to a single workout automatically.
- **Permission is per connection.** The lifter grants scopes when connecting, and a tool outside them is not listed.
- **Writes are attributed and safe to retry.** Each needs a reason and an idempotency key.
- **Volume is capped.** Each connection gets 60 reads and 10 writes a minute, and 20 proposals a day.

Tool inputs and outputs are listed in [`mcp-tools.json`](../../packages/schema/mcp-tools.json).

## Sign-in

`AUTH_MODE` selects one of two modes:

- **`supabase`**, for production. Supabase Auth issues the tokens and the server verifies their signatures. An AI app signs in with OAuth and the lifter approves it on a consent page this server hosts.
- **`dev`**, for local work. The token is `dev_<athlete id>`. The server refuses to start in this mode when `NODE_ENV` is `production`.

## Configuration

[`.env.development`](.env.development) holds the local defaults, so nothing needs setting to run locally. Put overrides in a `.env` file beside it, which git ignores. [`.env.example`](.env.example) documents every variable. A missing or malformed value stops the server at startup with the variable's name.

## Commands

Run these from `apps/api`. Tests need the local Postgres, and each test file creates its own database.

| Command                       | What it does                                          |
| ----------------------------- | ----------------------------------------------------- |
| `pnpm verify`                 | Types, lint, migration check and tests                |
| `pnpm vitest run test/<file>` | One test file                                         |
| `pnpm gen`                    | Write a migration after changing a table in `src/db/` |
| `pnpm db:migrate`             | Apply migrations to `DATABASE_URL`                    |
| `pnpm db:reset --seed <name>` | Recreate and seed the development database            |

To add a tool, a stored entity or a hand-written migration, start from the generators in [`scripts`](../../scripts#generators).

## Deployment

Railway deploys `main` once CI passes, runs the migrations, then switches over when `/healthz` answers. The service is defined in [`.railway/railway.ts`](../../.railway/railway.ts). A change to Markdown or tests alone does not deploy.

Logs are JSON lines on standard output, and errors go to Sentry when `SENTRY_DSN` is set. Neither carries a lifter's training data.

The conventions for changing this code are in [`AGENTS.md`](AGENTS.md).
