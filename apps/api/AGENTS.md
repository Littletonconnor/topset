# apps/api

The Topset API and MCP server: Hono on Node, the official MCP SDK, Drizzle
over Postgres 17 (RFC 0010). One service layer serves the app's routes and
the AI's tools, so the two can never disagree.

## Rules

- Layers point down: `src/http/` and `src/mcp/` call `src/services/`; only
  services touch `src/db/`; `src/config/` imports nothing. Oxlint enforces it.
  Each library has one home: Hono in `src/http/`, the MCP SDK in `src/mcp/`,
  Drizzle and postgres in `src/services/` and `src/db/`.
- Request and reply shapes come from `@topset/schema`; routes and tools
  define no `z.object` of their own.
  `src/server.ts` is the one file that wires http and mcp together.
- `deps.now()` is the clock. Read the time through it, never `new Date()`, so
  tests pin "today" (`SEED_NOW` is the week3 seed's Tuesday).
- Every service function takes `(deps, caller, input)` and reads or writes
  only `caller.athleteId`'s rows. The owner of a written row comes from the
  caller, never from the payload. `test/isolation*.test.ts` prove it; extend
  it with every new service. The one exception is a developer tool
  (`audience: "developer"` in the contract, `src/mcp/developerTools.ts`): it
  works across lifters, is listed and answered only for athletes named in
  `DEVELOPER_ATHLETE_IDS`, and its service refuses any caller without
  `caller.developer`.
- Every table lives in the `topset` schema, has `athlete_id` first in its
  primary key, and calls `.enableRLS()` with no policies. Only `early_access`,
  emails left on the website before anyone has an account, has no owner. Children point at
  their parent through `(athlete_id, id)`.
- Parse every input with `@topset/schema` before it reaches a service.
- Start an MCP tool with `pnpm new:tool <name>` and a stored entity with
  `pnpm new:entity <Name> <prefix>`, from the repo root.
- A new route or MCP tool gets a case in `test/sweepCases.ts` in the same
  change. The sweep calls it over HTTP, parses the reply with its schema and
  holds it to its budget in `perf-budgets.json`; it fails on anything missing.
- Ids are typed: make them with `newId(prefix, Schema)` from
  `src/services/ids.ts`. Branded id columns use `.$type<...>()`.
- Load related rows in one query per table (`inArray`), never one by one.
- Changed a table? Run `pnpm gen` and commit the SQL it writes into
  `db/migrations/`. Never edit a migration that has been merged.
- A feature that should reach chosen people first gets a name in
  `packages/schema/src/features.ts` and a check with `featuresOf`. Anything
  else given to chosen people stores a target and matches it with `targetsOf`
  (`src/services/people.ts`), never a list of its own.
- Let an error from Supabase being down throw: `src/services/unreachable.ts` makes it a 503 the phone sends
  again. Never answer 401 or 404 for it (`test/outage.test.ts`).
- Log with the logger in `src/log.ts`, never `console`. Scripts may print.
  Every line reaches Sentry when `SENTRY_DSN` is set (`src/crashReporting.ts`,
  the only file that imports `@sentry/node`); an `error` line with `err`
  becomes a Sentry issue that alerts, and a `warn` line with `err` one that
  waits to be burned down. Each request ends in one `request` line: say what
  you learn about it with `addToEvent({ ... })` (`src/requestEvent.ts`), never
  in a second line, and read bodies with `readBody`, which records the field
  that was refused. Write the log with the code, not later: a new route
  or tool that can fail unexpectedly lets the error throw (the app's onError
  and `bind` log it), and a catch that binds an error rethrows or logs it.
  The lint rules `log-shape` and `caught-errors` enforce it: the message is a
  fixed lowercase phrase ("tool failed"), fields are an object literal with
  snake_case keys, and no key names the lifter or their data (ids, emails,
  tokens, paths, names, loads, reps, RPE: `scripts/src/logKeys.ts`). Log the
  route pattern, never the path. A failure that is part of normal use is
  caught without binding it: `catch { return null; }` (RFC 0015, part 7).
- `load × reps @ RPE` in anything a user or an AI reads, with loads in the
  lifter's unit: `loadText` in `src/services/display.ts` or training's
  `formatLb`. MCP replies run inside the lifter's unit (`src/services/lifterUnits.ts`);
  every `_lb` field stays pounds.
- Only `src/services/appStore.ts` reads what Apple signs about a subscription.
  Tests make such facts with `test/appleSigned.ts`.

## Commands

- `pnpm db:reset --seed week3`: start Postgres in Docker, recreate
  `topset_dev`, migrate, seed. Prints the dev token to sign in with.
  Scenarios live in `scripts/seeds/scenarios.ts`.
- `pnpm dev`: serve on port 8787 with dev sign-in; logs JSON lines to
  api.log in the repo root's `.logs` folder, made on first run.
- `pnpm verify`: typecheck, lint, migration check, tests. Tests need local
  Postgres; each test file makes its own database.
- `pnpm vitest run test/<file>`: one test file.
- `pnpm db:migrate`: apply migrations to `DATABASE_URL` (Railway's pre-deploy).
- `pnpm db:rehearse <folder>` from the root: fill a database with the released
  version (a checkout of the `server` branch), migrate it with this one, and
  check that both still answer and nothing was lost. CI runs it before every
  release, so removing something the released server reads takes two releases:
  stop reading it, then remove it.
- `pnpm db:load`: 10,000 lifters and 500 open phones, timed (flags in `scripts/loadTest.ts`).
- `pnpm db:demo`: make the three demo lifters' accounts in production and
  rebuild their data dated from today (`scripts/seeds/demo.ts`), plus the
  directory reviewers' account when `REVIEW_PASSWORD` is set. Needs
  `DATABASE_URL` and `SUPABASE_SECRET_KEY`; the "Seed demo lifters" workflow runs it.
- `COACHING_TRANSCRIPT=/tmp/asks.md pnpm vitest run test/coachingAsks.test.ts`:
  replays the coaching asks in `test/coachingAsks.json` and writes every
  reply beside each ask's checklist.

## Coaching evals

After any change to what a tool returns, a tool's description or
`src/mcp/instructions.ts`, replay the asks on main and on your branch, score
each ask 1–5 against its checklist (what the replies let an AI say), add both
runs to `test/coachingScores.json`, and put the before and after averages in
the pull request. Pin a fixed answer you fixed in `test/coachingEvals*.test.ts`.
A new kind of ask goes into `coachingAsks.json` with its calls and checklist.

## Where things live

- `src/main.ts` starts the server; `src/server.ts` builds it.
- `src/config/env.ts` parses the environment; `.env.example` lists every
  variable, `.env.development` holds the local defaults.
- `src/db/` one file per table group; `src/db/client.ts` the pool.
- `src/services/` one file per subject; `src/services/caller.ts` the caller.
- `src/http/app.ts` routes; `src/http/signIn.ts` the bearer check;
  `src/http/requestLimits.ts` the body size and request-rate ceilings every
  request meets first. Tests get room for whole suites through `serveApp`.
  `callerAddress.ts` is whose address a request counts against,
  `uploadLimit.ts` how much one lifter may send in a day, and
  `pageSecurity.ts` what browsers are told about every page. `app.ts` refuses an
  AI's token on every route but MCP, and `test/aiTokenRoutes.test.ts` tries them all.
- `src/mcp/server.ts` the stateless MCP endpoint, served at path /v1;
  `src/mcp/handlers.ts` names every tool's handler (`readTools.ts`,
  `writeTools.ts`, and one file per tool from `pnpm new:tool`), each bound to
  its contract with `bind` from `src/mcp/calls.ts`, which checks scope, parses
  input and shapes every result.
- `src/mcp/instructions.ts` the voice rules sent at connect; `prompts.ts` the
  ten prompts and `resources.ts` the `topset://` resources, both named in
  `@topset/schema/mcp/`. Read tools and the profile resource spend the
  connection's 60 reads a minute (`src/services/readLimit.ts`); tests that
  make many reads get room through `mcpAs` and `serveApp`.
- A tool's service returns its output or a `Failure` (`src/services/failures.ts`):
  a code, a message and a fix the model can act on. The math comes from
  `@topset/training`; services load its inputs and add names and headlines.
- `test/` suites about the whole API, and their helpers; unit tests sit
  beside their file in `src/`.

## Sign-in

- `AUTH_MODE=supabase` (production): `src/services/supabaseTokens.ts` checks each token's ES256 signature against the
  project's keys. A token without `client_id` is the lifter (the app, or the consent page); its athlete id is
  `athleteIdForUser(sub)`, fixed per Supabase user. A token with `client_id` is an AI app and signs in as the
  connection the lifter approved for that client, or not at all.
- AI apps find Supabase from the 401 challenge and the Protected Resource
  Metadata; Supabase sends the lifter to the consent page. Both are served by
  `src/http/oauth.ts`; the page's decision saves the chosen scopes on
  the connection before approving (`src/services/consent.ts`).
- `src/services/supabaseAuth.ts` is the only module that calls Supabase. Tests fake it with
  `test/supabaseIssuer.ts`; `test/oauth.test.ts` runs the whole flow.
- `src/http/personCheck.ts` checks that a person is asking for a code, only when Supabase answers
  `captcha_failed`. The app opens its page, `GET /sign-in/check`; the consent page runs it in place.
- `AUTH_MODE=dev` accepts `Bearer dev_<athlete id>` and is refused in
  production. The sweep and most tests use it.
