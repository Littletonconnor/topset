# Topset

An iPhone strength-training log (SwiftUI) with a TypeScript API and MCP server, so people's own AIs can
read their training and propose programs, and the website that says so. One repo holds it all. The nearest
`AGENTS.md` to the file you edit has the rules for that folder; this one has what every task needs.

## Commands

Run from the repo root. Node comes from `.nvmrc` and pnpm from
`packageManager` (`corepack enable` once), then `pnpm install`.

- `pnpm check <file>`: after each edit. Format, lint, types and the tests
  related to that file, in the package that owns it.
- `pnpm verify`: before you finish and before every push. Format check,
  `pnpm check:repo`, then every package's typecheck, lint, generated-file
  check and tests, then `pnpm check:tests`. Every step runs even after a
  failure, and the summary lists each one. Commit `scripts/ratchets.json`
  when verify changes it.
- `pnpm gen`: after changing a Zod schema, a route in
  `packages/schema/src/routes.ts` or `packages/tokens/tokens.json`. Rewrites
  the generated files, the Swift API types, client and tokens included.
- `pnpm format`: oxfmt and swift-format over the whole repo (120 columns).
- `pnpm lint:swift` and `pnpm swift:test`: SwiftLint, and the whole app compiled
  and tested on Linux with stand-ins for Apple's frameworks, every screen opened and tapped (`apps/ios/StandIns/README.md`). Both use the `swift` Docker
  image named by `.swift-version`; `verify` runs them.
- `pnpm db:reset --seed week3` and `pnpm dev`: local Postgres in Docker and
  the API on port 8787. API tests need that Postgres running.
- `pnpm new:tool <name>`, `pnpm new:entity <Name> <prefix>`,
  `pnpm new:migration <slug>`, `pnpm new:feature <Name>`:
  start new code from these, never by copying a file. Each prints what to do
  next. `pnpm promote <path> <Target>` moves a Swift file and its test to the
  target a second user needs it in.
- `SIM_LIFTERS=100 SIM_SEED=<n> pnpm --filter @topset/training exec vitest run test/simulation.test.ts`:
  simulated lifters through a year of training. Verify runs 20 on a fixed
  seed; CI runs 20 on a seed from each commit, which a failing test names.
  Replay it with that seed.
- `pnpm check:repo`: file placement, layer imports, disable comments, pinned
  versions, shared fixtures, perf budgets, Railway's watch paths, the
  lint-override ratchet and these instruction files. `pnpm check:agents` runs only the last.
- `pnpm ios:test` and `pnpm ios:build`: need a Mac with Xcode. Elsewhere they
  print a skip line. `pnpm ios:run --seed week3` opens the app in the
  Simulator with a lifter three weeks in (other seeds in `DemoSeed.swift`); `pnpm ios:logs` streams its log.
  `pnpm ios:journey` taps a new lifter's first day through with no AI and checks Today's Start is in view.
  `pnpm ios:sweep` opens every screen with Apple's accessibility audit and
  `pnpm ios:perf` measures the iPhone budgets (`TopsetUITests`).
  `.mcp.json` gives agents MobileBuildMCP to drive the Simulator.

## Done

A change is finished when `pnpm verify` passes from the repo root with no
errors and no warnings. A push needs a passing `pnpm verify` on exactly the
content pushed: the pre-push hook that `pnpm install` turns on refuses
anything else, so edit nothing (not even `pnpm format`) between verify and
the push. Never pass `--no-verify` to git. Linux compiles and tests all the Swift; how a screen looks and what
Apple's frameworks do is proven only on a Mac or in macOS CI, so say so when a change rests on it. Main never
fails: only `.github/workflows/land.yml` moves it, to a commit that passed every Linux check and the Mac build.
Never merge by hand. Fix the Claude review's findings, then add the `land` label. A change that fails loses the
label and gets a comment with the run: fix it and label it again (RFC 0001).

## Layout

- `packages/training/`: the training math (e1RM, volume, readiness,
  progression), with JSON fixtures the Swift port also runs.
- `packages/schema/`: the Zod contract for every entity and MCP tool.
- `packages/catalog/`: the 1,807-exercise seed catalog.
- `apps/ios/`: the iPhone app. All code is in
  `apps/ios/Packages/TopsetKit/`, one Swift target per layer and feature.
- `apps/api/`: the Hono API and MCP server, with http and mcp folders over
  services over db. Oxlint enforces that order. Needs Docker for Postgres.
