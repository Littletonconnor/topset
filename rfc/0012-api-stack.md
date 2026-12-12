# RFC 0012: The API's server stack

Status: Accepted (11 Dec 2026).

## Summary

The API and MCP server are the only path between a lifter's training record and their AI, and every read an AI makes has a budget of 300 ms at p95 ([RFC 0008](0008-instant.md)). The server therefore needs a request layer that adds almost nothing to each call, one MCP implementation that follows the specification without Topset owning the protocol, and a database layer whose queries can be read as SQL, so that a slow query is visible in review rather than hidden behind an object model.

This RFC names the libraries that `apps/api` is built from and the few repository rules they need: Hono 4 on Node through its Node adapter for HTTP, the official MCP TypeScript SDK in stateless Streamable HTTP mode for MCP, Drizzle ORM with Drizzle Kit migrations over the postgres.js driver for the database, and Postgres 17 in Docker for local development, tests and CI. [RFC 0010](0010-supabase.md) already chose Drizzle and Docker; this RFC records the rest, and the versions, so each is decided once.

## Problem

### Every layer between a request and its query costs time

A read tool's budget covers parsing, authorisation, several queries and the response. Each library in that path either adds a fixed cost to every call or hides work that grows with the data. Research on applications built with object-relational mappers found two recurring anti-patterns, loading more data than is used and loading related rows one at a time, and that fixing them cut response time by up to 98% in the systems studied [[1]](#sources). Both are invisible when the query is generated from an object graph and visible when the code reads like the SQL it sends.

### A protocol written by hand drifts from its specification

MCP's Streamable HTTP transport defines how requests, responses, event streams, protocol versions and errors travel over one endpoint [[2]](#sources). A hand-written implementation has to track each revision of the specification. The official SDK tracks it for every server that uses it, and it ships a transport that speaks the same `Request` and `Response` objects as the web platform [[3]](#sources).

### Tests that do not use the real database miss real failures

[RFC 0005](0005-tests.md) already requires routes and tools to be tested over real HTTP against real Postgres. That needs one Postgres version that a Mac, a Linux cloud agent and CI can all start with one command, and that matches the major version of the hosted database.

### New dependencies in a repository built by agents

An agent adds a dependency when it cannot find one that already does the job. Naming the stack in one place, with pinned versions, means an agent that needs a router, a migration or a pool finds the answer instead of adding a second library for it ([RFC 0001](0001-agent-first-repo.md)).

## Goals

1. **The stack is fixed.** `apps/api/package.json` lists exactly the runtime dependencies named in this RFC, at exact versions. Checked in review and by `pnpm-lock.yaml`.
2. **Queries read as SQL.** Every query is written with Drizzle's SQL-like builder or its `sql` template, inside `db/`. Checked by the layer rules in `oxlint.config.ts`.
3. **One command gives a working database.** `pnpm db:reset --seed week3` starts Postgres 17, migrates it and loads a named scenario, on a Mac with Docker and on Linux. Checked by running it in CI.
4. **API tests run against real Postgres everywhere.** `pnpm verify` runs the API's integration tests against Postgres 17 locally and in CI, and fails, naming the command to run, when no database is reachable.
5. **MCP follows the specification through the SDK.** No MCP message is parsed or framed by Topset's code. Checked by review of `apps/api/src/mcp/`.

## Proposal

The parts are ordered by how many requests each one touches: the HTTP layer is on every call, then MCP, then the database, then the local and CI database, then the repository rules.

### 1. Hono on Node for HTTP

