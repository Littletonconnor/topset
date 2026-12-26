# RFC 0003: Types

Status: Accepted (11 Dec 2026).

## Summary

A type checker proves things about a program before it runs, and its errors point at the line that caused them. That makes it the earliest check that understands what code means, and the cheapest place for an agent to find its own mistakes. Type safety breaks in the same two places in every language: inside the program, wherever the compiler is allowed to assume instead of check, and at its edges, wherever data arrives that the compiler never saw.

TypeScript and Swift fail in different ways. TypeScript's types are erased before the code runs, so an unchecked value is simply trusted. Swift's types exist at runtime, so an unchecked assumption crashes the app instead, and Swift adds a failure TypeScript does not have: two threads touching the same data at once. This RFC turns every check on in both compilers, bans the operators that switch checking off at one line, asks for exact types derived from one source, and parses every outside value once, where it enters. On the Swift side it also adopts the Swift 6 language mode, in which data races are compile errors. Static types catch a measurable share of real bugs [[1]](#sources), type information halves compilation errors in generated code [[2]](#sources), and teams that enforced strictness at scale report whole classes of crashes disappearing [[3]](#sources) [[17]](#sources).

## Problem

A type error is the cheapest bug to fix: it is found before the code runs, on the line that caused it, by a tool that cannot be talked out of it. An agent reads compiler errors in the same loop as it edits, so every mistake that becomes a type error is fixed before anyone reviews it. On the Swift side of this repository, where review cannot catch mistakes ([RFC 0001](0001-agent-first-repo.md)), the compiler is the main reviewer.

### How the two languages differ

- **TypeScript checks and then erases.** Types are removed at compile time and nothing compares a value with its type at runtime [[4]](#sources). A wrong assumption about a value produces `undefined` somewhere later, far from its cause.
- **Swift checks and keeps.** Types are part of the running program. A cast with `as?` checks the value and returns `nil` if it does not match. Absence is built into the type system: a value that may be missing is an **optional**, written `T?`, and the compiler refuses to use it as a `T` until the code handles the missing case. Swift needs no equivalent of `strictNullChecks`; it is always on.
- **Swift turns assumptions into crashes.** Where TypeScript returns `undefined`, Swift stops the app: reading past the end of an array, a force unwrap (`value!`) of a missing value, and a forced cast (`as!`) that does not match all terminate the program. For a logging app that means losing the screen in the middle of a set.
- **Swift checks concurrency.** A **data race** is two threads reading and writing the same memory at once, which corrupts data unpredictably. JavaScript runs one thread per process and never has them. Swift apps use several threads, and since the Swift 6 language mode the compiler rejects code that could race [[5]](#sources).

### The checker is not fully on

TypeScript leaves several bug-finding checks outside `strict` [[6]](#sources). Swift leaves its strictest concurrency checking, warnings-as-errors and several upcoming language rules off unless a project turns them on. Warnings that do not block are ignored [[7]](#sources).

### The checker can be switched off from the code

In TypeScript: `any`, `as`, `!` and `@ts-ignore`. In Swift: force unwraps (`!`), `try!` (crash if this call throws), `as!`, implicitly unwrapped optionals (`T!`, a type that unwraps itself on every use), `@unchecked Sendable` and `nonisolated(unsafe)` (both tell the concurrency checker to trust the code), `@preconcurrency import` (suppresses concurrency checks for a whole module), unsafe pointers, and, since Swift 6.4, the `@diagnose` attribute that silences warnings on one declaration [[8]](#sources). Each one makes an error disappear without making the code correct, and once one exists the next edit copies it. Teams that migrated large codebases made "don't reduce type safety" a rule for every change [[9]](#sources).

### Types are wider than the values

A closed set typed as `String`, an id typed as a bare string or `UUID` that can be passed where a different id is expected, a set of optional properties that permits combinations that never occur, and a type restated by hand next to the data it describes all let wrong programs compile.

### Data from outside the program is trusted

Network responses, stored files, environment variables, deep links and HealthKit samples have no static type. In TypeScript the type given to them is a claim. In Swift, decoding checks the shape, but a decode that fails on an older app version after the server adds a field is a contract problem, not a type problem, and has to be designed for ([RFC 0009](0009-monorepo-and-codegen.md)).

## Goals

1. **The checker is fully on.** TypeScript runs with the options in part 1. Every Swift target compiles in the Swift 6 language mode, with the upcoming features in part 2 and all warnings as errors. Checked by the compiler settings and by a script that reads every target's settings.
2. **The checker cannot be switched off from the code.** A search for each escape hatch in part 3 returns nothing outside named overrides in one lint config per language, and lint fails on new ones.
3. **Closed sets and ids have exact types.** Every value from a fixed set is a literal union (TypeScript) or an enum (Swift) generated from the Zod schema that defines it, and every id has its own type.
4. **Outside data is parsed once.** Every value from outside the program enters through a parser or a decoder at the boundary and is a typed value everywhere after.
5. **Type safety cannot erode.** TypeScript type coverage and the count of named overrides in both lint configs are recorded, and neither can get worse without an edit to the baseline.

## Proposal

The parts are ordered by how much each catches. Compiler settings come first because they apply to every line, including code not yet written. Closing escape hatches comes next, because every other part depends on the checker not being switched off. Exact types, typed boundaries and measurement then raise what the checker can prove.

### 1. TypeScript: turn the checker fully on

Every package uses one shared `tsconfig` with `strict` set explicitly, plus `noUncheckedIndexedAccess` (an array or record read includes `undefined`), `exactOptionalPropertyTypes` (an optional key may be absent but not set to `undefined`), `noImplicitReturns`, `noFallthroughCasesInSwitch`, `noImplicitOverride`, `verbatimModuleSyntax` and `erasableSyntaxOnly` (no `enum` or namespaces, so Node can run the code by stripping types), with `skipLibCheck` on [[6]](#sources). Every package ends on the same settings, because mixed strictness changes how shared types resolve [[3]](#sources). The compiler is pinned to an exact version, because minor TypeScript releases can report new errors in unchanged code.

### 2. Swift: turn the checker fully on

Every target in `TopsetKit`, and the app and widget targets, get the same settings, applied by one loop in `Package.swift` and one shared build settings file in the Xcode project:

- **Swift 6 language mode.** In this mode the compiler proves the absence of data races: a value can cross from one thread to another only if its type is `Sendable` (safe to share, such as an immutable struct), and mutable state is protected by an **actor**, an object whose methods run one at a time. The main actor (`@MainActor`) is the one that runs the user interface [[5]](#sources).
- **Approachable Concurrency on.** Swift 6.2 introduced a group of settings, on by default in new Xcode 26 projects, that make asynchronous functions run where their caller runs unless they say otherwise, which removes most surprising thread hops [[10]](#sources) [[11]](#sources).
- **Default actor isolation by target.** Swift 6.2 also lets a target treat all of its code as running on the main actor unless marked otherwise [[11]](#sources). The feature targets, `AppFeature` and `DesignSystem` use main-actor isolation, because they are user interface code; their test targets do too. `Contracts`, `Training` and `APIClient` stay non-isolated, because they are pure or run in the background and must build on Linux. `Store` also stays non-isolated, so the actor that syncs in the background can use its database models, and marks the types screens call `@MainActor` one by one. `pnpm check:repo` reads the package manifest and fails on a target without these settings. Mixing the two modes produces confusing errors when main-actor types meet non-isolated generic code [[12]](#sources), and the layer boundary is where they meet, so the rule follows the layers.
- **All warnings are errors.** `treatAllWarnings(as: .error)` in `Package.swift` and the matching Xcode setting [[13]](#sources). Swift's compiler warns on unused variables, unused results and unreachable code, so many of the definite bugs TypeScript needs lint for are compile errors here.
- **Upcoming features**, which become the default in a future language mode, are enabled now: `ExistentialAny` (a protocol used as a type must be written `any Protocol`, so the cost of dynamic dispatch is visible), `InternalImportsByDefault` (an import is private to its module unless marked, so dependencies do not leak through a target's interface) and `MemberImportVisibility` (a file can only use names from modules it imports itself) [[14]](#sources). Only a Mac compiles the files that use SwiftUI or SwiftData, so `pnpm check:repo` also reads every Swift file for a missing import, a name that is not public, a switch with a case left out and a call that no longer fits its declaration, and most are found before a push.
- **Strict memory safety.** Swift 6.2's opt-in mode flags every use of unsafe constructs such as raw pointers [[15]](#sources). Topset has no reason to use any, so the mode costs nothing and keeps it that way.
- **A pinned toolchain.** The Xcode version is pinned in `.xcode-version` and the Linux Swift toolchain in `.swift-version` ([RFC 0009](0009-monorepo-and-codegen.md)), because new compiler releases add diagnostics.

### 3. Close the escape hatches

Banned in source, each by a lint rule ([RFC 0004](0004-lint.md)), since the compilers accept them:

| TypeScript                         | Swift                                                                    | Instead                                                        |
| ---------------------------------- | ------------------------------------------------------------------------ | -------------------------------------------------------------- |
| `any`                              | `Any`, `AnyObject` as a value type                                       | `unknown` and narrowing; a concrete type, a generic or an enum |
| `value as Foo` (except `as const`) | `as!`                                                                    | narrowing; `as?` with the missing case handled                 |
| `value!`                           | `value!`, `T!` declarations                                              | handle the missing case; `guard let`; initialise in `init`     |
| `@ts-ignore`, `@ts-expect-error`   | `@diagnose`, `@preconcurrency import`                                    | fix the code; a named override in the lint config              |
| none                               | `try!`, `try?` in `Store` and `APIClient`                                | `try` with the error handled or rethrown                       |
| none                               | `@unchecked Sendable`, `nonisolated(unsafe)`, `MainActor.assumeIsolated` | a `Sendable` value type or an actor                            |
| none                               | `fatalError`, `preconditionFailure` outside named files                  | a thrown error, or a type that makes the state impossible      |

Tests are not exempt from the force-unwrap ban: they use `try #require(value)`, which fails the test with a message instead of crashing the whole run [[16]](#sources). Where a third-party type is wrong, the fix is one corrected wrapper in one place, never an escape at each use.

### 4. Write exact types

Strict settings and closed escape hatches make the checker trustworthy. What it can catch then depends on how exact the types are.

- **Closed sets.** In TypeScript, a union of string literals derived from the data with `as const satisfies`, and lookups typed `Record<Union, Value>` so a missing entry is a compile error. In Swift, an `enum` with a `String` raw value. Both are generated from the Zod enum that defines the set, so the two languages cannot disagree.
- **Discriminated unions.** A state that can be loading, failed or done is one type with one case per state, never one object with optional fields. In TypeScript that is a union on a `status` field. Swift has this built in: an enum case can carry values (`case failed(SyncError)`), and the compiler forces every `switch` over an enum to handle every case. A `default:` branch on the project's own enums is banned, so adding a case fails everywhere it is not handled.
- **Typed ids.** `SessionID`, `ProgramID` and the rest are distinct types: a branded string in TypeScript, a small `struct` wrapping the raw value in Swift. Passing a program id where a session id is expected does not compile. Both are generated.
- **Units in the type.** Loads are pounds only. A `Pounds` type wraps the number in both languages, so a weight cannot be passed as a rep count.
- **Values by default.** Swift structs and enums are copied on assignment, so a value handed to another function cannot be changed behind the caller's back, which is what `readonly` approximates in TypeScript. Classes are used only where identity matters: SwiftData models, `@Observable` screen state, and actors. A class is marked `final` unless it is designed for subclassing.
- **Annotate at boundaries, infer inside.** Exported TypeScript functions and `package` or `public` Swift declarations carry explicit types, because they are the contract other code is checked against. Local values rely on inference.

### 5. Type the boundaries

Every value from outside enters once, through a parser, and the rest of the program sees only the typed result. A check that returns a boolean discards what it learned; a parser returns a more precise type the compiler then enforces everywhere [[18]](#sources).

- **Server inputs.** Every REST route and MCP tool parses its input with the Zod schema for it before calling a service. Zod infers the TypeScript type from the schema, so the type and the check cannot drift [[19]](#sources).
- **The app's network data.** The Swift client and its types are generated from the OpenAPI document the Zod schemas produce. Decoding a response with Swift's `Codable` (its built-in, type-driven JSON reader) is itself a parser: a response of the wrong shape fails to decode instead of producing a half-valid value. Decode failures are values of a typed error, not crashes, and they are logged with the field that failed.
- **Errors are part of the type.** Swift requires `try` at every call that can throw, so a failure cannot be ignored silently the way an unhandled TypeScript exception can. `Store` and `APIClient` use typed throws (`throws(SyncError)`), so callers switch exhaustively over the failure kinds [[20]](#sources). TypeScript services return a result union for expected failures.
- **The database.** SwiftData model objects are not `Sendable` and must not cross threads. Code that moves work between actors passes the model's `PersistentIdentifier`, which is `Sendable`, and fetches the model again on the other side [[21]](#sources). In Swift 6 mode the compiler enforces this.
- **Everything else.** Environment variables are parsed at API startup into a typed object, so a missing one fails at boot. Deep links, `UserDefaults` values, HealthKit samples and files are read through a function that returns a typed value or `nil`, never used raw.

### 6. Measure and hold the line

- **One command.** The type check is part of `pnpm verify` and blocks the change. On Swift, the build is the type check, run with warnings as errors.
- **Settings are checked.** A script reads every Swift target's settings from `Package.swift` and the Xcode project and fails if any target lacks the settings in part 2. Without it, a new target could silently compile in an older mode.
- **Coverage and overrides.** `type-coverage` reports the share of TypeScript identifiers typed `any`, and fails below the recorded level. The number of named overrides in each lint config is recorded the same way and can only go down.

## Research

### Sources

1. [Gao, Bird and Barr 2017, To Type or Not to Type](https://discovery-pp.ucl.ac.uk/id/eprint/10064729/1/typestudy.pdf). Peer-reviewed (ICSE). Annotations would have detected about 15% of 400 public JavaScript bugs.
2. [Mündler et al. 2025, Type-Constrained Code Generation](https://arxiv.org/abs/2504.09246). Peer-reviewed (PLDI). Type information cut compilation errors in generated code by more than half.
3. [Palmer 2020, 10 Insights from Adopting TypeScript at Scale (Bloomberg)](https://www.bloomberg.com/company/stories/10-insights-adopting-typescript-at-scale). Engineering report. Strict by default with one config for every project.
4. [TypeScript design goals](https://github.com/microsoft/TypeScript/wiki/TypeScript-Design-Goals). Official docs. No runtime type information; soundness is a non-goal.
5. [Swift.org, Enabling complete concurrency checking](https://swift.org/documentation/concurrency). Official docs. Data-race safety in the Swift 6 language mode, adopted module by module.
6. [TypeScript, TSConfig reference](https://www.typescriptlang.org/tsconfig/). Official docs. The strict family and the options outside it.
7. [Sadowski et al. 2018](https://research.google/pubs/lessons-from-building-static-analysis-tools-at-google/). Peer-reviewed (CACM), industry. Warnings are ignored; checks must block.
8. [SE-0522, Source-level control over compiler warnings](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0522-source-warning-control.md). Specification. The `@diagnose` attribute, shipped in Swift 6.4.
9. [Meredith and Wang 2021, Migrating a million lines of code to TypeScript (Airtable)](https://medium.com/airtable-eng/the-continual-evolution-of-airtables-codebase-migrating-a-million-lines-of-code-to-typescript-612c008baf5c). Engineering report. "Don't reduce type safety" as a rule for every change.
10. [Swift.org 2025, Swift 6.2 Released](https://swift.org/blog/swift-6.2-released/). Official announcement. Approachable concurrency and default main-actor isolation.
11. [Wals 2025, Setting default actor isolation in Xcode 26](https://www.donnywals.com/setting-default-actor-isolation-in-xcode-26/). Practitioner article. New Xcode 26 projects default to main-actor isolation and approachable concurrency; packages opt in with tools version 6.2.
12. [Xu 2025, Default actor isolation: new problems from good intentions](https://fatbobman.com/en/posts/default-actor-isolation/). Practitioner article. Main-actor default conflicts with `Sendable` and non-isolated generic code.
13. [Apple, `treatAllWarnings(as:_:)`](<https://developer.apple.com/documentation/packagedescription/swiftsetting/treatallwarnings(as:_:)>). Official docs. Warning control in `Package.swift` from SwiftPM 6.2 (SE-0480, building on SE-0443).
14. [SE-0335 `any`](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0335-existential-any.md), [SE-0409 access-level imports](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0409-access-level-on-imports.md), [SE-0444 member import visibility](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0444-member-import-visibility.md). Specifications. The three upcoming features enabled in part 2.
15. [SE-0458, Opt-in strict memory safety checking](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0458-strict-memory-safety.md). Specification. Flags every use of unsafe constructs in a module.
16. [Airbnb Swift Style Guide](https://github.com/airbnb/swift). Industry style guide. Avoid force unwraps, including in tests, using `#require`; initialise properties in `init` instead of implicitly unwrapped optionals.
17. [Esri 2025, How data-race safety was added to the ArcGIS Maps SDK for Swift](https://www.esri.com/en-us/software-engineering/blog/articles/full-send-how-data-race-safety-was-added-to-the-arcgis-maps-sdk-for-swift). Engineering report. Adoption of complete concurrency checking across a large Swift SDK.
18. [King 2019, Parse, don't validate](https://lexi-lambda.github.io/blog/2019/11/05/parse-don-t-validate/). Engineering essay. Parse input once into a precise type at the boundary.
19. [Zod](https://zod.dev/). Official docs. Schemas that validate at runtime and infer static types.
20. [SE-0413, Typed throws](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0413-typed-throws.md). Specification. A function can declare the one error type it throws.
21. [Apple Developer Forums, Swift Data and Swift 6 Sendable](https://developer.apple.com/forums/thread/762178). Official forum, Apple engineer answer. Models are not `Sendable`; pass `PersistentIdentifier` across actors and fetch again.

Sources 11, 12 and 17 were read through summaries. Source 21 is a forum answer, not documentation; it is used because Apple's documentation does not state the pattern. Sources 3, 9 and 17 are self-reported by the teams involved.

### What we learned

1. TypeScript is unsound by design and erases its types [4]; full safety needs strict compile-time checks plus parsing at runtime boundaries [18] [19].
2. Swift keeps types at runtime and makes absence explicit, so its failure mode is a crash, not a wrong value. The escape hatches that cause crashes are the ones agents reach for, and style guides ban them [16].
3. Swift 6 makes data races compile errors [5] [17]. Swift 6.2's approachable concurrency and default isolation reduce the friction, but mixing isolation modes has known pitfalls [10] [11] [12].
4. Warnings must block [7], and Swift now lets a package say so in its manifest [13].
5. Strictness only holds when every project shares one configuration [3] [9].

## Alternatives considered

- **Swift 5 language mode with concurrency warnings.** Fewer errors to fix while learning. Not chosen because there is no code to migrate yet, and warnings are ignored [7]; starting strict is cheaper than becoming strict.
- **Main-actor isolation for every target.** One rule, matching new Xcode projects [11]. Not chosen because `Contracts` and `Training` must build on Linux and be callable from background work, and main-actor isolation there would put pure computation on the user-interface thread.
- **No default isolation anywhere, `@MainActor` written by hand.** Explicit and conventional before Swift 6.2. Not chosen because every SwiftUI view and screen model would carry the annotation, and a missing one is a common source of errors [12].
- **Allow escape hatches with a written reason.** Fits teams migrating existing code [9]. Not chosen because a written reason does not stop an agent from adding the next one.
- **Hand-written Swift types for API data.** No generator. Not chosen because a hand-written type drifts from the server, and the server is in the same repository.

## Tradeoffs and risks

- **Strict concurrency is the steepest part of Swift.** Agents will meet `Sendable` errors often, and the tempting fix is an escape hatch. Lint bans those, so the error must be fixed properly; the error messages in Swift 6.2 and later are clearer than in earlier releases.
- **`noUncheckedIndexedAccess` and `exactOptionalPropertyTypes` add friction.** The fixes are small. If library types make `exactOptionalPropertyTypes` costly, it is the first option to drop.
- **SwiftData and strict concurrency have rough edges.** Some SwiftData types trigger `Sendable` errors that only a workaround fixes [21]. Such a workaround is a named override with a comment naming the Apple issue, and is removed when the issue is fixed.
- **Types cannot check behaviour.** Tests cover what types cannot.

Revisit when a new Swift language mode ships, when a Swift release changes the isolation defaults, or if an override list starts to grow.
