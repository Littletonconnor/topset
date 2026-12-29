<div align="center">

<img src=".github/assets/icon.png" width="88" alt="Topset's app icon: three stacked bars, the top one blue." />

# Topset

**Log the set. Know what's next.**

A strength-training log for iPhone that works out your next workout from your last one,<br />and lets your own AI read your training and draft programs.

[What it does](#what-it-does) · [How it fits together](#how-it-fits-together) · [Getting started](#getting-started) · [Development](#development) · [Help](https://mcp.gettopset.app/support)

<br />

<img src=".github/assets/app-today.png" width="24%" alt="The Today tab: this week's days, today's five lifts with their weights, and a Start button." />
<img src=".github/assets/app-workout.png" width="24%" alt="A workout under way: back squat sets with weight, reps and RPE, the plates to load, and a rest timer naming the next set." />
<img src=".github/assets/app-lift.png" width="24%" alt="Bench press over a year: a dot for every workout, up 60 lb, with next time's weight and reps below." />
<img src=".github/assets/app-draft.png" width="24%" alt="A five-day strength program drafted by Claude, with buttons to accept it, reject it or edit it first." />

</div>

Topset records each set as a weight, a number of reps and an effort rating, then sets the weight and reps for next time. Programs, progression, charts and records are complete on their own, with no AI connected.

Lifters who already use Claude, ChatGPT or another AI app can connect it. Topset runs a server for the [Model Context Protocol](https://modelcontextprotocol.io) (MCP), the open standard AI apps use to reach outside tools. The AI reads the training log and drafts programs; the lifter accepts, edits or rejects each draft in the app. Topset never runs a model of its own.

> [!NOTE]
> Topset is in active development and is not on the App Store yet.

## What it does

- **Logs a set in one tap.** Every set is written to the phone first, so logging works with no signal and syncs later.
- **Decides what comes next.** Each lift moves up, holds or drops by fixed rules, with a one-line reason. The rules are in [Training formulas](packages/training/FORMULAS.md).
- **Finds a program.** Answer a few questions to get a ready-made one, build your own, or have your AI draft it.
- **Fits the gym.** Suggested weights are ones your bar, plates, dumbbells and machines can make, in pounds or kilograms.
- **Shows progress.** Every lift, record and body weight over time, and how each week of a program went.
- **Tracks cardio.** Runs, walks, rides and classes, with distance, mile time and heart rate.
- **Brings in friends.** Share a program, start a challenge or compare records on a leaderboard.
- **Works across the iPhone and Apple Watch.** Live Activities, widgets, Siri, Control Center and Apple Health.
- **Opens the log to your AI.** The lifter chooses what each connection may read and write, and every change an AI makes is attributed and can be undone.
- **Keeps your data yours.** Import workouts from another app, and export everything as CSV or JSON.

<div align="center">

<img src=".github/assets/app-train.png" width="24%" alt="The Train tab: a strength program in week 5 of 8, drawn as plates stacked for each week, with cardio below." />
<img src=".github/assets/app-summary.png" width="24%" alt="A finished workout: four of four this week, a new best on bench press, and next time's weight." />
<img src=".github/assets/app-history.png" width="24%" alt="The History tab: each lift's weight and how much it has gone up since October." />
<img src=".github/assets/app-cardio.png" width="24%" alt="A year of cardio: 94 hours, with charts for steps and mile time." />

<sub>The training shown is made up.</sub>

</div>

## How it fits together

```mermaid
flowchart LR
  App["iPhone app<br/>apps/ios"] -- "REST, syncs in the background" --> API
  AI["The lifter's AI app"] -- "MCP" --> API
  Site["Website<br/>apps/marketing"] -- "emails for release day" --> API
  API["API and MCP server<br/>apps/api"] --> DB[("Postgres")]
  Shared["Shared packages<br/>schema, training, catalog, tokens"] -. "imported" .-> API
  Shared -. "generated, ported or bundled" .-> App
```

The app and the server never define the same thing twice. Data shapes are written once in `packages/schema`, and the Swift types are generated from them. The training math is written in TypeScript and ported to Swift, and both versions run the same test cases, so a lifter offline and an AI online get the same numbers.

| Folder                                   | What it is                                                              | Built with                  |
| ---------------------------------------- | ----------------------------------------------------------------------- | --------------------------- |
| [`apps/ios`](apps/ios)                   | The iPhone and Apple Watch apps, widgets, share sheet                   | Swift, SwiftUI, SwiftData   |
| [`apps/api`](apps/api)                   | The REST API the app syncs with and the MCP server AI apps connect to   | TypeScript, Hono, Drizzle   |
| [`apps/marketing`](apps/marketing)       | gettopset.app, the page that says what Topset is                        | TypeScript, Next.js         |
| [`packages/schema`](packages/schema)     | The contract: every entity, route and MCP tool                          | TypeScript, Zod             |
| [`packages/training`](packages/training) | The training math: estimated max, volume, readiness, progression        | TypeScript, no dependencies |
| [`packages/catalog`](packages/catalog)   | 1,807 exercises, how to do each one, gym equipment, ready-made programs | JSON, generated by Python   |
| [`packages/tokens`](packages/tokens)     | Design tokens: colors, spacing, sizes and motion                        | JSON, into Swift and CSS    |
| [`scripts`](scripts)                     | The repository's checks, code generators and custom lint rules          | TypeScript                  |
| [`rfc`](rfc)                             | The decisions that shaped the repository, with the research behind them | Markdown                    |

## Getting started

### Requirements

- Node 24 (the version in [`.nvmrc`](.nvmrc)), with Corepack for pnpm
- Docker, for the local Postgres and, on Linux, the Swift tools
- Python 3, for the exercise catalog
- A Mac with Xcode, only to build and run the iPhone app

### Run the server

```sh
git clone https://github.com/Littletonconnor/topset.git
cd topset
corepack enable
pnpm install
pnpm db:reset --seed week3   # start Postgres and load a lifter three weeks into a program
pnpm dev                     # serve on http://localhost:8787
```

`db:reset` prints a development token. With the server running, use it in a second terminal:

```sh
curl http://localhost:8787/v1/me -H "Authorization: Bearer <token>"
```

The [API README](apps/api) covers the environment, sign-in and calling the MCP tools.

### Run the app

On a Mac with Xcode:

```sh
pnpm ios:run --seed week3
```

This builds the app and opens it in the iPhone Simulator with sample training. It needs no account and no server. The [iOS README](apps/ios) lists the other sample lifters.

### Run the website

```sh
pnpm dev:site                # serve on http://localhost:3100
```

## Development

| Command             | What it does                                                            |
| ------------------- | ----------------------------------------------------------------------- |
| `pnpm check <file>` | Format, lint, types and related tests for one file. Run it as you edit. |
| `pnpm verify`       | Every check in the repository. Run it before each push.                 |
| `pnpm gen`          | Rewrite the generated files after changing the schema or the tokens.    |
| `pnpm format`       | Format all TypeScript, CSS, JSON, Markdown and Swift.                   |

API tests need the local Postgres from `pnpm db:reset`. Linux compiles and tests the iPhone app against stand-ins for Apple's frameworks. The steps that need Xcode print a skip line there, and macOS CI runs them.

`pnpm install` turns on a pre-push hook that refuses any commit `pnpm verify` has not passed on.

## Contributing

Report a bug or ask a question in [GitHub issues](https://github.com/Littletonconnor/topset/issues). For help with the app itself, see [Topset Help](https://mcp.gettopset.app/support).

A pull request needs a passing `pnpm verify`, and follows [the template](.github/pull_request_template.md). The conventions for each folder are in the nearest `AGENTS.md`, starting with [the root one](AGENTS.md). Coding agents read the same files.

## License

No license has been granted. The source is public to read, and all rights are reserved.
