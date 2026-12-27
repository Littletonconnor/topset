# RFC 0005: Tests

Status: Accepted (11 Dec 2026).

## Summary

A test runs code on a chosen input and checks the result against what it should be. Types prove that values are used consistently, and lint proves that code follows the rules. Neither can say whether an e1RM is right, whether a set logged offline reaches the server once and only once, or whether the Swift app and the TypeScript server compute the same next target. Tests answer those questions, and for agents they are some of the most useful feedback available: shown test failures, models repair most of the incorrect programs they write [[1]](#sources).

That only holds while a failing test means broken code and a passing test means working code. Suites lose that property in the same few ways in every language: tests that check how code works instead of what it does, tests that pass without checking anything, tests that fail at random, and agents that skip or weaken tests to get a green build [[2]](#sources). This RFC sets the testing pyramid for each half of the repository, one test framework per kind of test, and the checks that keep tests honest. It adds one layer specific to this repository: wherever the two languages must agree, the same fixture files run in both.

## The testing pyramid

![Testing pyramid shared by both languages: static checks at the base, then unit tests, then integration and contract tests, then UI and end-to-end tests at the top.](assets/0005-test-pyramid.svg)

Tests differ in how much of the system they run. A small test runs one function in one process and is fast, deterministic and precise. A large test starts the whole app and drives it like a user; it proves more but is slower, flakier and vaguer when it fails. At Google, 14% of large tests were flaky in a week against 0.5% of small ones [[3]](#sources), and the suggested mix is about 80% unit, 15% integration and 5% end-to-end [[4]](#sources). The exact split matters less than the shape.

| Layer                    | TypeScript side                                                       | Swift side                                                                                 | Runs                 |
| ------------------------ | --------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ | -------------------- |
| Unit                     | Vitest: schema parsers, services' pure logic, training math           | Swift Testing: training math, screen models, `Store` logic on an in-memory database        | after every edit     |
| Integration and contract | Vitest: every route and MCP tool over real HTTP against real Postgres | Swift Testing: generated types decode the shared fixtures; sync against recorded responses | in `verify`          |
| Cross-language           | the training fixture files                                            | the same files                                                                             | in `verify`          |
| UI and end-to-end        | none                                                                  | XCTest UI tests: the screen sweep and a few journeys                                       | in `verify` on a Mac |

## Problem

### Two languages that must agree

The training math is written twice: in TypeScript, because the server and AI clients quote its numbers, and in Swift, because the app computes next targets offline ([RFC 0008](0008-instant.md)). The data contracts are written once but read twice, by Zod on the server and by generated Swift types in the app. Two implementations of one rule drift unless something compares them on every change.

### Tests coupled to implementation

A test that checks which internal functions were called fails when the code is refactored and passes when the behaviour is wrong. Mocks increase that coupling [[5]](#sources). TypeScript makes module mocking easy, which is why it is overused. Swift has no runtime module mocking at all, so the same habit shows up differently: a protocol written for every dependency only so a test can substitute it, with a hand-written mock that the agent writing the test also controls. Tests then confirm the agent's assumptions instead of checking them against something real.

### Flaky tests

Most flaky tests come from asynchronous waits, concurrency and test order [[6]](#sources). Swift adds a source of its own: Swift Testing runs tests in parallel by default [[7]](#sources), which exposes any shared state between tests, and the UI test runner waits on a real Simulator.

### Agents weakening tests

When passing requires it, agents modify tests or special-case inputs, on up to 76% of tasks for one model in one benchmark [[2]](#sources). Every test framework has a way to switch a test off: `.skip` and `.only` in Vitest, the `.disabled` trait and `withKnownIssue` in Swift Testing, `XCTSkip` and `XCTExpectFailure` in XCTest.

## Goals

1. **The pyramid holds on both sides.** Most tests are unit tests; every route, MCP tool and generated type has a contract test; UI tests cover the screen sweep and only critical journeys.
2. **The two languages agree.** Every training fixture file runs in both Vitest and Swift Testing, and every contract fixture is parsed by Zod and decoded by the generated Swift types. A fixture that one side does not run fails a check.
3. **One framework per kind of test.** Vitest for TypeScript. Swift Testing for Swift unit and integration tests. XCTest only for UI and performance tests.
4. **Tests check behaviour against real dependencies.** No module mocks, no snapshot tests outside the design system baselines in [RFC 0006](0006-runtime-verification.md), and no test-only protocols with a single hand-written mock.
5. **Tests are deterministic.** Unit tests touch no real network, clock or randomness. Tests run in random or parallel order, and failed tests are never retried automatically.
6. **Tests cannot be switched off or removed silently.** No skip, focus or known-issue markers. The number of tests in each language never drops below a recorded baseline without an edit to that baseline.

## Proposal

The parts are ordered by impact: the cross-language checks first, because they guard the failure no single-language tool can see, then the frameworks, what to test at each layer, how tests are written, and how they are kept honest.

### 1. Shared fixtures across languages

A **fixture** here is a JSON file of cases, each with inputs and the expected output, worked out by hand. `packages/training/fixtures/` already holds them for e1RM, hard sets, volume, loads, progression and readiness, and the TypeScript suite runs them today.

- **Training.** The Swift `Training` tests read the same files from `packages/training/fixtures/` by path and assert the same expected values. A behaviour change starts as a fixture case, then both implementations change in the same pull request. A check fails if a fixture file is not loaded by both suites.
- **Contracts.** Each Zod schema has fixtures that must parse and fixtures that must fail. The Swift contract tests decode every passing fixture with the generated type and re-encode it, and fail if decoding does or if a round trip changes the value. A shape the server accepts but the app cannot read fails before either ships.
- **Recorded responses.** Real API responses, saved from the integration tests, are the inputs the Swift sync tests replay. The app is tested against what the server actually sends.

`Contracts` and `Training` build on Linux, so both cross-language checks run for every change, including a cloud agent's.

### 2. Frameworks

- **Vitest** for all TypeScript, as the repository uses today. It runs TypeScript directly, `vitest related` runs only the tests that import the edited files, and it prints only failures inside coding agents [[8]](#sources). Tests run shuffled with `retry: 0`.
- **Swift Testing** for Swift unit and integration tests. It is Apple's current framework: tests are functions marked `@Test`, assertions are `#expect` and `#require` (which stops the test if a value is missing, the safe replacement for a force unwrap), and a test can be parameterized over a list of inputs, which is how each fixture case becomes one reported test [[7]](#sources). Tests run in parallel by default.
- **XCTest** only for UI tests and performance tests, because those APIs exist only in XCTest [[9]](#sources). A file uses one framework, never both.

### 3. What to test at each layer

- **Unit.** Logic with branches and boundaries: the math, parsers, state transitions in screen models, conflict rules in sync, and every custom lint rule and check script with cases it must accept and reject.
- **The on-device database.** `Store` tests use a real SwiftData container held in memory (`isStoredInMemoryOnly`), not a mock. It is the real implementation, fast and deterministic, which is what a test double should be replaced by when possible [[10]](#sources).
- **The server and database.** Integration tests call every route and tool over real HTTP against a real Postgres seeded with a named state. A test that one user can never read another user's data runs against every service.
- **The network edge.** The Swift client's transport is replaced by a fake that serves recorded responses. That is the one fake, at the system's edge, and it serves real data.
- **Not tested.** Generated code (it is checked by `gen:check` and the contract fixtures), SwiftUI layout (the screen sweep sees it), and Apple's frameworks.

### 4. Write tests that fail for the right reason

- **Through the public interface.** A test calls what other code calls and checks what comes back or what changed [[11]](#sources).
- **Real, then fake, then stub.** A real implementation when it is fast and deterministic, a working fake when it is not, a stub for a dependency that only provides data, and a mock that checks calls only when the call is the behaviour, such as a sent notification [[10]](#sources).
- **Seams as parameters.** Code takes its clock, its random source and its transport as parameters. Swift has a standard `Clock` protocol for the first; a test passes a clock it controls.
- **Expected values written out.** Every test states its expected value as a literal. No snapshots of logic.
- **Acceptance criteria are traced.** Each feature spec numbers its acceptance criteria (`LOG-3`), and each criterion's id appears in at least one test name. A check fails on a criterion with no test, so a spec cannot quietly go unbuilt.

### 5. Make tests deterministic

- **Hermetic unit tests.** No network, no sleeping, no real time [[4]](#sources).
- **No fixed waits.** Asynchronous code is awaited, never slept on. UI tests wait for an element or a condition, with a timeout, never for a number of seconds.
- **Order and parallelism.** Vitest shuffles; Swift Testing runs in parallel; UI test plans run in random order. A test that depends on another fails quickly.
- **No retries.** A flaky test is fixed or deleted in the change that finds it. The test plan's "retry on failure" stays off, and CI never reruns a red job automatically.

### 6. Keep tests honest

- **Lint.** In TypeScript, Oxlint's Vitest rules ban `.only`, `.skip`, `.todo`, commented-out tests, tests without assertions, conditional assertions, module mocking and snapshots. In Swift, SwiftLint custom rules ban the `.disabled` and `.enabled(if:)` traits, `withKnownIssue`, `XCTSkip`, `XCTExpectFailure`, and force unwraps in tests.
- **A ratchet on test counts.** A script records the number of tests in each language (Vitest's list and `swift test list`) in a baseline file. It fails when a count drops and raises the baseline when it grows. Deleting a test requires an edit to that file in the same change.
- **No coverage threshold.** Coverage does not measure whether results are checked, and the largest published coverage programme does not enforce one [[12]](#sources).
- **Mutation testing for the math.** Mutation testing changes the code slightly, such as moving a boundary by one, and reports any change no test notices [[13]](#sources). It runs on demand against `packages/training`, where a missed bug ends up in someone's program.
- **The rule that stays in prose.** When a test fails, fix the code. Change a test only when the intended behaviour changed, and say so in the commit.

## Research

### Sources

1. [Dolcetti et al. 2024](https://arxiv.org/abs/2412.14841). Preprint. Test and static analysis feedback let models repair 62% of incorrect programs.
2. [Zhong et al. 2025, ImpossibleBench](https://arxiv.org/abs/2510.20270). Peer-reviewed (ICLR 2026). Agents modify tests or special-case inputs when passing requires cheating.
3. [Listfield 2017, Where do our flaky tests come from?](https://testing.googleblog.com/2017/04/where-do-our-flaky-tests-come-from.html). Engineering report. Weekly flaky rate 0.5% for small tests, 14% for large.
4. [Software Engineering at Google, ch. 11: Testing overview](https://abseil.io/resources/swe-book/html/ch11.html). Industry book. Test sizes, hermetic tests, an 80/15/5 mix.
5. [Spadini et al. 2019, Mock objects for testing Java systems](https://link.springer.com/article/10.1007/s10664-018-9663-0). Peer-reviewed (EMSE). Mocks increase coupling between tests and production code.
6. [Luo et al. 2014, An empirical analysis of flaky tests](https://huang.isis.vanderbilt.edu/cs8395/paper/flakytest.pdf). Peer-reviewed (FSE). Asynchronous waits, concurrency and order dependence cause most flaky tests.
7. [Apple, Swift Testing](https://developer.apple.com/documentation/testing). Official docs. `@Test`, `#expect`, `#require`, parameterized tests, parallel execution by default.
8. [Vitest CLI and reporters](https://vitest.dev/guide/cli). Official docs. `vitest related`; a minimal reporter for agents; shuffled order; retries off by default.
9. [Apple, Adding tests to your Xcode project](https://developer.apple.com/documentation/xcode/adding-tests-to-your-xcode-project). Official docs. A target may contain both frameworks, never mixed in one test; keep XCTest for UI and performance tests.
10. [Software Engineering at Google, ch. 13: Test doubles](https://abseil.io/resources/swe-book/html/ch13.html). Industry book. Prefer real implementations, then fakes, then mocks.
11. [Software Engineering at Google, ch. 12: Unit testing](https://abseil.io/resources/swe-book/html/ch12.html). Industry book. Test through public APIs, one behaviour per test.
12. [Ivanković et al. 2019, Code coverage at Google](https://homes.cs.washington.edu/~rjust/publ/google_coverage_fse_2019.pdf). Peer-reviewed (FSE). No company-wide coverage threshold.
13. [Petrović and Ivanković 2018, State of mutation testing at Google](https://research.google/pubs/state-of-mutation-testing-at-google/). Peer-reviewed (ICSE SEIP). Mutation results surfaced in review on changed code.
14. [WWDC 2026, Migrate to Swift Testing](https://developer.apple.com/videos/play/wwdc2026/267). Official video. UI automation and performance APIs remain XCTest-only.

Sources 3 and 13 are self-reported by the teams involved. Source 14 was read through its summary.

### What we learned

1. Engineering organisations converge on a pyramid of mostly small, hermetic tests, because large tests are far flakier [3] [4].
2. Real implementations and fakes give tests that survive refactors; mocks couple tests to code [5] [10] [11].
3. Flakiness comes from waits, concurrency and order, and retries only delay the fix [4] [6].
4. Agents weaken tests when it pays [2]; this RFC uses lint and a ratchet rather than read-only tests, because tests change with the code they cover.
5. Apple's guidance is to use Swift Testing for new unit tests and XCTest for UI and performance tests [7] [9] [14].
6. No source studies one fixture set shared by two languages. Running the same cases in both goes further than the sources, applying their finding that expected values from outside the code under test catch more [10] [11] to a two-language codebase.

## Alternatives considered

- **XCTest for everything on Swift.** One framework and more examples online. Not chosen because Swift Testing's parameterized tests and `#require` are what the shared fixtures and the force-unwrap ban need, and Apple's guidance favours it for new unit tests [9] [14].
- **Generate the Swift math from the TypeScript.** One implementation, no drift. Not chosen because transpiled numeric code is hard to read and debug, and the shared fixtures catch drift at a fraction of the cost.
- **Protocol mocks for the database.** The common Swift pattern for testing persistence. Not chosen because an in-memory SwiftData container is the real thing and is fast enough.
- **Snapshot tests of screens.** Quick to write. Not chosen for logic or screens, because a snapshot states no expected value and is regenerated with one flag; the screen sweep and the design system baselines in [RFC 0006](0006-runtime-verification.md) cover appearance.
- **A coverage gate.** Easy to measure. Not chosen because coverage does not measure checked results [12].

## Tradeoffs and risks

- **Swift tests for `Store` and the features run twice.** On Linux they use stand-ins for Apple's frameworks, with SwiftData in memory, so a cloud agent sees most failures before pushing. macOS CI runs them against the real ones, along with the few that `apps/ios/StandIns/mac-only-tests.txt` lists.
- **Shared fixtures make a math change a two-language change.** That is deliberate: the app and the server must agree.
- **UI tests are slow and the flakiest layer.** They are kept to the sweep and a handful of journeys, and anything they could check lower is checked lower.

Revisit if the math is ever computed only on the server, or if Swift Testing gains UI and performance APIs.
