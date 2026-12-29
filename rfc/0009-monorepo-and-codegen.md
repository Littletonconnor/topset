# RFC 0009: Monorepo and codegen

Status: Accepted (11 Dec 2026).

## Summary

Topset is one product written in two languages. The iPhone app is Swift, the API and MCP server are TypeScript, and both describe the same things: sessions, sets, programs, proposals. Every type that exists on both sides is a place where the two can disagree, and a disagreement is found when the app fails to read what the server sent, often on a phone that cannot be updated in the same hour as the server.

This RFC keeps both halves in one repository, with each language on its own native tools, and joins them in one place: generated files. The Zod schemas in `packages/schema` are the single definition of every contract. One command, `pnpm gen`, writes the OpenAPI document, the MCP tool schemas, the Swift API types and route table, the SwiftData models and the Swift design tokens from them. Generated files are committed, never edited by hand, and checked on every change. The training math is the one thing written twice on purpose, and the shared fixtures in [RFC 0005](0005-tests.md) keep the two in agreement. Contracts change only in ways the app versions already installed can still read.

## Problem

### Types copied by hand drift

When the same shape is written once in TypeScript and once in Swift, every change must be made twice, and the second copy is the one that gets forgotten. A field renamed on the server decodes as missing in the app; an enum value added on the server fails to decode at all. Neither language's compiler can see the other.

### Two repositories turn one change into two

