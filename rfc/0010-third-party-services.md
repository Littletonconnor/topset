# RFC 0010: Third-party services and dependencies

Status: Accepted (11 Dec 2026). Merged from three RFCs (Supabase, Railway and the API stack), 23 Dec 2026.

## Summary

Everything Topset does not write itself is a decision that is hard to undo: a hosted service holds the lifter's data or stands between the lifter and it, and a library shapes every file that imports it. Naming each one here, with the reason it was chosen and when to look again, keeps an agent from adding a second tool for a job that already has one.

The server runs on two services. Supabase holds the data in Postgres and signs in both the app and AI clients, acting as the OAuth 2.1 authorization server that MCP requires, with WorkOS AuthKit as the named fallback. Railway runs the API and MCP server as one long-running Node 24 container in the same region as the database, deployed from `main` once the server's own checks pass. The server is built from Hono 4, the official MCP TypeScript SDK in stateless mode, and Drizzle over the postgres.js driver, with Postgres 17 in Docker for local work, tests and CI. Failures and logs go to Sentry, which has its own design in [RFC 0015](0015-crash-reporting.md). A new dependency has to meet the test in part 11.

## Problem

### Training data is relational and long-lived

A session has exercises, an exercise has sets, a program has weeks, days and slots, and a proposal changes a program at a version. Every read an AI makes joins several of these. Four decades of database research show the relational model and SQL absorbing each alternative data model in turn, and recommend them for new systems with structured data [[1]](#sources). A document or key-value store would push those joins into application code, where each new MCP tool rewrites them.

### Per-user data that leaks once is a failed product

Topset starts with one user but is built for more. The failure that matters most is one lifter's data reaching another lifter's AI. A hosted Postgres product that also exposes tables over an automatic REST API adds a second door to that data, guarded by a different mechanism from the API's own.

### OAuth is easy to get wrong

A formal analysis of OAuth 2.0 found attacks on the standard as written, not just on careless implementations, and proposed fixes that later became the OAuth security best practice [[2]](#sources). MCP's authorization rules build on that work: the MCP server is an OAuth resource server, must publish Protected Resource Metadata, must accept only tokens issued for itself, and clients must use PKCE [[3]](#sources). Writing an authorization server by hand means owning every one of those details. Using a managed one means owning only the gaps between it and the specification.

### MCP needs a server that stays up

MCP's Streamable HTTP transport lets the server answer a request with a stream of events and keep it open while a tool runs [[10]](#sources). Serverless functions are billed and limited per invocation, cannot hold state between requests, and cap how long one may run; research on serverless platforms found them a poor fit for exactly this kind of long-lived, stateful, network-heavy work [[8]](#sources). Each cold start also adds latency that the read budget cannot absorb.

### Settings kept only in a dashboard drift

When build commands, health checks and environment names live only in a hosting dashboard, an agent cannot see them, review cannot catch a change to them, and the running service drifts from what the repository describes ([RFC 0001](0001-agent-first-repo.md)). Railway's older file format for service settings, `railway.json`, is deprecated: new services cannot use it and existing files stop being read on 1 January 2027 [[12]](#sources). Its replacement is a TypeScript file in `.railway/` [[11]](#sources).

### A deploy that is not checked can take the server down

A new version that crashes on start, or cannot reach the database, replaces a working one unless something checks it first. Railway switches traffic to a new deployment only after its health check returns a 2xx response, but it does not check again once the deployment is live [[9]](#sources).

### Every layer between a request and its query costs time

A read tool's budget covers parsing, authorisation, several queries and the response. Each library in that path either adds a fixed cost to every call or hides work that grows with the data. Research on applications built with object-relational mappers found two recurring anti-patterns, loading more data than is used and loading related rows one at a time, and that fixing them cut response time by up to 98% in the systems studied [[16]](#sources). Both are invisible when the query is generated from an object graph and visible when the code reads like the SQL it sends.

### A protocol written by hand drifts from its specification

MCP's Streamable HTTP transport defines how requests, responses, event streams, protocol versions and errors travel over one endpoint [[10]](#sources). A hand-written implementation has to track each revision of the specification. The official SDK tracks it for every server that uses it, and it ships a transport that speaks the same `Request` and `Response` objects as the web platform [[17]](#sources).

### New dependencies in a repository built by agents

An agent adds a dependency when it cannot find one that already does the job. Naming the stack in one place, with pinned versions, means an agent that needs a router, a migration or a pool finds the answer instead of adding a second library for it ([RFC 0001](0001-agent-first-repo.md)).

## Goals

1. **One managed provider for data and identity.** The API, the app and every AI client authenticate against one issuer, and all user data lives in one Postgres database. Checked by `.env.example`, which lists one database URL and one auth issuer.
2. **No second door to the data.** No Topset table is reachable through Supabase's automatic data API. Checked by a test that calls that API with the project's public key and gets nothing.
3. **One user can never read or write another's data.** Every table carries the owner's id, and every service call takes the signed-in user. Checked by a test that signs in as two users and tries every read and write across them.
4. **MCP sign-in works in Claude and ChatGPT.** Both complete sign-in and call one read tool. Checked by hand in the auth spike, then by the scheduled production probe.
5. **Tokens are bound to Topset.** The MCP server rejects a token not issued to a registered MCP client, or without the Topset scope a tool needs, with 401 or 403 as the specification says. Checked by the tool sweep.
6. **Always on, one address.** The API answers on its Railway address, and later `mcp.gettopset.app`, with no cold start. Checked by the production probe's latency.
7. **Every merge to `main` that changes the server deploys, and nothing else does.** A deploy starts only from a commit of `main` that passed the server's checks, and only when the merge touches what the server runs. A merge that changes only the iPhone app, tests or docs does not deploy. Checked in the service's deploy history.
8. **A broken build never takes traffic.** The health route checks the process and the database; a deploy that fails it is not promoted. Checked by the deploy history and by a deliberate failing deploy during setup.
9. **Settings are code.** Build and start commands, the health route, the region and the list of variable names live in `.railway/railway.ts`. Checked by `railway config plan`, which shows no drift.
10. **Reads stay within budget.** API and database share a region, so a read's p95 stays at or under 300 ms ([RFC 0008](0008-instant.md)). Checked by the tool sweep against the deployed service.
11. **The stack is fixed.** `apps/api/package.json` lists exactly the runtime dependencies named in this RFC, at exact versions. Checked in review and by `pnpm-lock.yaml`.
12. **Queries read as SQL.** Every query is written with Drizzle's SQL-like builder or its `sql` template, inside `db/`. Checked by the layer rules in `oxlint.config.ts`.
13. **One command gives a working database.** `pnpm db:reset --seed week3` starts Postgres 17, migrates it and loads a named scenario, on a Mac with Docker and on Linux. Checked by running it in CI.
14. **API tests run against real Postgres everywhere.** `pnpm verify` runs the API's integration tests against Postgres 17 locally and in CI, and fails, naming the command to run, when no database is reachable.
15. **MCP follows the specification through the SDK.** No MCP message is parsed or framed by Topset's code. Checked by review of `apps/api/src/mcp/`.

## Proposal

The parts are ordered by how much depends on them: the database and who may read it, then sign-in, then where the server runs, then the libraries it is built from, then the test for anything new.

### 1. Supabase Postgres holds all user data

One Supabase project, `topset`, holds the database. Supabase provides Postgres with backups and point-in-time recovery as a managed service, so no part of the product runs its own database server. Local development and tests use the same Postgres major version in Docker, seeded by `pnpm db:reset`, so tests never touch the hosted database.

Tables are defined with Drizzle in `apps/api/src/db/`, and migrations are SQL files in `apps/api/db/migrations/`, generated by Drizzle Kit and committed. A migration runs before the new API version takes traffic (part 6).

### 2. The API reaches it through the session pooler

Supabase offers three ways in: a direct connection, which is IPv6 only unless the project buys an IPv4 address; a shared pooler (Supavisor) in session mode on port 5432; and the same pooler in transaction mode on port 6543, which does not support prepared statements [[5]](#sources). Supabase recommends direct connections for long-lived servers and notes that an application-side pool may be enough on its own [[5]](#sources).

The API is a long-running container, so it keeps a small pool of its own (the Postgres driver's pool, a handful of connections) and connects through the session-mode pooler. Session mode works over IPv4 from any host and keeps prepared statements, which the query layer uses. Transaction mode is for serverless functions that open a connection per request, which this API does not do.

Every connection to the hosted database is encrypted. The driver sends queries and rows in the clear unless told otherwise, so `apps/api/src/db/encryption.ts` requires TLS for any database that is not on the same machine, and a connection the server will not encrypt fails. It does not check the server's certificate; that would need Supabase's certificate kept in the repository.

### 3. Isolation lives in the service layer, and the data API is shut

Every table but `early_access`, the emails left on the website, has an `athlete_id` column, and every service function takes the signed-in athlete as its first argument and filters by it ([RFC 0002](0002-architecture.md): only `services/` touches `db/`). Because one service layer serves both the app's routes and the MCP tools, one rule covers both.

Supabase also generates a REST API over every table in the schemas it exposes, reachable with the project's public key. Topset's tables live in a schema named `topset`, which is not exposed, and row-level security is turned on for each table with no policies, so that API returns nothing even if the schema is exposed by mistake. The API connects as a role that owns the tables, so its own queries are unaffected.

### 4. Supabase Auth signs in the app and AI clients

Supabase Auth handles Sign in with Apple and email for the app. Its OAuth 2.1 server signs in AI clients: authorization code with PKCE, refresh tokens, OpenID Connect discovery, a JWKS endpoint for verifying tokens, and dynamic client registration for MCP clients [[4]](#sources). The consent screen is Topset's own page; Supabase redirects to it and the user approves or denies there [[4]](#sources).

The MCP server is the resource server. It serves Protected Resource Metadata at `/.well-known/oauth-protected-resource`, naming Supabase's issuer as its authorization server, and answers an unauthenticated request with 401 and a `WWW-Authenticate` header pointing to that metadata [[3]](#sources). It verifies each token's signature against Supabase's JWKS.

Every token is checked, even from an address that has failed too often, because Claude's and ChatGPT's servers each call for many lifters from a few addresses. A bad token costs about a quarter of a millisecond and never reaches the database, the keys are fetched at most once a minute, and Cloudflare lets one address make 300 requests in 10 seconds, so a flood from one address takes under 1% of a server's time. Refusing before the check would save that and lock out everyone who shares the address.

Two gaps between Supabase Auth and the MCP specification are closed in Topset's own code:

- **Topset scopes.** Supabase's scopes are the OpenID ones (`openid`, `email`, `profile`, `phone`) [[4]](#sources). Topset's scopes (`training:read`, `health:read`, the write scopes) are granted on Topset's consent page and stored per user and client in the connections table. The MCP server checks the stored grant, not the token's scope claim, and returns 403 with `insufficient_scope` when a tool needs more [[3]](#sources).
- **Audience.** The specification requires the MCP server to accept only tokens issued for it [[3]](#sources). Supabase's documentation does not say that it binds tokens to a resource; it does put the OAuth client's id in each token [[4]](#sources). The MCP server accepts a token only when its `client_id` claim names a client registered through the MCP flow, so a token the app holds for its own session is not accepted by the MCP server, and the reverse.

A lifter has no password: they sign in with Apple or with an emailed code. Supabase still lets a password be set on any account, so the API refuses a token whose session began with one, except for the directory reviewers' account and the production probe's.

Before Supabase emails a code it can ask for proof that a person is asking, from Cloudflare Turnstile. The connect page runs that check itself; the iPhone app opens `/sign-in/check` in a small web view, only when Supabase asks for it, and sends the answer with the email. Topset holds the check's public key and Supabase its secret one, so Supabase decides. Sign in with Apple never needs it.

Someone who signs in by email can add a passkey in You › Account, and Face ID then replaces the code. Supabase keeps its public half and checks what it signs. The passkey belongs to `gettopset.app`, which names the app in `apple-app-site-association`, so the connect page could use the same one later. That domain never changes: every passkey made for it would stop working. Passkeys stay behind the `passkeys` switch while Supabase calls them experimental, and the emailed code always works too.

### 5. WorkOS AuthKit is the fallback, with a rule for switching

The specification asks authorization servers to support Client ID Metadata Documents, where a client identifies itself with an HTTPS URL instead of registering, and keeps dynamic registration only for backwards compatibility [[3]](#sources). Supabase's documentation describes dynamic registration but not metadata documents, and a public request for them had no answer [[4]](#sources) [[7]](#sources). WorkOS shipped metadata-document support for MCP in November 2025 and kept dynamic registration alongside it [[6]](#sources).

An early spike against real AI clients decides, before the MCP tools are built. Topset switches to WorkOS AuthKit if, after the spike, either Claude or ChatGPT cannot complete sign-in, or the MCP server cannot tell its own tokens from others' as part 4 describes. The switch changes the issuer and the consent page; the resource-server code in part 4 stays, because it depends only on the specification.

### 6. Railway runs one Node container, near the database

The API runs as one Railway service: a container that starts `node` on the API's entry file and listens on the `PORT` variable Railway sets [[9]](#sources). Node 24 runs TypeScript directly, so there is no build step beyond installing dependencies with the lockfile. Railway's default builder detects the Node version from the repository; the service pins it to `.nvmrc`.

The service runs in the same cloud region as the Supabase project, because every MCP read makes several database round trips and each one crosses that distance. The database connection is the long-lived pool described in part 2.

The service is connected to the GitHub repository and deploys its `server` branch, which only CI moves: `land.yml` moves it together with `main`, to a commit that already passed every check ([RFC 0001](0001-agent-first-repo.md)), so a change that breaks the server's checks never deploys. Railway's own "Wait for CI" setting [[14]](#sources) stays off, because it waits for every check on the commit: a failed or cancelled iPhone build held back server fixes for hours, and a skipped deploy was never tried again. Migrations run as the pre-deploy command, before the new version takes traffic.

A deploy therefore runs two versions on one database for a minute, and a migration can't be taken back. So CI rehearses each change first (`pnpm db:rehearse`): the released version fills a database, the new version's migrations run on it, both servers must still answer, and no lifter's rows may be gone. A change that removes something the released version reads ships in two releases. When a deploy or a crash stops a server, it answers the requests it already holds, for up to 10 seconds, before it exits; Railway gives it 20 and starts a crashed one again.

Most merges change only the iPhone app, tests or docs, and a deploy of an unchanged server costs a build, a migration run and a minute of two containers for nothing. Railway's watch paths skip a deploy when no changed file matches them; they are gitignore-style patterns, and a later `!` pattern excludes what an earlier one included [[14]](#sources). The service watches the API's folder, each workspace package the API imports at run time, and the install inputs (`package.json`, `pnpm-lock.yaml`, `pnpm-workspace.yaml`, `.nvmrc`), and then excludes tests, fixtures, screenshots and Markdown. A package missing from the list would merge without ever reaching the server, so `pnpm check:repo` follows the API's `workspace:*` dependencies and fails when one has no pattern.

The API serves `GET /healthz`, which returns 200 only when the process is up and a trivial database query succeeds. Railway polls it during each deploy, by default for up to five minutes, and promotes the new version only on success; the old version keeps serving until then [[9]](#sources). Because Railway does not check health after that, the scheduled probe that signs in as a test athlete and reads a program is the live monitor. Sentry also asks `/healthz` every minute and emails after three failures in a row, and its cron monitor emails when the probe fails or has not run for a day.

### 7. Settings and variable names in the repository

The service, and the website's beside it, is described in `.railway/railway.ts`, Railway's infrastructure file, which is generally available for TypeScript [[11]](#sources). It names the service, its build and start commands, the health route, the region and the environment variable names. `railway config plan` shows the difference between the file and the live project, and `railway config apply` makes them match, refusing a plan that is out of date [[15]](#sources); Railway's GitHub action runs `plan` on pull requests that touch `.railway/` and `apply` when they merge [[11]](#sources). The file does not trigger deploys; the GitHub connection in part 6 does [[11]](#sources).

This adds a top-level folder, `.railway/`, and the `railway` package as a development dependency of the repository root, where the file resolves its imports.

Database URLs and keys are Railway variables, never committed. `.env.example` in `apps/api/` lists every name the API reads, and the API parses its environment once at start, in `config/`, failing fast on a missing value ([RFC 0002](0002-architecture.md)).

### 8. Hono for HTTP, the official MCP SDK for MCP

Hono is a small web framework built on the web platform's `Request` and `Response`, the same objects `fetch` uses. Its Node adapter, `@hono/node-server`, runs a Hono app inside Node's HTTP server [[18]](#sources). Routing, middleware and typed request validation cover what the API needs, and the framework is used in production for internal APIs of large services [[19]](#sources).

The app has one entry file that builds the Hono app and hands it to the adapter. Routes live in `http/`, call `services/`, and parse every input with the Zod schemas from `@topset/schema` ([RFC 0003](0003-types.md)). `GET /healthz` checks the process and the database (part 6).

The version is Hono 4. Hono 5 was published on 8 December 2026 [[22]](#sources). The MCP SDK no longer depends on Hono [[17]](#sources), so moving up is a choice about Hono alone.

The MCP endpoint is `/v1`, the path of the decided address `mcp.gettopset.app/v1`. It is served by `@modelcontextprotocol/server`, the official TypeScript SDK [[17]](#sources), whose handlers take a `Request` and return a `Response` and so plug into a Hono route with no adapter. One address speaks two generations of the protocol: a client on 2026-07-28 or later is answered by the SDK's stateless handler, and one that still opens with `initialize` by its Streamable HTTP transport, so no AI app is turned away for its version.

The server runs stateless: each request builds a server, registers the tools, answers, and closes. The SDK documents stateless mode for API-style servers that keep no session [[17]](#sources). Nothing an MCP client needs between calls lives in the process; it lives in Postgres, keyed by user, so a deploy or a restart never drops a client's state and a second instance can be added without sticky sessions. Tools are registered from the tool list in `@topset/schema`, so the shapes an AI sees are the ones the server parses.

### 9. Drizzle and postgres.js for queries

Drizzle ORM defines tables in TypeScript and writes queries in a builder that mirrors SQL clause by clause, so the query in the code is the query sent [[20]](#sources). Drizzle Kit compares the table definitions with the last migration and writes the next migration as a plain SQL file, which is committed and reviewed (part 1).

The driver is postgres.js. It keeps its own pool, and uses prepared statements by default, which the Supabase session pooler supports and the transaction pooler does not [[20]](#sources) [[21]](#sources). The pool is small (five connections, set by `DATABASE_POOL_MAX`), because Supabase's pooler gives out 15 and a deploy runs two servers for a minute, the old and the new. A second server needs it at three first, because a deploy would then run four. Its connections stay open until the next deploy and are touched every minute (`apps/api/src/keepConnections.ts`), so the first request after a quiet spell never waits for a new one. The version is postgres.js 3; version 4 was published on 8 December 2026 [[22]](#sources), and Drizzle's documentation is written against version 3.

### 10. Postgres 17 in Docker, locally and in CI

`apps/api/compose.yaml` runs the official `postgres:17` image. `pnpm db:reset` starts it if needed, drops and recreates the development database, runs every migration and loads a named seed scenario from `apps/api/scripts/seeds/`. Tests use their own database, so a test run never touches development data.

CI runs the same image as a service container on the Linux job, which GitHub Actions starts before the job's steps and health-checks with `pg_isready` [[23]](#sources). This adds one service to the job that runs `pnpm verify`; the command itself is unchanged.

The API's command-line scripts live in `apps/api/scripts/`, and suites about the whole API in `apps/api/test/`. Drizzle Kit's config, `apps/api/drizzle.config.ts`, is the one TypeScript file allowed at the root of `apps/api` ([RFC 0002](0002-architecture.md), part 5).

### 11. The test for a new dependency

A dependency is added only when it passes every line of this test, and the pull request that adds it says how:

- **Nothing here already does the job.** Look first in this RFC, then in the platform: Node, SwiftUI and Postgres each cover more than an agent tends to assume. Log lines and ULIDs, for example, are a few lines of Topset's own code and need no library.
- **Writing it by hand is the larger risk.** A protocol, a parser for someone else's format or cryptography belongs to a library. A short function does not.
- **It is pinned to an exact version** ([RFC 0009](0009-monorepo-and-codegen.md), part 6), and only the folder that owns its job imports it, by lint where the language allows.
- **It carries nothing about the lifter** to anyone, unless holding that data is its purpose.

A new hosted service is the maintainer's decision, because it brings an account, a bill, and often the lifter's data. A library is not: it needs this test and no RFC. When a choice named in this RFC changes, this RFC changes with it.

### 12. Apple sells the subscription, and the API checks its signature

Apple's rules make In-App Purchase the way to sell Topset in the app, so Apple takes the money, runs the free week and any codes, and holds the card. The API keeps one row for each subscription: its plan, when it ends, whether that period is free, and which offer it came from. No price, card or Apple Account is stored.

Every fact arrives signed by Apple, from the lifter's phone at `PUT /v1/membership` or from Apple's servers at `POST /apple/notifications`. `src/services/appStore.ts` checks the signature with Apple's own library, `@apple/app-store-server-library`, against Apple's root certificate, which is in the repository. That needs no key or account secret. Messages come late and out of order, so a row changes only when the new fact was signed after the stored one. The library asks Apple whether a certificate was withdrawn; if Apple can't be reached the request fails and is sent again.

A service that sits between the app and Apple, such as RevenueCat, would save this code but take a share of revenue and hold a record of every lifter. Topset sells one plan in one store and does not need it.

## Research

### Sources

1. [Stonebraker and Pavlo 2024, What Goes Around Comes Around... And Around](https://db.cs.cmu.edu/papers/2024/whatgoesaround-sigmodrec2024.pdf). Peer-reviewed (SIGMOD Record). The relational model and SQL absorbed each competing data model of the past twenty years.
2. [Fett, Küsters and Schmitz 2016, A Comprehensive Formal Security Analysis of OAuth 2.0](https://arxiv.org/abs/1601.01229). Peer-reviewed (ACM CCS). New attacks on OAuth 2.0 as specified, with fixes, and a proof of security for the fixed protocol.
3. [Model Context Protocol, Authorization (2025-11-25)](https://modelcontextprotocol.io/specification/2025-11-25/basic/authorization). Official specification. Resource server role, Protected Resource Metadata, PKCE, audience binding, client registration order, scope errors.
4. [Supabase, OAuth 2.1 Server](https://supabase.com/docs/guides/auth/oauth-server) and [MCP Authentication](https://supabase.com/docs/guides/auth/oauth-server/mcp-authentication). Official docs. Authorization code with PKCE, OIDC scopes, `client_id` claim, dynamic registration, custom consent UI. No mention of metadata documents or resource indicators.
5. [Supabase, Connection pooling and limits](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits) and [Supavisor FAQ](https://supabase.com/docs/guides/troubleshooting/supavisor-faq-YyP5tI). Official docs. Direct connections are IPv6 only by default; session mode on 5432 keeps prepared statements; transaction mode on 6543 does not.
6. [WorkOS changelog, Client ID Metadata support for MCP auth (30 Nov 2025)](https://workos.com/changelog/client-id-metadata-support-for-mcp-auth). Engineering report (vendor). Metadata documents shipped; dynamic registration kept.
7. [Answer Overflow, "OAuth 2.1 Server MCP Authentication: CIMD support soon?"](https://www.answeroverflow.com/m/1457226093818806343). Secondary (community forum). An unanswered request for metadata-document support in Supabase.
8. [Hellerstein et al. 2019, Serverless Computing: One Step Forward, Two Steps Back](https://arxiv.org/abs/1812.03651). Peer-reviewed (CIDR). Function-as-a-service limits on run time, state and networking make it a poor fit for long-lived, stateful services.
9. [Railway, Healthchecks](https://docs.railway.com/deployments/healthchecks). Official docs. Checks run only during deploy; traffic switches on a 2xx; 300-second default timeout; the app listens on `PORT`.
10. [Model Context Protocol, Transports (2025-11-25)](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports). Official specification. Streamable HTTP may answer with a server-sent event stream held open while a request runs.
11. [Railway, Infrastructure as Code](https://docs.railway.com/infrastructure-as-code). Official docs. `.railway/railway.ts`, `config plan` and `apply`, the GitHub action, and that the file does not trigger deploys.
12. [Railway, Config as Code reference](https://docs.railway.com/config-as-code/reference). Official docs. `railway.json` is deprecated; existing files are read until 1 January 2027.
13. [Railway Help Station, "IaC does not feel production ready for real projects"](https://station.railway.com/feedback/iac-does-not-feel-production-ready-for-r-da53d29a). Secondary (user report). Early complaints about the infrastructure file in larger projects.
14. [Railway, GitHub Autodeploys](https://docs.railway.com/deployments/github-autodeploys). Official docs. Deploys from a branch, and the Wait for CI setting that holds a deploy until GitHub checks pass.
15. [Railway 2026, Railway Infrastructure as Code (guide)](https://railway.com/guides/railway-infrastructure-as-code). Engineering report (vendor, Nov 2026). Settings versioned with the code; a saved plan is rejected if the environment changed since.
16. [Chen et al. 2014, Detecting Performance Anti-patterns for Applications Developed using Object-Relational Mapping](https://ece.uwaterloo.ca/~wshang/pubs/peter_icse2014.pdf). Peer-reviewed (ICSE). Excessive data and one-by-one processing; fixes cut response time by up to 98% in the case studies.
17. [MCP TypeScript SDK, `@modelcontextprotocol/server`](https://www.npmjs.com/package/@modelcontextprotocol/server) and [WebStandardStreamableHTTPServerTransport](https://ts.sdk.modelcontextprotocol.io/v2/classes/_modelcontextprotocol_server.server_streamableHttp.WebStandardStreamableHTTPServerTransport.html). Official docs. Streamable HTTP is recommended for remote servers; a stateless mode for API-style servers; a transport over web `Request` and `Response`.
18. [Hono, Node.js adapter (`@hono/node-server`)](https://github.com/honojs/node-server). Official docs. Runs Hono on Node's web-standard APIs; requires Node above 20. Its benchmark against Express is self-reported.
19. [Wada 2024, The story of web framework Hono, from the creator of Hono (Cloudflare blog)](https://blog.cloudflare.com/the-story-of-web-framework-hono-from-the-creator-of-hono). Engineering report. Hono serves internal APIs of D1, Workers Logs, KV and Queues.
20. [Drizzle, Connect to Supabase](https://orm.drizzle.team/docs/connect-supabase). Official docs. postgres.js as the driver; prepared statements must be off only in transaction pool mode.
21. [Supabase, Connecting with Drizzle](https://supabase.com/docs/guides/database/drizzle). Official docs. Disables prepared statements for the transaction pooler only.
22. [npm registry, `hono`](https://www.npmjs.com/package/hono?activeTab=versions) and [`postgres`](https://www.npmjs.com/package/postgres?activeTab=versions). Official registry. Hono 5.0.0 and postgres 4.3.0 published 8 December 2026.
23. [GitHub Docs, Creating PostgreSQL service containers](https://docs.github.com/en/actions/tutorials/use-containerized-services/create-postgresql-service-containers). Official docs. Service containers on Linux runners, health checks with `pg_isready`, port mapping for jobs on the runner.

Source 6 names WorkOS Connect; that AuthKit uses the same server for MCP is from WorkOS's MCP documentation, which could not be read in full. Source 18's speed figures are self-reported from one benchmark and are not relied on.

### What we learned

1. Structured, joined data belongs in a relational database; nothing in Topset's model argues otherwise [1].
2. OAuth's risks sit in details of the protocol itself, so a maintained authorization server is safer than a hand-written one [2].
3. MCP asks more of an authorization server than plain OAuth 2.1: metadata documents, resource binding and scope challenges [3]. Supabase covers the core flow and leaves metadata documents and audience binding to the resource server [4] [7].
4. A long-running server should hold its own small pool and use a pooler mode that keeps prepared statements [5].
5. Long-lived, streaming work suits an always-on process better than functions [8] [10].
6. Railway's health check protects a deploy but not the hours after it, so live monitoring is separate [9].
7. The repository-file format for Railway settings changed in 2026; the TypeScript file is the supported one [11] [12]. It is new, and early users report rough edges [13].
8. The costly mistakes in database code come from hiding queries, so a builder that reads as SQL is the safer default [16] [20].
9. The MCP SDK follows the specification and offers a stateless, web-standard transport that fits a Hono route [10] [17].
10. Hono on Node is a mature combination used for production internal APIs [18] [19].
11. The same Postgres image can run locally and as a CI service with no extra tooling [23].

## Alternatives considered

- **Neon or another serverless Postgres, with a separate auth provider.** Strong for branching databases per pull request. Not chosen because it adds a second vendor for identity, and branching matters less with Postgres in Docker for tests.
- **WorkOS AuthKit from the start.** Closest to the current MCP specification [6]. Not chosen first because Supabase Auth already signs in the app, so one issuer serves both; it remains the fallback in part 5.
- **A hand-written authorization server.** Full control over every MCP detail. Rejected for the reasons in source 2.
- **Serverless functions (Vercel, Cloudflare Workers, Supabase Edge Functions).** No servers to size and generous free tiers. Rejected for the reasons in source 8 and the streaming transport [10], and because per-request connections would need the transaction pooler, which drops prepared statements.
- **Fly.io or Render.** Comparable long-running containers; Fly.io places machines in many regions. Not chosen because Railway's GitHub deploys, health-gated promotion and repository settings cover this service with the least setup, and nothing here needs many regions.
- **A virtual machine.** Most control. Rejected because patching and TLS become this project's work.
- **Express or Fastify.** Larger ecosystems; Fastify validates with JSON Schema at high speed. Not chosen because both are built on Node's own request objects, while the MCP SDK's web-standard transport and Hono share `Request` and `Response`, so MCP plugs in with no adapter.
- **Prisma.** The most widely used TypeScript ORM, with a polished schema language and migrations. Not chosen because it puts a separate query engine and its own schema language between the code and SQL, which hides the queries this RFC wants visible [16], and adds a second schema to keep in step with Zod.
- **Kysely or plain SQL with postgres.js.** Kysely is a typed SQL builder with no ORM layer; plain SQL is the most direct. Not chosen because neither generates migrations from table definitions, which part 1 relies on.
- **Writing MCP by hand on Hono.** No dependency, full control. Rejected because the transport has many details that change between specification revisions [10], and owning them is the work the SDK exists to remove.
- **PGlite or an in-memory database for tests.** No Docker needed. Not chosen because it is not the same server the product runs on, which [RFC 0005](0005-tests.md) requires for integration tests.
- **Hono 5 and postgres.js 4.** Newest releases. Not chosen yet because each is days old and the SDK and Drizzle are written against the previous majors [17] [20] [22].

## Tradeoffs and risks

- **One vendor for data and identity.** An outage at Supabase stops both sign-in and the API. Accepted: the phone logs offline ([RFC 0008](0008-instant.md)), so a lifter mid-workout is not affected, and one vendor is one set of keys and one bill.
- **Isolation in code, not in the database.** Row-level security policies keyed to the signed-in user would make the database enforce isolation itself. Not chosen as the main guard, because the API would then have to pass each user's identity into every connection, which a shared pool makes error-prone. The isolation test is the check; RLS with no policies guards only the data API.
- **A young settings format.** The infrastructure file is recent and has open complaints [13]. Accepted because the old format stops working on 1 January 2027 [12], and settings outside the repository are the larger risk. If the file blocks a setting, that setting is changed in the dashboard and recorded in a comment in the file.
- **One container, one region.** A crash stops the API until Railway starts it again. Accepted until real users arrive: the phone logs offline, and a second server is one setting away. Request limits are counted in each server's memory, so with two a client would get up to twice its limit; the reads an AI may make are counted in the database.
- **The MCP SDK is heavy.** It brings its own copies of an HTTP framework, a JSON Schema validator and OAuth helpers. Accepted, because only the transport and server are imported at run time; revisit if install size or cold start matters.
- **Docker is required for local work.** A Mac needs Docker Desktop, and a cloud agent needs a running Docker daemon. Accepted, because the alternative is tests against a different database.
- **Pinned to older majors.** Hono 4 and postgres.js 3 will stop receiving fixes eventually. Revisit when the MCP SDK moves to Hono 5, or when Drizzle documents postgres.js 4.

Revisit Supabase Auth if Supabase documents Client ID Metadata Documents and resource binding, which would remove the code in part 4. Revisit Railway if the API needs more than one region, or if its infrastructure file cannot express a setting the service needs.