Hono is a small web framework built on the web platform's `Request` and `Response`, the same objects `fetch` uses. Its Node adapter, `@hono/node-server`, runs a Hono app inside Node's HTTP server [[4]](#sources). Routing, middleware and typed request validation cover what the API needs, and the framework is used in production for internal APIs of large services [[5]](#sources).

The app has one entry file that builds the Hono app and hands it to the adapter. Routes live in `http/`, call `services/`, and parse every input with the Zod schemas from `@topset/schema` ([RFC 0003](0003-types.md)). `GET /healthz` checks the process and the database ([RFC 0011](0011-railway.md)).

The version is Hono 4. Hono 5 was published on 8 December 2026, and the MCP SDK in part 2 declares Hono 4 as its own dependency [[3]](#sources) [[8]](#sources), so one major version serves both until the SDK moves.

### 2. The official MCP SDK, stateless

The MCP endpoint is `/v1`, the path of the decided address `mcp.gettopset.app/v1`. It is served by `@modelcontextprotocol/sdk`, the official TypeScript SDK [[3]](#sources), through its web-standard Streamable HTTP transport, which takes a `Request` and returns a `Response` and so plugs into a Hono route with no adapter.

The server runs stateless: each request builds a server, registers the tools, answers, and closes. The SDK documents stateless mode for API-style servers that keep no session [[3]](#sources). Nothing an MCP client needs between calls lives in the process; it lives in Postgres, keyed by user, so a deploy or a restart never drops a client's state and a second instance can be added without sticky sessions. Tools are registered from the tool list in `@topset/schema`, so the shapes an AI sees are the ones the server parses.

### 3. Drizzle and postgres.js for the database

Drizzle ORM defines tables in TypeScript and writes queries in a builder that mirrors SQL clause by clause, so the query in the code is the query sent [[6]](#sources). Drizzle Kit compares the table definitions with the last migration and writes the next migration as a plain SQL file, which is committed and reviewed ([RFC 0010](0010-supabase.md), part 1).

The driver is postgres.js. It keeps its own pool, and uses prepared statements by default, which the Supabase session pooler supports and the transaction pooler does not [[6]](#sources) [[7]](#sources). The pool is small (five connections by default, set by `DATABASE_POOL_MAX`), because one long-running process serves every request ([RFC 0010](0010-supabase.md), part 2). The version is postgres.js 3; version 4 was published on 8 December 2026 [[8]](#sources), and Drizzle's documentation is written against version 3.

All tables live in the `topset` Postgres schema, with row-level security on and no policies ([RFC 0010](0010-supabase.md), part 3).

### 4. Postgres 17 in Docker, locally and in CI

`apps/api/compose.yaml` runs the official `postgres:17` image. `pnpm db:reset` starts it if needed, drops and recreates the development database, runs every migration and loads a named seed scenario from `apps/api/scripts/seeds/`. Tests use their own database, so a test run never touches development data.

CI runs the same image as a service container on the Linux job, which GitHub Actions starts before the job's steps and health-checks with `pg_isready` [[9]](#sources). This adds one service to the job that runs `pnpm verify`; the command itself is unchanged.

### 5. Repository rules

- **Command-line scripts** for the API live in `apps/api/scripts/`, like a package's `scripts/`. Suites about the whole API, such as the per-user isolation test, and their helpers live in `apps/api/test/`, like a package's `test/` ([RFC 0002](0002-architecture.md), part 5). Drizzle Kit's config file, `apps/api/drizzle.config.ts`, is the one TypeScript file allowed at the root of `apps/api`. `scripts/src/placement.ts` enforces all three.
- **Logs** are one JSON object per line, written to standard output and, in development, to `.logs/api.log`, by a short logger in `apps/api/src/log.ts`. No logging library is added: the format is a single `JSON.stringify` call.
- **Ids** are made with a ULID function in the API, using Node's `crypto`; no ULID library is added.

## Research

### Sources

1. [Chen et al. 2014, Detecting Performance Anti-patterns for Applications Developed using Object-Relational Mapping](https://ece.uwaterloo.ca/~wshang/pubs/peter_icse2014.pdf). Peer-reviewed (ICSE). Excessive data and one-by-one processing; fixes cut response time by up to 98% in the case studies.
2. [Model Context Protocol, Transports (2025-11-25)](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports). Official specification. Streamable HTTP over one endpoint, with optional event streams.
3. [MCP TypeScript SDK, README](https://raw.githubusercontent.com/modelcontextprotocol/typescript-sdk/v1.x/README.md) and [WebStandardStreamableHTTPServerTransport](https://ts.sdk.modelcontextprotocol.io/v2/classes/_modelcontextprotocol_server.server_streamableHttp.WebStandardStreamableHTTPServerTransport.html). Official docs. Streamable HTTP is recommended for remote servers; a stateless mode for API-style servers; a transport over web `Request` and `Response`.
4. [Hono, Node.js adapter (`@hono/node-server`)](https://github.com/honojs/node-server). Official docs. Runs Hono on Node's web-standard APIs; requires Node above 20. Its benchmark against Express is self-reported.
5. [Wada 2024, The story of web framework Hono, from the creator of Hono (Cloudflare blog)](https://blog.cloudflare.com/the-story-of-web-framework-hono-from-the-creator-of-hono). Engineering report. Hono serves internal APIs of D1, Workers Logs, KV and Queues.
6. [Drizzle, Connect to Supabase](https://orm.drizzle.team/docs/connect-supabase). Official docs. postgres.js as the driver; prepared statements must be off only in transaction pool mode.
7. [Supabase, Connecting with Drizzle](https://supabase.com/docs/guides/database/drizzle). Official docs. Disables prepared statements for the transaction pooler only.
8. [npm registry, `hono`](https://www.npmjs.com/package/hono?activeTab=versions) and [`postgres`](https://www.npmjs.com/package/postgres?activeTab=versions). Official registry. Hono 5.0.0 and postgres 4.3.0 published 8 December 2026; the MCP SDK 1.32 depends on Hono 4.
9. [GitHub Docs, Creating PostgreSQL service containers](https://docs.github.com/en/actions/tutorials/use-containerized-services/create-postgresql-service-containers). Official docs. Service containers on Linux runners, health checks with `pg_isready`, port mapping for jobs on the runner.

Source 4's speed figures are self-reported from one benchmark and are not relied on; the argument for Hono is its web-standard model and size, not a benchmark.

### What we learned

1. The costly mistakes in database code come from hiding queries, so a builder that reads as SQL is the safer default [1] [6].
2. The MCP SDK follows the specification and offers a stateless, web-standard transport that fits a Hono route [2] [3].
3. Hono on Node is a mature combination used for production internal APIs [4] [5].
4. Prepared statements are only a problem with transaction pooling; the session pooler and a long-running server keep them [6] [7].
5. The same Postgres image can run locally and as a CI service with no extra tooling [9].

## Alternatives considered

- **Express or Fastify.** Larger ecosystems; Fastify validates with JSON Schema at high speed. Not chosen because both are built on Node's own request objects, while the MCP SDK's web-standard transport and Hono share `Request` and `Response`, so MCP plugs in with no adapter.
- **Prisma.** The most widely used TypeScript ORM, with a polished schema language and migrations. Not chosen because it puts a separate query engine and its own schema language between the code and SQL, which hides the queries this RFC wants visible [1], and adds a second schema to keep in step with Zod.
- **Kysely or plain SQL with postgres.js.** Kysely is a typed SQL builder with no ORM layer; plain SQL is the most direct. Not chosen because neither generates migrations from table definitions, which [RFC 0010](0010-supabase.md) relies on.
- **Writing MCP by hand on Hono.** No dependency, full control. Rejected because the transport has many details that change between specification revisions [2], and owning them is the work the SDK exists to remove.
- **PGlite or an in-memory database for tests.** No Docker needed. Not chosen because it is not the same server the product runs on, which [RFC 0005](0005-tests.md) requires for integration tests.
- **Hono 5 and postgres.js 4.** Newest releases. Not chosen yet because each is days old and the SDK and Drizzle are written against the previous majors [3] [6] [8].

## Tradeoffs and risks

- **The MCP SDK is heavy.** It brings its own copies of an HTTP framework, a JSON Schema validator and OAuth helpers. Accepted, because only the transport and server are imported at run time; revisit if install size or cold start matters.
- **Docker is required for local work.** A Mac needs Docker Desktop, and a cloud agent needs a running Docker daemon. Accepted, because the alternative is tests against a different database.
- **Pinned to older majors.** Hono 4 and postgres.js 3 will stop receiving fixes eventually. Revisit when the MCP SDK moves to Hono 5, or when Drizzle documents postgres.js 4.
