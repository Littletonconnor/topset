# RFC 0008: Instant

Status: Accepted (11 Dec 2026).

## Summary

Topset is used between sets: a lifter has a minute or two of rest, tired hands, and attention on the bar, not the phone. Every tap that waits costs part of that rest and breaks the rhythm of a session. The product's promise is that every tap feels immediate, on any network or none. Research on response times puts the limit for an action to feel like it directly caused what appears at about a tenth of a second [[1]](#sources) [[2]](#sources), and Apple's guidance places noticeable hangs at 50 to 100 milliseconds of main-thread work [[3]](#sources). A network round trip on a phone in a gym is unbounded, so no tap can wait for one.

This RFC makes "instant" a property of the structure and then a set of numbers that fail the build. Every tap writes to the phone's own database first and the screen updates from that write; the server hears about it later. Feature code cannot reach the network at all, because only one Swift target may import the API client. Screens show no spinners, because there is nothing to wait for. Work that would be slow is done earlier or off the main thread. Budgets for each critical path live in one file, are measured by performance tests and in the field, and can only get tighter without a visible edit.

## Problem

### Fast enough is a number, and it is small

Studies of response time going back to the 1960s describe a fraction of a second as the limit for a response to feel instantaneous, about one second as the limit for keeping a train of thought, and ten seconds as the limit of attention [[1]](#sources) [[2]](#sources). The figures are rules of thumb rather than precise measurements, and later work tested the tenth-of-a-second threshold experimentally [[4]](#sources), but every source places "instant" well below what a network request can promise. Apple's own numbers are tighter still: main-thread work for a discrete interaction should stay under 100 ms, delays become noticeable as hangs from about 50 to 100 ms, its tools report hangs from 250 ms, and 500 ms is a proper hang [[3]](#sources) [[5]](#sources).

### Waiting on the network

The most common way an app becomes slow is the simplest: a tap starts a request and the screen waits for the answer. On a good connection that is a few hundred milliseconds; on a weak one it is seconds or a failure. An agent writing a feature will write exactly this, because it is the shortest path and it works on the developer's network. Local-first software names the alternative as its first ideal, "no spinners": the user's data lives on their device, so working with it never waits on a server [[6]](#sources).

### Work on the main thread

iOS draws the screen and handles touches on one thread, the main thread. Anything else running there, such as decoding a large response, aggregating months of sets for a chart, or merging a sync, delays the next frame [[5]](#sources). SwiftUI recomputes a view's `body` whenever its inputs change; Apple's SwiftUI instrument flags a body that takes over 500 microseconds and marks one over a millisecond in red [[7]](#sources). In Swift 6, code is placed on or off the main thread by actor isolation, so placement is visible to the compiler, but only if the code says where it belongs.

### Slowness that arrives one change at a time

No single change makes an app slow. Each adds a few milliseconds, and nobody notices until the app feels heavy. Without a number to fail against, there is nothing to stop the drift.

## Goals

1. **No tap waits for the network.** Every user action writes locally and updates the screen from that write. Checked structurally: only `Store` depends on `APIClient` ([RFC 0002](0002-architecture.md)).
2. **No spinners in features.** `ProgressView` appears in feature targets only in the named exceptions. Checked by lint.
3. **Every critical path has a budget.** Each row of the table in part 5 is in `perf-budgets.json` and has a test that measures it. A path without a test fails a check.
4. **Budgets only tighten.** Raising a budget is an edit to `perf-budgets.json` with a reason in the same change.
5. **Real use is measured.** Launch, hang and hitch metrics from the field reach the API and can be printed with one command.

## Proposal

The parts are ordered by how deterministic they are. The structure comes first, because code that cannot be written cannot be slow. Lint comes next, then where work runs, then budgets measured by tests, then field data.

### 1. The phone answers first

Every tap writes to SwiftData, the on-device database, through `Store`, on the main actor, and SwiftUI updates the screen from that write in the same frame. The change is also appended to an **outbox**, a local queue of changes not yet sent. `Store` sends the outbox in the background whenever there is a connection, and applies what the server sends back.

Three rules make that safe:

- **Ids are made on the phone.** Every record gets its id when it is created on the device, so a set logged offline has its final id immediately and nothing needs renaming when it reaches the server.
- **Every write is idempotent.** Each outbox entry carries an idempotency key, so sending it twice, after a timeout or a crash, has the same effect as sending it once.
- **The user's own sets are never overwritten by an AI.** AI changes arrive as proposals the user accepts, never as direct edits. That keeps conflicts rare enough that a simple rule resolves them; the detailed conflict policy is a separate decision.

Production apps built this way keep a local copy of the user's data and apply changes to it immediately, syncing in the background [[8]](#sources).

### 2. Features cannot call the network

Feature targets do not list `APIClient` as a dependency, so a feature that tries to `await` a request does not compile ([RFC 0002](0002-architecture.md)). "Wait for the server, then update the screen" is not a pattern an agent can write by accident in a feature; it can only be written in `Store`, where it is visible and reviewed.

### 3. No spinners in features

A lint rule bans `ProgressView`, SwiftUI's spinner and progress bar, in feature targets ([RFC 0004](0004-lint.md)). Screens read local data, so there is nothing to wait for. The named exceptions are operations that genuinely depend on the network or take long by nature: signing in, exporting data, the first sync on a new device, and connecting an AI client. Signing in is one because an account cannot be created or opened offline. Each is listed in the lint config with its reason. The exceptions share one progress mark from the design system, `StackLoader`, so the rule covers it as well as `ProgressView`.

### 4. Where work runs

- **Done ahead of time.** Next targets are computed when a workout finishes. e1RM and personal records are computed as each set is logged. History and charts read stored per-session statistics, not raw sets.
- **Heavy work off the main thread.** Sync merges, imports and chart aggregation run in a background actor with its own database context (a `@ModelActor`), and pass results back as identifiers or plain values ([RFC 0003](0003-types.md)). The main actor is for drawing and handling touches [[5]](#sources).
- **Cheap view bodies.** A `body` reads prepared values; it does not format dates, sort arrays or create formatters. Apple's instrument flags bodies over 500 microseconds [[7]](#sources).
- **Feedback in the same frame.** The haptic, the check mark and the rest timer start together, from the same state change. Animations never block input.

### 5. Budgets

Budgets live in `perf-budgets.json` at the repository root. Each starts just above the measured value once there is a real build and only moves down.

| Path                  | Budget                                                 | Measured by                            |
| --------------------- | ------------------------------------------------------ | -------------------------------------- |
| Tap to visible change | next frame; main-thread work ≤ 8 ms                    | signpost around each tap handler       |
| Log a set             | ≤ 50 ms: saved, timer running, Live Activity requested | signpost `log_set`                     |
| Cold launch           | ≤ 400 ms to first frame                                | `XCTApplicationLaunchMetric`           |
| Launch to usable Home | ≤ 600 ms with a year of data                           | signpost `home_ready`                  |
| Resume a workout      | ≤ 150 ms back to the current set                       | UI performance test                    |
| Open any screen       | content in the first frame, no empty-state flash       | screen sweep signposts                 |
| Scrolling             | hitch time ≤ 5 ms per second                           | scroll metric on History and Exercise  |
| Hangs                 | none ≥ 250 ms in the logging flow                      | MetricKit in the field                 |
| Sync push             | p95 ≤ 150 ms on the server                             | API latency test, then production logs |
| MCP read tool         | p95 ≤ 300 ms                                           | tool sweep                             |
| MCP write tool        | p95 ≤ 500 ms                                           | tool sweep                             |

The 400 ms launch target is Apple's [[9]](#sources). The scrolling budget is the boundary Apple gives between a good experience and noticeable hitches, where a hitch is a frame shown late and the ratio is milliseconds of hitching per second of scrolling [[10]](#sources). The 250 ms hang threshold is where Apple's tools start reporting [[3]](#sources). The rest are starting proposals to tune once there is a real build.

A **signpost** is a named interval the app marks in its own code with Apple's `OSSignposter`; performance tests and Instruments read signposts, so the same markers measure a path in tests, in profiling and in the field.

### 6. How budgets are checked

- **Every edit.** Lint catches the structural patterns: a spinner in a feature, a network import outside `Store`.
- **Unit tests.** The pure logic of the log-a-set path runs a thousand times in a Swift test and its median must stay under 1 ms. Logic timing is stable on any machine, including Linux.
- **`verify` on a Mac.** XCTest performance tests run the paths in the table on a pinned Simulator, take the median of five runs, and fail when a result passes its budget. A test also checks that every critical path still emits its signpost, so a deleted marker cannot hide a regression.
- **How the simulator measures (12 Dec 2026).** XCTest's own metrics report numbers a test cannot compare with a limit, so a debug build launched by `pnpm ios:perf` records them itself: milliseconds from process start to its first frame, to Home and to a resumed workout, and every frame shown late (from a display link). The tests take each path five times and compare the median with the limit they read from `perf-budgets.json` by id. Main-thread work is timed per turn of the main run loop, from waking to sleeping, which takes in a tap's handler, the view updates it causes and the render commit: the longest turn while switching tabs is held to the tap budget, and the longest while opening a workout to the hang budget. Screen opening counts frames dropped while switching tabs. A signpost per tap handler can narrow the tap number later.
- **The phone.** Simulator numbers are a regression alarm, not the truth. Before a TestFlight build, the logging flow is profiled on a real device.
- **The field.** MetricKit reports launch times, hangs and hitches from real use ([RFC 0006](0006-runtime-verification.md)).

What lint cannot check stays in `apps/ios/AGENTS.md`: if a feature seems to need a loading state, move the work earlier instead of showing one; when a budget fails, fix the code.

## Research

### Sources

1. [Miller 1968, Response time in man-computer conversational transactions](https://dl.acm.org/doi/10.1145/1476589.1476628). Peer-reviewed (AFIPS Fall Joint Computer Conference). The founding study of acceptable response times by kind of interaction.
2. [Nielsen 1993, updated 2014, Response times: the 3 important limits](https://www.nngroup.com/articles/response-times-3-important-limits/). Practitioner research summary. 0.1 s feels instantaneous, 1 s keeps the flow of thought, 10 s keeps attention.
3. [Apple, Understanding hangs in your app](https://developer.apple.com/documentation/xcode/understanding-hangs-in-your-app). Official docs. Delays become noticeable at about 50 to 100 ms of main-thread work; tools report from 250 ms.
4. [Forch et al. 2017, Characterizing latency perception thresholds in mouse-based interaction](https://link.springer.com/chapter/10.1007/978-3-319-58475-1_8). Peer-reviewed (HCI International). Experimental test of the 100 ms threshold.
5. [Apple, Improving app responsiveness](https://developer.apple.com/documentation/xcode/improving-app-responsiveness). Official docs. Keep synchronous work for an interaction under 100 ms; use the main thread only for the user interface.
6. [Kleppmann et al. 2019, Local-first software](https://www.inkandswitch.com/local-first/). Peer-reviewed (Onward! 2019). Seven ideals, the first being "no spinners": data on the device, the network optional.
7. [Apple, Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance). Official docs. The SwiftUI instrument flags body updates over 500 µs and over 1 ms.
8. [Artman, Scaling the Linear sync engine (Linear)](https://linear.app/blog/scaling-the-linear-sync-engine). Engineering report. A production app that keeps a local copy of the data and syncs changes in the background.
9. [WWDC 2019, Optimizing app launch](https://developer.apple.com/videos/play/wwdc2019/423/). Official video. Render the first frame within 400 ms.
10. [WWDC 2020, Eliminate animation hitches with XCTest](https://developer.apple.com/videos/play/wwdc2020/10077/). Official video. Hitch time ratio under 5 ms/s is good; 5 to 10 should be investigated; 10 or more needs immediate action.
11. [Apple, MetricKit](https://developer.apple.com/documentation/metrickit). Official docs. Field launch, hang and hitch metrics.

Source 2 summarises older research and is secondary for the numbers it quotes; one critic argues the commonly cited thresholds rest on little direct experiment, which is why source 4 is included. Source 8 was read through its summary and is self-reported.

### What we learned

1. Every source places "feels instant" at around a tenth of a second or less [1] [2] [4], and Apple's own thresholds are in the same range [3] [5].
2. Waiting on a network cannot meet that bound; keeping the user's data on the device can [6] [8].
3. Apple publishes concrete targets for launch, hitches, hangs and view-body cost [3] [7] [9] [10], and measures them in tests and in the field [11].
4. No source covers enforcing "no network in features" through module dependencies. That is this RFC applying [RFC 0002](0002-architecture.md)'s layering to a performance goal.

## Alternatives considered

- **Optimistic updates over a network-first design.** The screen shows the change immediately and rolls back if the request fails, without a local database. Simpler than an outbox. Not chosen because it still needs a connection to load anything, so a session started in a basement shows nothing.
- **CloudKit sync built into SwiftData.** Apple syncs the database between a user's devices with no server code. Not chosen because AI clients read and write through Topset's API, so the server must hold the data, and CloudKit would be a second, parallel copy.
- **A full CRDT sync engine.** Conflict-free replicated data types merge concurrent edits automatically [6]. Not chosen because a training log has one writer per record most of the time, and AI changes arrive as proposals; a CRDT would add complexity for conflicts that rarely happen.
- **Budgets on a real device in CI.** More realistic numbers. Not chosen now because device farms add cost and setup; the Simulator is a reliable regression alarm and the phone confirms feel.

## Tradeoffs and risks

- **Sync is the hard part.** Moving the network out of features moves its difficulty into `Store`: retries, ordering, conflicts and schema changes. That concentration is intended, and the conflict policy gets its own RFC.
- **Two copies of the data can disagree.** The server and phone can diverge while offline. Ids made on the phone and idempotent writes keep the common cases correct.
- **Simulator numbers vary between machines.** Budgets use medians and generous margins on CI, and real-device profiling before release.

Revisit if budgets are raised more often than lowered, or if the field data shows hangs the tests did not.
