# Topset roadmap

What is left to build, in the order to build it. The goal is an app Connor uses
for his own training: one user to start, but with real accounts and per-user
data from day one so more people can join later without a rewrite.

Each milestone ends with a check you can actually run. Tick items off as they
land, and keep this file short: when a milestone is done, collapse it to one
line under "Done".

**Who does what**

- 🙋 **Connor**: needs your accounts, your money, your phone, or your call.
- 🤖 **Thread**: an agent thread can do it on its own. Each 🤖 item is roughly
  one thread.

Sources: the Topset design canvas (Repo, Data & MCP contracts, Onboarding,
Progress reports pages) and the Foundations doc. Where this file and the canvas
disagree on what is decided, the canvas wins; update this file.

## Done

- Design: screens, onboarding, settings, MCP contracts, voice, progress
  reports (canvas).
- `packages/training`: e1RM, volume, readiness, progression, with shared JSON
  fixtures (136 tests). Dumbbell tonnage counts one hand, as logged (settled
  3 Dec).
- `packages/catalog`: the 332-exercise seed catalog, regenerated and checked by
  `verify`.
- Monorepo: pnpm workspaces, Turborepo, `pnpm verify`, Node 24 via `.nvmrc`.
- Formatting: oxfmt for TypeScript, JSON and Markdown, inside `pnpm verify`.

## Decisions waiting on Connor

These block nothing today, but each one changes what a later thread builds.

- [ ] 🙋 **Progress reports: the three calls on the orange note** (canvas,
      Progress reports page). Until these are confirmed, the report tools stay
      out of the API.
  - Reports send no notification of their own; they wait on Home.
  - Topset never starts a check-in; you run the prompt in Claude or schedule
    it there.
  - Every finished week shows its numbers and charts even with no AI.
- [ ] 🙋 **Onboarding: are goal and experience the only required answers?**
      Everything else (schedule, gym, progression, Health, notifications, AI,
      import, first program) is skippable today.
- [ ] 🙋 **API hosting: Fly.io or Railway.** Foundations lists both. Needed
      before milestone 2 deploys.
- [ ] 🙋 **The MCP address.** The design uses `mcp.topset.app/v1`. Buy the
      domain you want, or pick another.

## Milestone 1: Repo foundations

Make the repo safe for agents to work in before the apps arrive.