- `apps/marketing/`: gettopset.app and its program and lift pages, in Next.js, built to plain files. `pnpm dev:site` serves it on port 3100.
- `scripts/`: the repo checks behind `pnpm check`, `check:repo` and
  `check:agents`.
- `.railway/railway.ts`: the Railway services that host the API and the website.
- `rfc/`: how this repo is built and how the app should feel.
- The roadmap is a board, [Topset roadmap](https://claude.ai/artifact/ChVCc2cdRVYKwta3T8hLPG), never a file here: one card
  for each piece of work, built once Connor says Build. Tick its checks and move the card as you go.

`scripts/src/placement.ts` names the one home for each kind of file and
`scripts/src/layers.ts` the imports each layer may make; `pnpm verify` fails on
anything else (RFC 0002).

## Rules

- Every pull request description opens with `## What this changes`: in plain
  words, what can be done now that could not before, and what Connor has to
  do. The Claude review flags one without it; `.github/pull_request_template.md` has the
  rest.
- When a test fails, fix the code. Change a test only when the intended
  behaviour changed, and say so in the commit, because a test edited to pass
  hides the bug it found.
- Generated files are rewritten on the next generate, so edit their source:
  `packages/catalog/exercises.json` and `exercises.csv` come from
  `packages/catalog/build.py`; `packages/schema/openapi.json` and
  `mcp-tools.json` come from `pnpm gen`.
- A fix for a build that failed brings the check that would have caught it on Linux, in the same change.
- A lint finding is fixed in the code. Disable comments fail `check:repo`; a
  real exception is a named override with its reason in `oxlint.config.ts`.
  Many findings fix themselves: `pnpm exec oxlint -c oxlint.config.ts --fix <file>`.
- TypeScript files are named in camelCase after what they export, never
  `utils` or `helpers`. Topset's own lint rules live in `scripts/src/lint/`,
  one file and one test per rule (RFC 0004).
- Loads are stored and sent in pounds and shown in the lifter's unit, pounds or kilograms: format them
  with the one load formatter, never a hard-coded `lb` or `kg`. Write sets as `load × reps @ RPE`, the
  effort through `EffortScale`: a first-year lifter reads reps left. Copy a lifter reads says what helps
  them do next, never what Topset lacks; the voice is in `rfc/0020-voice-and-tone.md` and `apps/ios/AGENTS.md`.
- New code ships with its logs and error reports, never backfilled: the API
  logs through `apps/api/src/log.ts`, the app through `Diagnostics`, and both reach
  Sentry. Messages are fixed phrases; fields are counts, durations, statuses
  and code-defined names, never ids, emails, tokens, names, loads, reps or
  RPE. Lint and `check:repo` fail on a swallowed error or a field that names
  the lifter's data (RFC 0015, parts 4 and 7).
- Start new code inside the package that uses it. Move it to a shared
  package only when a second package needs it.
- Import from the file that defines a name; packages have no index files.
- A language in the repo has its formatter and linter in `verify`, every
  rule an error. A new language brings both in the same change.
- A new dependency passes the test in `rfc/0010-third-party-services.md`, part 11. Write an RFC
  only when Connor asks; a change that goes against one edits it in the same change.

## Works without AI

Topset works just as well for a lifter who never connects an AI (RFC 0001).
Every screen, state and feature is complete without one: progression falls
back to rules, Topset computes every number, and AI only adds to what is
already there. Design and test the no-AI state of every screen first; an AI
section that has nothing to show takes no space.

Topset has no AI costs of its own. It never runs or calls a model; the lifter's own AI reaches
Topset over MCP. `pnpm check:repo` fails on a model SDK, a provider's API or Apple's on-device model.

## Instant

Every tap must feel immediate (RFC 0008). A tap writes to the phone's own
database and the screen updates from that write; only the `Store` target
reaches the network, and features show no spinners. Budgets:

- Tap to visible change: next frame, main-thread work at most 8 ms.
- Log a set: at most 50 ms. Resume a workout: at most 150 ms.
- Cold launch: first frame within 400 ms; usable Home within 600 ms.
- Scrolling: hitch time at most 5 ms per second. No hangs of 250 ms or more.
- Server: sync push p95 at most 150 ms, MCP reads 300 ms, MCP writes 500 ms.
  The training math keeps its own in `packages/training/test/perf.test.ts`.

## Quiet and native

The screen says one thing first and looks like part of the iPhone (RFC 0026).
Titles bold, labels in sentence case, heavy only for the one big number; every
icon an SF Symbol, its only pictures the lifter, the weight and the land, each drawn from the lifter's data; one
card or list row around a group, never a tile inside it. SwiftLint fails on each.
