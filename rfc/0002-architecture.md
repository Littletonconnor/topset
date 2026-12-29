# RFC 0002: Architecture

Status: Accepted (11 Dec 2026).

## Summary

When an agent adds a file, it decides where the file goes by looking at what is already there and copying the nearest example. If the repository has no rules for where code lives and what may import what, every one of those decisions is a fresh guess, and the guesses drift further apart with each change. This repository has two languages and two build systems, so it has twice as many places for that drift to start.

This RFC gives every kind of module one home and fixes the direction imports may point, on both sides. On the iPhone side, every layer and every feature is its own Swift module, so the compiler itself rejects an import that points the wrong way. On the API side, the same rule is enforced by lint. Code starts inside the one feature or folder that uses it and moves down a layer only when a second one needs it. Names say what a module is. Each rule is enforced by the compiler, lint or a structural check, because a rule that lives only in prose is not followed [[3]](#sources) [[11]](#sources).

## Problem

Architecture here means two things: where each piece of code lives, and which code is allowed to import which. Architecture erodes when the actual structure drifts from the intended one, through many small changes that each look reasonable, and the drift is usually noticed only through symptoms [[2]](#sources). Agents speed it up because they replicate whatever patterns already exist [[3]](#sources).

### Code without a fixed home

When there is no rule for where a kind of module goes, the same kind of module ends up in several places. A helper that cannot be found gets written again, and the two copies diverge. An agent places a new file next to whatever it read last, so one misplaced file becomes the pattern. A reader who cannot predict where something lives cannot tell from its location what it may depend on.

### Imports that can point anywhere

A module hides a design decision from the rest of the system, so that when the decision changes, only that module changes [[1]](#sources). That only works if dependencies point one way. In this product the most damaging wrong-way dependency is specific: a screen that talks to the network directly. That screen then waits on the network, and the product's core promise, that every tap is immediate ([RFC 0008](0008-instant.md)), is broken by one import.

### The Xcode project file

An iPhone app is described by an Xcode project, a generated-looking file (`project.pbxproj`) that lists every source file by a random identifier. Agents and people both edit it poorly: changes to it are hard to review and conflict easily. A Swift package is the alternative: its manifest, `Package.swift`, is ordinary Swift code that lists modules and their dependencies, can be read in review, and builds with the `swift` command on Linux as well as on a Mac [[5]](#sources). Apple recommends local packages for organising an app's code into modules [[5]](#sources).

### Shared code created too early, or too late

Code placed in a shared layer before a second user exists is a guess about reuse, and it moves the code away from the one place that explains it. Code left inside one feature after a second feature starts using it becomes a hidden dependency between features. Keeping code as close as possible to where it is used, and moving it only when that changes, keeps both mistakes visible [[10]](#sources).

### Files too large to read

An agent edits more accurately when it sees about 100 lines at a time than when it sees a whole file (18.0% against 12.7% of tasks solved in one controlled study), and seeing too little also hurts [[12]](#sources). A file that does several things is harder for both agents and people to change safely.

## Goals

1. **Imports only point down.** On iOS, a target can only import targets below it, and the structure check fails if `Package.swift` declares any other edge. On the API, any import that breaks the direction in part 1 fails `oxlint`. Zero violations on a clean checkout.
2. **Only the store reaches the network.** Exactly one Swift target, `Store`, depends on `APIClient`. Checked by the structure check.
3. **Every file has exactly one valid location.** Given what a file is and who uses it, the rules in this RFC name one folder. A structural check fails on any source file outside an allowed path.
4. **Features never depend on each other.** No feature target lists another feature target as a dependency.
5. **The Xcode project stays thin.** All app code outside the entry points lives in the `TopsetKit` package. Adding a source file never edits `project.pbxproj`.
6. **Files stay small enough to read whole.** No source file passes 200 lines and no function passes 60, outside generated and named data files. Enforced by SwiftLint and Oxlint at zero violations.
7. **Every test has one home.** Checked by the structural check.
8. **New modules start in the right place.** Every new feature, MCP tool, entity and migration is created by a generator command.

## Proposal

The parts are ordered by how much each prevents. The layers come first because they stop the most damaging drift, and on iOS the compiler enforces them. Fixed homes come next, then colocation and promotion, names, tests, generators and enforcement.

### 1. Layers and import direction

![Two layer stacks. iOS: entry points, then AppFeature, then feature targets, then Store, then DesignSystem, Training, APIClient and Activities, then Contracts. API: http and mcp, then services, then db, then config, then the shared packages. Imports only point down.](assets/0002-layers.svg)

A layer is a group of modules with one role. Code may import from layers below it and never from layers above, so a lower layer can be understood and changed without reading anything above it [[1]](#sources) [[6]](#sources).

#### iOS: one Swift target per layer and feature

A Swift **package** is a unit of code described by `Package.swift`, much like a workspace package with a `package.json`. A package contains **targets**, and each target is compiled into a **module**. A module is Swift's unit of import: `import Store` makes the public names of the `Store` module visible, and a target can only import modules that its entry in `Package.swift` lists as dependencies. That makes the layer rule a compile error instead of a lint rule, which is the strongest enforcement available [[5]](#sources).

From the bottom up:

- **`Contracts`**: the API's data types, typed ids such as `SessionID`, and enums, all generated from the Zod schemas ([RFC 0009](0009-monorepo-and-codegen.md)). Imports only Foundation, Apple's standard library of basic types, so it builds on Linux.
- **`Training`**: e1RM, volume, readiness and progression, ported from `packages/training`. Imports `Contracts` and Foundation. Builds on Linux.
- **`DesignSystem`**: generated design tokens and the shared SwiftUI components (buttons, set rows, cards). Imports nothing else in the package.
- **`APIClient`**: the generated HTTP client. Imports `Contracts`.
- **`HistoryFiles`**: the reader of other apps' workout exports, which `Store`, the features that show an import and the share extension use. Imports `Training`.
- **`Store`**: the on-device database (SwiftData models, generated), the queries screens read, the outbox of changes waiting to be sent, and sync. The only target that imports `APIClient`. Imports `Contracts`, `Training`, `APIClient` and `HistoryFiles`.
- **`Activities`**: the Live Activity's data, shared between the app and its widget extension, which are separate programs on the phone. Imports `Contracts`.
- **Feature targets** (`Home`, `Logging`, `Programs`, `History`, `Proposals`, `Settings`, `Onboarding`, `Friends`): screens and their state. May import `Store`, `DesignSystem`, `Training`, `Contracts`, `Activities` and `HistoryFiles`. Never another feature. A feature that needs to open another feature's screen emits a navigation value, and `AppFeature` decides what it opens.
- **`Health`** and **`Widgets`**: Apple Health reads and writes, imported only by `AppFeature`; and the widget and Live Activity views, imported only by the widget extension. `Health` imports `Store`, `Training` and `Contracts`; `Widgets` imports `Activities`, `DesignSystem` and `Contracts`.
- **`WatchSync`** and **`Watch`**: the copy of the workout and the commands the phone and the Watch exchange; and the Watch app's screens, imported only by the Watch app. `WatchSync` imports `Training` and `Contracts`, and `AppFeature` and `Logging` import it to apply the Watch's commands; `Watch` imports `WatchSync` and `Training`. The complication is `WatchFace`, which imports nothing.
- **`AppFeature`**: tabs, navigation, deep links and the list of every screen. Imports the features and `Health`.
- **Entry points**: the app target and the widget extension in the Xcode project. They contain only the `@main` type and assets, and import `AppFeature` or the targets a widget needs.

`Contracts` and `Training` are kept free of Apple-only frameworks on purpose: a cloud agent on Linux tests them as they run on a phone, while the other targets compile there against stand-ins for Apple's frameworks (`apps/ios/StandIns`). The more logic lives here, the more of a Swift change is fully proven without a Mac.

#### API: folders under `apps/api/src`

TypeScript has no module boundary the compiler enforces, so the API's layers are folders, and lint enforces the direction:

- **`http/`** and **`mcp/`**: REST routes and MCP tools. Thin: parse the input, call a service, shape the output. Neither imports the other.
- **`services/`**: the one service layer (programs, proposals, sessions, sync, stats, scopes). Because routes and tools both call it, an AI client and the app can never disagree about what a program is.
- **`db/`**: tables and queries. Only `services/` may import it.
- **`config/`**: the parsed environment. Imports nothing in `src`.
- **Shared packages**: `@topset/schema`, `@topset/training` and `@topset/catalog`, which may be imported by any layer.

### 2. One home for each kind of file

```
apps/
  ios/
    Topset.xcodeproj         App, widget extension and UI test targets only
    Topset/                  @main entry point, assets, Info.plist
    TopsetWidgets/           Widget extension entry point
    TopsetUITests/           Screen sweep, journeys, performance tests
    Packages/TopsetKit/
      Package.swift
      Sources/<Target>/      One folder per target in part 1
      Tests/<Target>Tests/   One test target per source target
  api/
    src/{http,mcp,services,db,config}/
    db/migrations/
  marketing/
    src/{app,sections,parts}/
packages/
  schema/  training/  catalog/  tokens/
rfc/  scripts/  .github/
```

The Xcode project uses folder-synchronized groups, introduced in Xcode 16: a folder on disk appears in the project as is, so adding a file does not edit `project.pbxproj`. With all code in the package, the project file changes only when a target or a build setting does.

### 3. Colocation and promotion

Code starts as close as possible to the one place that uses it, and moves down only when a second place needs it [[10]](#sources).

- **Used by one feature** lives in that feature's target. When a second feature needs it, the compiler refuses, because features cannot import each other. The module moves down into the target whose role matches it: a view into `DesignSystem`, data access into `Store`, pure computation into `Training`, a type into `Contracts`. The refusal is what makes the promotion impossible to forget.
- **When no target matches.** The module waits for company. Once three promoted modules share a role no target covers, a new target is created for them, named after that role. Three is the threshold because one or two are a coincidence and three are a pattern.
- **Used by one API route or tool** lives in that route's file or beside it. Logic used by a second route moves into `services/`.
- **Used by one TypeScript package** stays in it. It moves to a shared package only when a second package needs it.

#### When to split a file

A Swift file holds one primary type, named after the file. SwiftUI views follow the same rule React gives for components: each is concerned with one thing, and when it grows, it is split [[13]](#sources).

- **Keep it in the file** when a piece is small, used only by the file's main view, and has no state of its own. It becomes a `private` view below the main one.
- **Move it to its own file** when it has its own state (`@State`, an `@Observable` model) or another file needs it.

The limits are enforced by lint, so the decision does not rely on judgment: 200 lines per file, 60 per function, 40 per closure (a SwiftUI `body` is a closure), cyclomatic complexity 10, nesting depth 3, and at most 4 parameters. Generated files are exempt by path. When a limit fails, the message says to extract the largest named block.

### 4. Names that say what a module is

- **Swift:** `PascalCase.swift`, named after the type it defines. Extensions that add one concern to an existing type are named `Type+Concern.swift`, the common Swift convention.
- **TypeScript:** `camelCase.ts`, named after what it exports.
- **No catch-all names** in either language: no file, folder or target called `Utils`, `Helpers`, `Common`, `Misc`, `Shared`, `Core` or `Extensions`. A helper is named after what it does and placed in the layer it belongs to.
- **No barrel files in TypeScript.** Every import names the file it comes from, which keeps imports fast, cycles visible and unexported helpers private [[8]](#sources) [[9]](#sources). Swift has no barrel files to ban, because imports are by module, but it has the equivalent: `@_exported import`, which re-exports one module through another. It is an underscored, unofficial attribute and is banned.
- **Visibility is as narrow as possible.** Swift names are `internal` (visible inside their own module) unless marked otherwise. A name another target in the package needs is marked `package`, which is visible across the package and nowhere else [[14]](#sources). `public` is used only for what the Xcode app and widget targets, which sit outside the package, must see.

### 5. Where tests live

Swift Package Manager requires each test target to live in its own folder under `Tests/`, so Swift tests cannot sit beside their source files as TypeScript tests can. The rule is the closest equivalent: one test target per source target, and one test file per source file, with the same name. `Sources/Training/E1RM.swift` is tested by `Tests/TrainingTests/E1RMTests.swift`. A test file with no matching source file fails the structural check, so tests cannot outlive their code.

On the TypeScript side, a unit or integration test sits beside the file it tests: `services/programs.ts` and `services/programs.test.ts`. A suite that is about a whole package rather than one file, such as the shared fixture runner, invariant tests and performance budgets in `packages/training/test/`, lives in that package's `test/` folder.

UI tests, which drive the built app from outside, live in `TopsetUITests/`, one file per screen sweep, journey or performance area. Nothing in production imports a test, a fixture or a test helper.

### 6. Generators

A generator creates the files for a new piece of the codebase in the right place, with the right names, and wires them into everything that must know they exist. A snippet in a Markdown file is unchecked text that drifts like comments do (only 13% to 20% of code changes update their comments [[15]](#sources)), covers one file, and costs context on every task. Scaffolding is deterministic and belongs outside the model [[7]](#sources).

- **`pnpm new:feature Name`**: the Swift target and its test target, the `Package.swift` entries, a case in `AppFeature`'s screen list, a seed for the screen sweep, and a first test.
- **`pnpm new:tool name`**: an MCP tool file, its service function, a fixture and a contract test.
- **`pnpm new:entity Name`**: a Zod schema file, a table, a migration and fixtures.
- **`pnpm new:migration slug`**: the next numbered SQL file.
- **`pnpm promote path Target`**: moves a Swift file and its test down into a lower target.

Generators live in `scripts/`, are written in TypeScript, and their templates are checked by the same tools as the rest of the code.

### 7. Enforcement

- **Swift layers** are enforced by the compiler through `Package.swift`. Because an agent can also edit `Package.swift`, the structure check (`pnpm check:repo`) reads every target and its dependencies from the manifest and fails on any edge not in the table in part 1, naming the allowed targets. It reads the manifest as text, so it runs on Linux without a Swift toolchain.
- **API layers** use `no-restricted-imports` in one Oxlint override per folder ([RFC 0004](0004-lint.md)). Each message names where the import should come from.
- **File placement, names and test placement** are checked by the structure script in `scripts/`, which runs inside `pnpm verify` on Linux.
- **File and function size** use SwiftLint and Oxlint, as in part 3.
- **File names** use Oxlint's `unicorn/filename-case`, set to camelCase ([RFC 0004](0004-lint.md)).

## Research

### Sources

1. [Parnas 1972, On the criteria to be used in decomposing systems into modules](https://www.cse.sc.edu/~mgv/csce590f20/ParnasCriteria.pdf). Peer-reviewed (CACM). Hide each decision likely to change in one module.
2. [Li et al. 2021, Understanding architecture erosion](https://arxiv.org/abs/2103.11392). Preprint, practitioner study. Erosion builds through small changes and is mostly noticed through symptoms.
3. [Lopopolo 2026, Harness engineering (OpenAI)](https://openai.com/index/harness-engineering/). Industry report, self-reported. Layers enforced by custom linters and structural tests; agents replicate existing patterns.
4. [Wealthfront Engineering 2026, XcodeGen and the quest to modularize the Wealthfront iOS app](https://eng.wealthfront.com/2026/03/02/xcodegen-and-the-quest-to-modularize-the-wealthfront-ios-app/). Engineering report. Shared infrastructure moved into local Swift packages, with a generated project file to make modularisation practical.
5. [Apple, Organizing your code with local packages](https://developer.apple.com/documentation/xcode/organizing-your-code-with-local-packages). Official docs. Local packages simplify maintenance and promote modularity; the app depends on the package's products.
6. [Feature-Sliced Design, Layers](https://feature-sliced.design/docs/reference/layers). Methodology docs. A module may only import from layers below its own.
7. [Strumpflohner 2026, Let AI agents extract reusable Nx generators](https://nx.dev/blog/agent-extract-nx-generator). Industry article. Scaffolding is deterministic and belongs outside the model.
8. [Ding 2023, How we optimized package imports in Next.js (Vercel)](https://vercel.com/blog/how-we-optimized-package-imports-in-next-js). Industry report, self-reported. Barrel imports slowed builds by 15% to 70%.
9. [Dorfmeister 2024, Please stop using barrel files](https://tkdodo.eu/blog/please-stop-using-barrel-files). Practitioner article. Barrels cause large module graphs, cycles and loss of privacy.
10. [Dodds 2019, Colocation](https://kentcdodds.com/blog/colocation). Practitioner article. Place code as close to where it is relevant as possible.
11. [Böckeler 2026, Harness engineering](https://martinfowler.com/articles/harness-engineering.html). Practitioner article. Structural tests and linters as sensors whose messages the agent acts on.
12. [Yang et al. 2024, SWE-agent](https://arxiv.org/abs/2405.15793). Peer-reviewed (NeurIPS). A 100-line file viewer resolved 18.0% of tasks against 12.7% for whole files and 14.3% for 30 lines.
13. [React, Thinking in React](https://react.dev/learn/thinking-in-react). Official docs. A component is concerned with one thing and is decomposed when it grows.
14. [SE-0386, New access modifier: package](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0386-package-access-modifier.md). Specification (Swift Evolution). `package` makes a name visible to every module in the same package and to nothing outside it.
15. [Wen et al. 2019](https://www.inf.usi.ch/faculty/lanza/PUBS/P/Wen2019a.pdf). Peer-reviewed (ICPC). Only 13% to 20% of code changes update the related comments.

Source 4 was read through its summary. Speed figures in sources 8 and 9 are self-reported from single projects.

### What we learned

1. Modules work by hiding decisions, which requires dependencies to point one way [1] [6].
2. Structure erodes unless a check catches it, and agents accelerate that [2] [3] [11].
3. Swift packages turn module boundaries into compiler errors, and teams modularising large iOS apps move shared code into local packages [4] [5]. This RFC goes further than source 4 by putting feature code in the package too, which the small size of this app makes cheap.
4. Barrel files have measured costs in TypeScript [8] [9]; Swift's per-module imports make the question moot except for re-exports.
5. Code should stay next to its only user until a second user appears [10].
6. Small files help agents edit accurately [12] [13], and generated scaffolding beats documented snippets [7] [15].

## Alternatives considered

- **Feature code in the app target, packages only for shared code.** The most common hybrid, and the one source 4 describes [4]. Not chosen because feature code in the app target cannot be built or tested by `swift build`, and features in one target can reach into each other freely, which is the drift this RFC exists to stop.
- **A generated Xcode project (XcodeGen or Tuist).** Removes the project file from review entirely and is proven at scale [4]. Not chosen because with folder-synchronized groups and all code in one package, the project file changes only when a target does, and a generator would be one more tool to pin. Revisit if `project.pbxproj` starts changing in most pull requests.
- **One Swift package per feature instead of one package with many targets.** Stronger isolation and separate versioning. Not chosen because every package needs its own manifest and dependency wiring, which multiplies the files a generator and an agent must keep consistent, while targets in one package already give compiler-enforced boundaries.
- **Lint-enforced folders on iOS, like the API.** Simpler project, faster builds for a small app. Not chosen because SwiftLint has no import-graph rule, and the compiler is a stronger check than any lint rule.
- **The API as one folder per feature** (programs, sessions, each with route, tool, service and queries). Keeps a feature together. Not chosen because the REST routes and the MCP tools must call the same services, and per-feature folders would let each grow its own.

## Tradeoffs and risks

- **More targets, more manifest.** Each feature adds two entries to `Package.swift`. The generator writes them.
- **Promotion moves files.** Moving a view down when a second feature needs it adds a file move to an unrelated change. This is deliberate: the move is the signal that the code became shared.
- **Build settings across targets.** Every target must carry the same compiler settings ([RFC 0003](0003-types.md)). The manifest applies them in one loop over all targets, so a new target cannot be missed.

Revisit if build times grow enough that the number of targets matters, or if the Xcode project starts changing often.