- [ ] 🙋 **Put the repo on GitHub.** Create the private `topset` repo and push
      `main` (or [connect GitHub](https://claude.ai/connect-github) so a thread
      can). Everything with CI waits on this.
- [ ] 🤖 **CI, Linux job.** GitHub Actions running `pnpm verify` on every PR.
      The macOS job comes in milestone 3, when there is Swift to build.
- [ ] 🤖 **`rfc/`.** Port the seven patternbook RFCs (0001 to 0007) for Swift
      and TypeScript, add 0008 Instant and 0009 Monorepo and codegen, and
      `rfc/AGENTS.md`. Short RFCs for the decided Supabase and Supabase Auth
      choices.
- [ ] 🤖 **Agent tooling.**
  - `.claude/settings.json` hooks: check each edited file, run `verify`
    before stopping, block hand edits to generated files.
  - `pnpm check <file>`: lint, types and related tests for one file.
  - `pnpm check:agents`: guides under 150 lines, no dead paths or commands,
    no shouting, `CLAUDE.md` only imports `AGENTS.md`. Runs inside `verify`.
  - `.mcp.json` with XcodeBuildMCP now, and the local Topset MCP server once
    it exists.
- [ ] 🤖 **Oxlint** with every rule named at error, and the strict TypeScript
      flags from RFC 0003 (`noUncheckedIndexedAccess`,
      `exactOptionalPropertyTypes`) across packages.
- [ ] 🤖 **Structure check** (`scripts/`): every kind of file in its one home,
      imports only point down a layer.

## Milestone 2: Contracts, API and MCP server

No app yet. **Done when Claude, connected to the deployed server, writes a
12-week program for Connor and reads it back.**

- [ ] 🤖 **`packages/schema`.** Zod schemas for every entity on the Data & MCP
      contracts page, typed ids, and `pnpm gen` / `pnpm gen:check` emitting
      `openapi.json` and the MCP tool input and output JSON Schemas. Swift
      outputs are added in milestone 3.
- [ ] 🙋 **Install Docker** on the Mac for local Postgres.
- [ ] 🙋 **Create the Supabase project** and share the keys with the API's
      environment (never in the repo).
- [ ] 🤖 **`apps/api` skeleton.** Hono, Drizzle and migrations, Postgres 17 in
      Docker, `pnpm dev`, `pnpm db:reset --seed week3`, logs as JSON. Layers:
      `http/` and `mcp/` call `services/`, only services touch `db/`.
- [ ] 🤖 **Multi-user from day one.** Every table keyed by user, every service
      call scoped to the signed-in user, and a test that one user can never read
      or write another's data.
- [ ] 🤖 **Auth spike, early.** Supabase Auth as the OAuth 2.1 server (PKCE,
      scopes, rotating refresh). Prove sign-in works from both Claude and
      ChatGPT custom connectors before building the rest. WorkOS AuthKit is the
      fallback if it does not.
  - [ ] 🙋 Run the connector sign-in yourself in Claude and ChatGPT; it needs
        your accounts.
- [ ] 🤖 **The 16 MCP tools**, prompts and resources from the canvas, on the
      shared service layer: proposals, change log with undo, reasons and
      idempotency keys on every write, rate limits per connection.
- [ ] 🤖 **Tool sweep and contract tests.** Every tool and route called over
      real HTTP against seeded Postgres, output parsed with its schema, refused
      without its scope, inside its latency budget.
- [ ] 🤖 **Progress report additions** (after your review above):
      `save_report`, `list_reports`, `series` on `get_training_summary`, the
      `block_review` note kind, and the `ui://topset/report` MCP App template.
      Test the template in Claude and ChatGPT alongside the sign-in spike.
- [ ] 🤖 **Deploy** the API to the chosen host with a public HTTPS address,
      deploy on merge to `main`, and a scheduled probe that connects as a test
      athlete.
  - [ ] 🙋 Create the hosting account and point the domain at it.

## Milestone 3: iPhone app v0

Today, logging, rest timer, history, programs, and offline sync. **Done when
Connor logs a real workout on his phone and Claude sees it.**

- [ ] 🙋 **Xcode 26 on the Mac**, and your iPhone set up for development. A free
      Apple ID is enough for your own phone (re-sign weekly).
- [ ] 🤖 **`apps/ios` shell.** Thin Xcode project, `Packages/TopsetKit` with a
      target per layer and feature, Swift 6 strict concurrency, warnings as
      errors, the `Screen` enum, deep links.
- [ ] 🤖 **Swift formatting and lint.** swift-format (or SwiftFormat; decide in
      an RFC) and SwiftLint with opt-in rules named one by one, wired into
      `pnpm verify` and the edit hook. Any other language that joins the repo
      gets its formatter in `verify` the same way.
- [ ] 🤖 **Swift codegen.** `pnpm gen` also emits the Swift API client
      (swift-openapi-generator), SwiftData models from the Zod schemas, and
      `Tokens.swift` from a new `packages/tokens`.
- [ ] 🤖 **Swift port of the training math**, run against the same JSON
      fixtures as TypeScript.
- [ ] 🤖 **CI, macOS job.** Runs when iOS, schema, tokens or training change:
      build, Swift tests, screen sweep, screenshots on the PR.
- [ ] 🤖 **Sign in with Apple** and the required onboarding answers.
- [ ] 🤖 **Logging**: one-tap set, steppers, RPE strip, rest timer, resume after
      the app is killed, haptics. Held to the log-a-set budget (50 ms).
- [ ] 🤖 **Home, History, Exercise, Programs**, and reviewing an AI proposal
      (Accept, Edit, Reject, Undo).
- [ ] 🤖 **Offline sync**: local writes first, an outbox to the API, no
      spinners in features.
- [ ] 🤖 **Screen sweep and perf tests** (`pnpm ios:sweep`, `pnpm ios:perf`,
      `perf-budgets.json`).
- [ ] 🙋 **Install on your phone and train with it.** Feel, haptics and speed
      only your phone can judge.

## Milestone 4: Health, Live Activity, widgets

**Done when readiness shows on Home from your Watch's HRV and sleep.**

- [ ] 🤖 HealthKit read (HRV, resting HR, sleep, bodyweight) pushed to the API,
      and strength sessions written back to Health.
- [ ] 🤖 Rest timer Live Activity (Lock Screen and Dynamic Island).
- [ ] 🤖 Home Screen, Lock Screen and StandBy widgets.
- [ ] 🤖 The rest of onboarding (Health and notification primers, connect your
      AI, first program) and Settings.
- [ ] 🙋 Check readiness and the Live Activity on your phone and Watch; neither
      works in the Simulator.

## Milestone 5: Reports, import, export, TestFlight

The app Connor relies on week to week.

- [ ] 🤖 Progress reports in the app: Week reports from synced stats, check-in
      and block review cards on Home, Program › Reports.
- [ ] 🤖 Import from Strong, Hevy and CSV, with undo.
- [ ] 🤖 Export everything as JSON plus a CSV of sets.
- [ ] 🤖 Weekly summary notification (off by default).
- [ ] 🙋 **Apple Developer account** ($99 a year), needed for TestFlight.
- [ ] 🤖 Tagged releases build and upload to TestFlight from CI.

## Later

- Whoop (server OAuth and webhooks), then Oura, Garmin, Strava.
- Apple Watch app for logging sets.
- More AI clients (Gemini, Cursor) with per-app setup steps served from the
  API.
- Opening to other people: privacy policy, public sign-up, and billing. Not
  needed while it is just Connor.