Adding one field to a prescription touches the schema, the API, an MCP tool and a Swift screen. In separate repositories that is two pull requests, reviewed apart, merged in some order, with a window where one side expects what the other does not have yet. Large engineering organisations that keep code in one repository cite atomic changes across components and a single source of truth as the main benefits [[1]](#sources) [[2]](#sources).

### The app in the field lags the server

A server deploy reaches every client at once. An app update does not: installed versions stay in use for days or weeks. A contract change that is safe for the current app can break every older one still installed. The usual guidance for APIs is that within a version, changes must be backward compatible: fields can be added, but not removed, renamed or retyped [[3]](#sources).

### Tool versions that differ by machine

The repository is built on a Mac, on Linux in CI, and by cloud agents on Linux. A formatter or compiler that differs between them makes `verify` pass on one machine and fail on another.

## Goals

1. **One definition per contract.** Every type that crosses the network is defined once, in Zod. Its OpenAPI, MCP and Swift forms are generated.
2. **Generated files are never stale.** `pnpm gen:check` regenerates everything and fails, naming the file, if git sees a difference. It runs in `verify`.
3. **Generated files are never edited.** Each starts with a header naming the command that writes it, and `gen:check` in `verify` fails on a hand edit.
4. **Old app versions keep working.** Every call a released app version makes still works on today's server, and every answer still decodes in that app.
5. **One change, one pull request.** Any change that touches both languages lands in one pull request, checked as a whole by both CI jobs.
6. **Every tool has one version everywhere.** Node, pnpm, TypeScript, Zod, Xcode, the Linux Swift toolchain, SwiftLint and swift-format are pinned in files in the repository.

## Proposal

![Codegen flow: Zod schemas in packages/schema generate openapi.json and MCP tool schemas; openapi.json generates the Swift API types and the route table; the Zod schemas also generate the SwiftData models in Store; tokens.json generates Tokens.swift in DesignSystem; the training fixtures are read by both test suites.](assets/0009-codegen.svg)

The parts are ordered by how much drift each prevents: the single source of contracts first, then what is generated from it, how generated code is kept honest, how contracts evolve, the shape of the repository, and pinned tools.

### 1. Zod is the source of every contract

**Zod** is a TypeScript library for declaring a data shape once and getting both a runtime parser and a static type from it [[4]](#sources). `packages/schema` holds a Zod schema for every entity and every request and response. The server parses every input with these schemas ([RFC 0003](0003-types.md)), so the definition the server enforces is the definition everything else is generated from.

Zod 4 converts schemas to JSON Schema natively, in the 2020-12 dialect that OpenAPI 3.1 uses [[4]](#sources). The OpenAPI document is assembled from those conversions, with the routes added from the server's route table.

### 2. What `pnpm gen` writes

- **`openapi.json`**: the REST contract, committed at `packages/schema/openapi.json`.
- **MCP tool schemas**: the input and output JSON Schema for every tool, from the same Zod schemas, so an AI client and the app see the same shapes.
- **Swift API types**, written by swift-openapi-generator, Apple's open-source generator for OpenAPI 3.0 and 3.1 [[5]](#sources), into `apps/ios/Packages/APITypes`. The app does not use them: they encode a nil as a missing key, while the contract tells a missing key from null, so the records in `Contracts` are written by hand and the contract tests hold them to the schema. A test on Linux decodes every fixture with the generated types, so a schema Swift can't read fails there. They were compiled into the app until 24 December 2026, 50,000 lines with the generated client that nearly every other module waited for, and nothing called them. The generator splits its output across several files; `pnpm gen` joins them into one and drops the access level from their imports, because a module imported with an access level in one file and without one in another fails a Swift 6 build.
- **The route table in `APIClient`**: `Generated/Routes.swift`, one case per REST route with its method, path and success statuses, from a route table in `packages/schema` that also gives the OpenAPI document its paths. A route renamed or removed on the server is a build error in the app, and the API's route sweep fails when a route in the table is not served.
- **SwiftData models in `Store`**: one `@Model` class per stored entity, written by a generator in `packages/schema` that reads the Zod schemas. SwiftData is Apple's on-device database framework, where a class marked `@Model` becomes a stored table. Generating the models keeps the phone's database shape and the server's in step.
- **Design tokens**: `packages/tokens/tokens.json` holds colours for light and dark mode, spacing, corner radii, hit targets and the number type styles; `pnpm gen` writes `DesignSystem/Generated/Tokens.swift` for the app and `tokens.css` for the website. No colour or size literal exists anywhere else in the app ([RFC 0004](0004-lint.md)).

The **training math is not generated.** e1RM, volume, readiness and progression are written by hand in both languages, because numeric code translated by a tool is hard to read and debug, and the formulas are small. The shared fixtures make any disagreement a failing test ([RFC 0005](0005-tests.md)).

### 3. Generated files are committed and checked

swift-openapi-generator is designed to run as a build plugin, generating code at build time so that it never needs committing [[5]](#sources). This repository runs it through its command-line interface from `pnpm gen` and commits the output instead, for three reasons:

- **Agents and reviewers can read it.** An agent can open and search generated Swift; a reviewer sees in the diff exactly which types a schema change touched.
- **One toolchain generates.** Xcode builds do not need Node, and the Swift build does not regenerate on every compile.
- **Staleness is a failing check, not a surprise.** `pnpm gen:check` reruns every generator and fails, naming the file and saying "run `pnpm gen`", when the committed output differs.

Every generated file sits in a `Generated` folder and begins with a line saying `pnpm gen` wrote it, from which source, and not to edit it. `gen:check` regenerates every file and fails on any difference, so a hand edit never survives `verify`, and the lint and size limits skip generated paths.

### 4. Contracts evolve without breaking installed apps

Within the `/v1` API, every contract change must be one an installed app can still read [[3]](#sources):

- **Add, never rename, remove or retype.** A new response field is added; an old one is deprecated and kept until no installed app reads it.
- **New request fields are optional** to the server, because older apps will not send them.
- **A new value in an enum the server sends is a breaking change.** Generated Swift enums reject values they do not know, which is what makes them exact ([RFC 0003](0003-types.md)), so an older app would fail to decode the response. The app reads the lists most likely to grow (challenges, trophies, records, awards, findings, proposals, workouts) one item at a time and leaves out what it doesn't know, so a new kind is safe there. Anywhere else, such a change ships behind a minimum app version or in a new API version.
- **Each version's API is kept.** `packages/schema/fixtures/releasedApi/<version>.json` is `openapi.json` as it stood when that version shipped. A test compares every one with today's, call by call, so a breaking change fails before it ships.
- **An app too old is asked to update.** The server names the oldest build it still works well with, and the app shows one card with a button. Everything on the phone goes on working.

### 5. One repository, each language on its own tools

- **TypeScript.** pnpm workspaces hold the packages, `apps/api` and `apps/marketing`. **Turborepo** runs tasks across them, caches results, and with `--affected` runs only the packages a change touched and their dependents [[6]](#sources).
- **Swift.** The Xcode project and the `TopsetKit` package in `apps/ios` are built with Xcode and the Swift Package Manager, as Apple intends ([RFC 0002](0002-architecture.md)).
- **Where they meet.** `apps/ios/package.json` defines the iOS tasks (`build`, `test`, `lint`, `gen`, `swift:test`, `screenshots`) as scripts and lists their inputs, including `packages/schema`, `packages/tokens` and `packages/training`, as dependencies. Turborepo can then decide when an iOS task must run without understanding Swift. Editing the API skips the iOS build; editing a schema runs everything.

The root `pnpm verify` runs formatting, then every affected package's `verify`. On Linux, the iOS package's `verify` runs SwiftLint, the generated-file check and `swift:test`, which compiles and tests every target against stand-ins for Apple's frameworks (`apps/ios/StandIns`) in a scratch package written from `TopsetKit`'s own manifest; on a Mac it also builds the app and runs every target's tests in the Simulator. CI runs a Linux job on every pull request and a macOS job when the iOS package or its inputs changed, and both must pass. The macOS job runs on a GitHub-hosted runner with the pinned Xcode, builds the app and runs every test. It takes no screenshots. It builds for the Simulator, so it needs no signing certificate or Apple account.

### 6. Pinned tools

| Tool                                               | Pinned by                                                                                                                                                                    |
| -------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Node                                               | `.nvmrc`                                                                                                                                                                     |
| pnpm                                               | `packageManager` in `package.json`, through Corepack                                                                                                                         |
| TypeScript, Zod, Oxlint, oxfmt, Turborepo          | exact versions in `package.json` and `pnpm-lock.yaml`                                                                                                                        |
| Xcode, and with it Swift and swift-format on macOS | `.xcode-version`                                                                                                                                                             |
| Swift on Linux, and with it swift-format           | `.swift-version`, read by swiftly, the official toolchain installer [[7]](#sources), and by the scripts that otherwise run the official `swift` Docker image of that version |
| SwiftLint                                          | its release bundle's version and SHA-256 checksum, recorded in `scripts/` ([RFC 0004](0004-lint.md))                                                                         |
| swift-openapi-generator                            | a small Swift package in `scripts/openapi` that depends on it, fixed in its `Package.resolved`                                                                               |
| swift-openapi-runtime                              | an exact version in `scripts/src/linuxKit.ts`                                                                                                                                |

The Xcode version and the Linux Swift version are kept at the same Swift release, and a check compares them. No separate version manager is needed: each file is the one its ecosystem already reads.

## Research

### Sources

1. [Potvin and Levenberg 2016, Why Google stores billions of lines of code in a single repository](https://cacm.acm.org/research/why-google-stores-billions-of-lines-of-code-in-a-single-repository/). Peer-reviewed (CACM), industry. Atomic changes across projects and a single source of truth; costs in tooling.
2. [Jaspan et al. 2018, Advantages and disadvantages of a monolithic repository](https://research.google/pubs/advantages-and-disadvantages-of-a-monolithic-repository-a-case-study-at-google/). Peer-reviewed (ICSE SEIP), industry. Engineers value visibility and cross-project changes in a monorepo.
3. [Google Cloud API design guide, Compatibility](https://cloud.google.com/apis/design/compatibility). Industry specification. Backward-compatible changes within a major version: add, do not remove, rename or retype.
4. [Zod, JSON Schema](https://zod.dev/json-schema). Official docs. `z.toJSONSchema()` targets JSON Schema 2020-12 by default, the dialect of OpenAPI 3.1.
5. [Swift.org 2023, Swift OpenAPI Generator 1.0 released](https://www.swift.org/blog/swift-openapi-generator-1.0/). Official announcement. Generates Swift types and clients from OpenAPI; by default at build time so nothing is committed; also runs as a command-line tool.
6. [Turborepo, Running tasks and `--affected`](https://turborepo.com/docs/crafting-your-repository/running-tasks). Official docs. Task graph, caching, and running only affected packages.
7. [Swift.org 2025, Introducing swiftly 1.0](https://swift.org/blog/introducing-swiftly_10/). Official announcement. Toolchain installer for Linux and macOS; a `.swift-version` file pins the version for a project.
8. [OpenAPI Specification 3.1](https://spec.openapis.org/oas/v3.1.0). Specification. Schema objects are JSON Schema 2020-12.
9. [Wealthfront Engineering 2026, XcodeGen and the quest to modularize the Wealthfront iOS app](https://eng.wealthfront.com/2026/03/02/xcodegen-and-the-quest-to-modularize-the-wealthfront-ios-app/). Engineering report. A large iOS codebase moving shared code into local packages with generated project structure.

Sources 1 and 2 describe Google's monorepo at a scale far beyond this repository; they are used for the benefits of atomic cross-component changes, not for tooling advice. Source 9 was read through its summary.

### What we learned

1. Monorepos make cross-component changes atomic and give one source of truth, at a cost in tooling that grows with scale [1] [2]. At this repository's size the cost is small.
2. Zod 4 and OpenAPI 3.1 share a JSON Schema dialect, so one schema can feed both the server and a generated client [4] [8].
3. Apple's generator defaults to build-time generation [5]. This RFC departs from that default deliberately, for readability by agents and review.
4. Backward compatibility within an API version is a well-established rule [3]. Mobile apps make it unavoidable, because installed versions lag. This RFC extends the rule with frozen fixtures, which no source prescribes.
5. Each ecosystem already reads its own version file [7]; no extra version manager is needed.

## Alternatives considered

- **Separate repositories for the app and the backend.** Clear ownership and independent release cycles. Not chosen because one maintainer works across both, every contract change would span two pull requests, and the generated Swift types would need publishing as a package.
- **A typed RPC layer such as tRPC.** Shares TypeScript types between client and server with no generation step. Not chosen because the client is Swift, and MCP clients need JSON Schema regardless.
- **Swift as the source of contracts, generating TypeScript.** One language less on the critical path for the app. Not chosen because the server must parse inputs at runtime, which Zod does natively, and the MCP tools need JSON Schema that Zod produces.
- **Build-plugin generation for Swift, nothing committed.** Apple's default [5]. Not chosen for the readability reasons in part 3.
- **Hand-written SwiftData models with generated API types.** Lets the local database shape differ from the API's. Not chosen because the two would drift, which is the failure this RFC exists to prevent.
- **mise or asdf to pin every tool.** One file lists every version. Not chosen because each ecosystem already reads its own pin file, and Xcode cannot be installed by either.

## Tradeoffs and risks

- **Generators are code too.** The SwiftData model generator is custom and will have bugs. It has tests with fixtures of schemas and their expected Swift output, and its output is compiled by the Swift build on every change.
- **Committed generated code is noisy in diffs.** A schema change shows its generated output in the pull request. Generated paths are marked in `.gitattributes` so review tools collapse them.
- **Breaking-change rules slow some changes.** Adding an enum value takes a version gate. That is the cost of not breaking installed apps.
- **Two toolchains to keep in step.** The Swift version check catches a mismatch between Xcode and Linux.

Revisit if the app gains a second client that is not Swift, if Apple's generator gains a supported committed-output mode, or if a contract change needs breaking often enough to justify `/v2`.
