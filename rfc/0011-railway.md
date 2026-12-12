# RFC 0011: Railway for hosting the API

Status: Accepted (11 Dec 2026).

## Summary

The API and MCP server have to be reachable at one stable HTTPS address, stay up between workouts, hold streaming connections open for AI clients, and redeploy from `main` without anyone running a command. They also have to answer reads within the budget in [RFC 0008](0008-instant.md), which puts a ceiling on how far the server may sit from the database.

This RFC runs the API as one long-running Node 24 container on Railway, deployed from the GitHub repository on every merge to `main` that changes the server, once CI has passed, and placed in the same cloud region as the Supabase database ([RFC 0010](0010-supabase.md)). The service's settings live in the repository as Railway's TypeScript infrastructure file, so an agent can read and change them in a pull request. A health check gates each deploy, and a scheduled probe watches the live server, because Railway checks health only while deploying.

## Problem

### MCP needs a server that stays up

MCP's Streamable HTTP transport lets the server answer a request with a stream of events and keep it open while a tool runs [[3]](#sources). Serverless functions are billed and limited per invocation, cannot hold state between requests, and cap how long one may run; research on serverless platforms found them a poor fit for exactly this kind of long-lived, stateful, network-heavy work [[1]](#sources). Each cold start also adds latency that the read budget cannot absorb.

### Settings kept only in a dashboard drift

When build commands, health checks and environment names live only in a hosting dashboard, an agent cannot see them, review cannot catch a change to them, and the running service drifts from what the repository describes ([RFC 0001](0001-agent-first-repo.md)). Railway's older file format for service settings, `railway.json`, is deprecated: new services cannot use it and existing files stop being read on 1 January 2027 [[5]](#sources). Its replacement is a TypeScript file in `.railway/` [[4]](#sources).

### A deploy that is not checked can take the server down

