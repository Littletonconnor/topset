# Topset for iPhone

The Topset app: a native SwiftUI workout log that keeps everything on the phone and syncs in the background.

A tap writes to the on-device database and the screen updates from that write, so logging a set never waits for the network. The app is complete with no account connected to an AI. It targets iOS 26 and later, on iPhone only.

## Quick start

You need a Mac with the Xcode version in [`.xcode-version`](../../.xcode-version). From the repository root:

```sh
pnpm install
pnpm ios:run --seed week3
```

This builds the app and opens it in the iPhone Simulator with a sample lifter. It needs no account, server or Apple developer membership. To work in Xcode, open `apps/ios/Topset.xcworkspace`.

Leave out `--seed` to start from Welcome, or choose another lifter:

| Seed             | The lifter                                               |
| ---------------- | -------------------------------------------------------- |
| `week3`          | Three weeks into a program, with an AI's draft to review |
| `just-signed-up` | A new account, nothing answered or logged                |
| `first-day`      | A program that starts today, nothing logged              |
| `mid-workout`    | A workout in progress                                    |
| `every-kind`     | A workout holding every kind of lift, nothing logged     |
| `kilograms`      | `week3`, read in kilograms                               |
| `layoff`         | Back after five weeks away                               |
| `no-program`     | Three weeks logged without a program or an AI            |
| `year`           | A year of training                                       |
| `runner`         | Lifting, with 12 weeks of runs, walks and spin classes   |
| `friends`        | `week3`, with friends and races                          |

The full list is in [`DemoSeed.swift`](Packages/TopsetKit/Sources/Store/DemoSeed.swift).

## How it is organized

The Xcode project is a thin shell. All app code is in one local Swift package, `Packages/TopsetKit`, split into a target per layer and per feature.

| Folder                | What it holds                                                   |
| --------------------- | --------------------------------------------------------------- |
| `Topset/`             | The app's entry point, assets, entitlements and Siri phrases    |
| `TopsetWidgets/`      | The extension for widgets, Control Center and the Live Activity |
| `TopsetShare/`        | The share extension that receives another app's workout export  |
| `TopsetUITests/`      | UI tests: journeys, accessibility audits and speed budgets      |
| `Packages/TopsetKit/` | Everything else                                                 |
| `scripts/`            | The build, test, screenshot and TestFlight scripts              |

### Targets in TopsetKit

A target may import only from the layers below it. The repository's checks enforce this.

| Layer      | Targets                                                                                    | Role                                                                   |
| ---------- | ------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------- |
| App        | `AppFeature`                                                                               | Tabs and navigation. The only target that knows every feature.         |
| Features   | `Home`, `Logging`, `Programs`, `Proposals`, `History`, `Friends`, `Settings`, `Onboarding` | One target per area of the app. Features never import each other.      |
| System     | `Health`, `Widgets`, `Activities`                                                          | Apple Health, widgets and controls, and what the app shares with them. |
| Data       | `Store`                                                                                    | The SwiftData database, every write a screen makes, and sync.          |
| Design     | `DesignSystem`                                                                             | Design tokens, shared components and the exercise drawings.            |
| Foundation | `Training`, `Contracts`, `APIClient`, `HistoryFiles`                                       | Training math, server types, the HTTP client, other apps' exports.     |

Only `Store` may import `APIClient`, so no screen can wait on a request.

The foundation targets use no Apple-only frameworks, so they run on Linux exactly as they do on a phone. `Training` is a port of [`packages/training`](../../packages/training) and runs the same fixtures.

### Generated code

Files in a `Generated` folder are written by `pnpm gen`. Edit their source and run it again:

| Generated                                           | Source                                     |
| --------------------------------------------------- | ------------------------------------------ |
| API types and client in `Contracts` and `APIClient` | [`packages/schema`](../../packages/schema) |
| Database models in `Store`                          | [`packages/schema`](../../packages/schema) |
| Colors, sizes and motion in `DesignSystem`          | [`packages/tokens`](../../packages/tokens) |

The exercise catalog is bundled straight from [`packages/catalog`](../../packages/catalog) through symbolic links.

## Commands

Run these from the repository root. Those marked Mac print a skip line on other machines.

| Command            | Runs on    | What it does                                                                |
| ------------------ | ---------- | --------------------------------------------------------------------------- |
| `pnpm ios:run`     | Mac        | Build the app and open it in the Simulator                                  |
| `pnpm ios:logs`    | Mac        | Stream the app's log from the Simulator                                     |
| `pnpm ios:build`   | Mac        | Build the app                                                               |
| `pnpm ios:test`    | Mac        | Build the app and run every TopsetKit test                                  |
| `pnpm ios:journey` | Mac        | Tap through a new lifter's first day                                        |
| `pnpm ios:sweep`   | Mac        | Open every screen with Apple's accessibility audit                          |
| `pnpm ios:perf`    | Mac        | Measure the speed budgets in [`perf-budgets.json`](../../perf-budgets.json) |
| `pnpm lint:swift`  | Mac, Linux | SwiftLint                                                                   |
| `pnpm swift:test`  | Linux      | Compile and test the whole app in Docker                                    |

On Linux, [stand-ins for Apple's frameworks](StandIns/README.md) let the real compiler check every target and run most tests. How a screen looks, and what Apple's frameworks do, is proven only on a Mac or by the iOS workflow in CI.

## Releases

TestFlight uploads start on their own when main's app has changed ([`testflight-auto.yml`](../../.github/workflows/testflight-auto.yml)), one for several merges close together. One can also be started by hand, from the TestFlight workflow, by a label on a pull request or by a version tag. [`testflight.yml`](../../.github/workflows/testflight.yml) describes each way and the secrets it needs.

The conventions for changing this code are in [`AGENTS.md`](AGENTS.md).