A new version that crashes on start, or cannot reach the database, replaces a working one unless something checks it first. Railway switches traffic to a new deployment only after its health check returns a 2xx response, but it does not check again once the deployment is live [[2]](#sources).

## Goals

1. **Always on, one address.** The API answers on its Railway address, and later `mcp.gettopset.app`, with no cold start. Checked by the production probe's latency.
2. **Every merge to `main` that changes the server deploys, and nothing else does.** A deploy starts only from `main` after CI passes, and only when the merge touches what the server runs. A merge that changes only the iPhone app, tests or docs does not deploy. Checked in the service's deploy history.
3. **A broken build never takes traffic.** The health route checks the process and the database; a deploy that fails it is not promoted. Checked by the deploy history and by a deliberate failing deploy during setup.
4. **Settings are code.** Build and start commands, the health route, the region and the list of variable names live in `.railway/railway.ts`. Checked by `railway config plan`, which shows no drift.
5. **Reads stay within budget.** API and database share a region, so a read's p95 stays at or under 300 ms ([RFC 0008](0008-instant.md)). Checked by the tool sweep against the deployed service.

## Proposal

The parts are ordered by what each one protects: availability first, then safe deploys, then settings as code, then secrets.

### 1. One long-running Node container, near the database

The API runs as one Railway service: a container that starts `node` on the API's entry file and listens on the `PORT` variable Railway sets [[2]](#sources). Node 24 runs TypeScript directly, so there is no build step beyond installing dependencies with the lockfile. Railway's default builder detects the Node version from the repository; the service pins it to `.nvmrc`.

The service runs in the same cloud region as the Supabase project, because every MCP read makes several database round trips and each one crosses that distance. The database connection is the long-lived pool described in [RFC 0010](0010-supabase.md), part 2.

### 2. Deploys from `main`, gated by CI and a health check

The service is connected to the GitHub repository and deploys `main`. With Railway's "Wait for CI" setting it builds only after the repository's GitHub checks pass [[8]](#sources), so a merge that breaks `pnpm verify` never deploys. Migrations run as the pre-deploy command, before the new version takes traffic.

Most merges change only the iPhone app, tests or docs, and a deploy of an unchanged server costs a build, a migration run and a minute of two containers for nothing. Railway's watch paths skip a deploy when no changed file matches them; they are gitignore-style patterns, and a later `!` pattern excludes what an earlier one included [[8]](#sources). The service watches the API's folder, each workspace package the API imports at run time, and the install inputs (`package.json`, `pnpm-lock.yaml`, `pnpm-workspace.yaml`, `.nvmrc`), and then excludes tests, fixtures, screenshots and Markdown. A package missing from the list would merge without ever reaching the server, so `pnpm check:repo` follows the API's `workspace:*` dependencies and fails when one has no pattern.

The API serves `GET /healthz`, which returns 200 only when the process is up and a trivial database query succeeds. Railway polls it during each deploy, by default for up to five minutes, and promotes the new version only on success; the old version keeps serving until then [[2]](#sources). Because Railway does not check health after that, the scheduled probe that signs in as a test athlete and reads a program is the live monitor.

### 3. Settings in `.railway/railway.ts`

The service is described in `.railway/railway.ts`, Railway's infrastructure file, which is generally available for TypeScript [[4]](#sources). It names the service, its build and start commands, the health route, the region and the environment variable names. `railway config plan` shows the difference between the file and the live project, and `railway config apply` makes them match, refusing a plan that is out of date [[9]](#sources); Railway's GitHub action runs `plan` on pull requests that touch `.railway/` and `apply` when they merge [[4]](#sources). The file does not trigger deploys; the GitHub connection in part 2 does [[4]](#sources).

This adds a top-level folder, `.railway/`, and the `railway` package as a development dependency of the repository root, where the file resolves its imports, both decided here.

### 4. Secrets in Railway, names in the repository

Database URLs and keys are Railway variables, never committed. `.env.example` in `apps/api/` lists every name the API reads, and the API parses its environment once at start, in `config/`, failing fast on a missing value ([RFC 0002](0002-architecture.md)).

## Research

### Sources

1. [Hellerstein et al. 2019, Serverless Computing: One Step Forward, Two Steps Back](https://arxiv.org/abs/1812.03651). Peer-reviewed (CIDR). Function-as-a-service limits on run time, state and networking make it a poor fit for long-lived, stateful services.
2. [Railway, Healthchecks](https://docs.railway.com/deployments/healthchecks). Official docs. Checks run only during deploy; traffic switches on a 2xx; 300-second default timeout; the app listens on `PORT`.
3. [Model Context Protocol, Transports (2025-11-25)](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports). Official specification. Streamable HTTP may answer with a server-sent event stream held open while a request runs.
4. [Railway, Infrastructure as Code](https://docs.railway.com/infrastructure-as-code). Official docs. `.railway/railway.ts`, `config plan` and `apply`, the GitHub action, and that the file does not trigger deploys.
5. [Railway, Config as Code reference](https://docs.railway.com/config-as-code/reference). Official docs. `railway.json` is deprecated; existing files are read until 1 January 2027.
6. [Supabase, Connection pooling and limits](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits). Official docs. A long-running container can rely on its own connection pool.
7. [Railway Help Station, "IaC does not feel production ready for real projects"](https://station.railway.com/feedback/iac-does-not-feel-production-ready-for-r-da53d29a). Secondary (user report). Early complaints about the infrastructure file in larger projects.
8. [Railway, GitHub Autodeploys](https://docs.railway.com/deployments/github-autodeploys). Official docs. Deploys from a branch, and the Wait for CI setting that holds a deploy until GitHub checks pass.
9. [Railway 2026, Railway Infrastructure as Code (guide)](https://railway.com/guides/railway-infrastructure-as-code). Engineering report (vendor, Nov 2026). Settings versioned with the code; a saved plan is rejected if the environment changed since.

### What we learned

1. Long-lived, streaming work suits an always-on process better than functions [1] [3].
2. Railway's health check protects a deploy but not the hours after it, so live monitoring is separate [2].
3. The repository-file format for Railway settings changed in 2026; the TypeScript file is the supported one [4] [5]. It is new, and early users report rough edges [7].

## Tradeoffs

- **A young settings format.** The infrastructure file is recent and has open complaints [7]. Accepted because the old format stops working on 1 January 2027 [5], and settings outside the repository are the larger risk. If the file blocks a setting, that setting is changed in the dashboard and recorded in a comment in the file.
- **One container, one region.** A single instance restarts on deploy and fails with its region. Accepted for one user; Railway can add replicas later without changing the code.

## Alternatives

- **Serverless functions (Vercel, Cloudflare Workers, Supabase Edge Functions).** No servers to size and generous free tiers. Rejected for the reasons in source 1 and the streaming transport [3], and because per-request connections would need the transaction pooler, which drops prepared statements.
- **Fly.io or Render.** Comparable long-running containers; Fly.io places machines in many regions. Not chosen because Railway's GitHub deploys, health-gated promotion and repository settings cover this service with the least setup, and nothing here needs many regions.
- **A virtual machine.** Most control. Rejected because patching and TLS become this project's work.

## Decisions this RFC records

- The API is hosted on Railway; the database stays on Supabase (3 Dec 2026, confirmed 11 Dec 2026).

Revisit if the API needs more than one region, or if Railway's infrastructure file cannot express a setting the service needs.
