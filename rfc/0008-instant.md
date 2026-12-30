# RFC 0008: Instant

Status: Accepted (11 Dec 2026). Part 7, motion, accepted 13 Dec 2026.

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

### Motion that fights the tap

An animation is part of a tap's answer, so it can make a fast tap feel slow or broken. Three practices cause most of the harm. Animations that run longer than the change needs make the lifter wait; interface motion is best kept between 100 and 500 ms, around 100 ms for small feedback such as a checkbox, with exits shorter than entries [[13]](#sources) [[14]](#sources). Two copies of the same thing cross-fading in different places, such as a folded row and an open card each drawing the exercise, look like the drawing jumps, because the eye tracks objects by continuity of motion [[15]](#sources) [[16]](#sources). And motion added to interactions that happen many times a session becomes a cost paid on every repeat [[12]](#sources) [[17]](#sources). Motion can also make people unwell: some people with vestibular disorders get dizziness, nausea or headaches from interface motion, which is why iOS has a Reduce Motion setting [[18]](#sources).

### Slowness that arrives one change at a time

No single change makes an app slow. Each adds a few milliseconds, and nobody notices until the app feels heavy. Without a number to fail against, there is nothing to stop the drift.

## Goals

1. **No tap waits for the network.** Every user action writes locally and updates the screen from that write. Checked structurally: only `Store` depends on `APIClient` ([RFC 0002](0002-architecture.md)).
2. **No spinners in features.** `ProgressView` appears in feature targets only in the named exceptions. Checked by lint.
3. **Every critical path has a budget.** Each row of the table in part 5 is in `perf-budgets.json` and has a test that measures it. A path without a test fails a check.
4. **Budgets only tighten.** Raising a budget is an edit to `perf-budgets.json` with a reason in the same change.
5. **Real use is measured.** Launch, hang and hitch metrics from the field reach the API and can be printed with one command.
6. **Every animation comes from a motion token.** A raw `withAnimation`, `.animation` or `.transition` outside the design system fails SwiftLint, and no token is longer than 0.5 s, which `pnpm gen` checks.

## Proposal

The parts are ordered by how deterministic they are. The structure comes first, because code that cannot be written cannot be slow. Lint comes next, then where work runs, then budgets measured by tests, then field data.

### 1. The phone answers first

Every tap writes to SwiftData, the on-device database, through `Store`, on the main actor, and SwiftUI updates the screen from that write in the same frame. The change is also appended to an **outbox**, a local queue of changes not yet sent. `Store` sends the outbox in the background whenever there is a connection, and applies what the server sends back.

Three rules make that safe:

- **Ids are made on the phone.** Every record gets its id when it is created on the device, so a set logged offline has its final id immediately and nothing needs renaming when it reaches the server.
- **Every write is idempotent.** Each outbox entry carries an idempotency key, so sending it twice, after a timeout or a crash, has the same effect as sending it once.
- **The user's own sets are never overwritten by an AI.** AI changes arrive as proposals the user accepts, never as direct edits.
- **No phone saves over another.** Each save of a workout names the revision it was made on, and the server refuses one made on an older copy. The phone then reads the stored workout, puts both sets of changes together and sends the result: a set logged on either phone stays, a change only one phone made stays, a set deleted on one goes unless the other changed it, and a workout finished on one is finished on both. Where both changed the numbers of the same set, the change that syncs last stays.

Production apps built this way keep a local copy of the user's data and apply changes to it immediately, syncing in the background [[8]](#sources).

### 2. Features cannot call the network

Feature targets do not list `APIClient` as a dependency, so a feature that tries to `await` a request does not compile ([RFC 0002](0002-architecture.md)). "Wait for the server, then update the screen" is not a pattern an agent can write by accident in a feature; it can only be written in `Store`, where it is visible and reviewed.

### 3. No spinners in features

A lint rule bans `ProgressView`, SwiftUI's spinner and progress bar, in feature targets ([RFC 0004](0004-lint.md)). Screens read local data, so there is nothing to wait for. The named exceptions are operations that genuinely depend on the network or take long by nature: signing in, exporting data, the first sync on a new device, connecting an AI client, and opening a friend's link or their program's. Signing in is one because an account cannot be created or opened offline. Opening a friend's link is one because who a link belongs to, and adding them, exist only on the server. Starting or accepting a challenge waits on the server too, for the same reason, but shows no spinner: it answers within 10 seconds or says the phone is offline. Each is listed in the lint config with its reason. The exceptions share one progress mark from the design system, `StackLoader`, so the rule covers it as well as `ProgressView`.

### 4. Where work runs

- **Done ahead of time.** Next targets are computed when a workout finishes. e1RM and personal records are computed as each set is logged. History and charts read stored per-session statistics, not raw sets.
- **Heavy work off the main thread.** Sync merges, imports and chart aggregation run in a plain actor with its own database context (never a `@ModelActor`, which SwiftData runs on the thread that calls it), and pass results back as identifiers or plain values ([RFC 0003](0003-types.md)). The main actor is for drawing and handling touches [[5]](#sources).
- **Pictures are measured ahead and redraw only what moves.** Anything a picture needs to know about its drawing, such as where a lifter's feet are, is a table in the bundle, never found by drawing it on the phone. When one part moves, such as a plate sliding onto the bar, the parts at rest are a layer of their own that stays as drawn.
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
- **Speed tests on a shared runner (15 Dec 2026).** A Swift test that times a path runs it once untimed, then several times, and compares the fastest run with the limit. The code's own cost is the floor of every run; CI's shared macOS runner pausing the test, and Swift Testing running other tests beside it on three cores, only add to a run, so a median or an average there measured the runner as often as the code and failed with no change to it. A regression in the code slows every run, the fastest too, so the guard holds. A test's setup saves its data as the app does: unsaved rows make every fetch check them in memory as well, a cost the app never pays. The API's sweep holds each route and tool to its p95 budget with the median of twenty calls: of twenty, the p95 is the second slowest, which on the shared runner measured the runner and the other test files sharing Postgres; production's p95 comes from the server's logs.
- **How the simulator measures (12 Dec 2026).** XCTest's own metrics report numbers a test cannot compare with a limit, so a debug build launched by `pnpm ios:perf` records them itself: milliseconds from process start to its first frame, to Home and to a resumed workout, and every frame shown late (from a display link). The tests take each path five times and compare the median with the limit they read from `perf-budgets.json` by id. Main-thread work is timed per turn of the main run loop, from waking to sleeping, which takes in a tap's handler, the view updates it causes and the render commit: the longest turn while switching tabs is held to the tap budget, and the longest while opening a workout to the hang budget. Screen opening counts frames dropped while switching tabs. A signpost per tap handler can narrow the tap number later.
- **The phone.** Simulator numbers are a regression alarm, not the truth. Before a TestFlight build, the logging flow is profiled on a real device.
- **The field.** MetricKit reports launch times, hangs and hitches from real use ([RFC 0006](0006-runtime-verification.md)).

What lint cannot check stays in `apps/ios/AGENTS.md`: if a feature seems to need a loading state, move the work earlier instead of showing one; when a budget fails, fix the code.

### 7. Motion

Motion is the last frame of a tap's answer, so it follows the same rule as the rest of this RFC: it never makes the lifter wait.

**One set of springs.** A spring is an animation modelled on a weight on a spring: it starts from whatever speed the view already has, so a tap that interrupts an animation redirects it instead of restarting it, and nothing waits for an animation to finish [[19]](#sources). SwiftUI, Apple's interface framework, has used springs as its default since iOS 17 and names two presets this design uses: `smooth`, with no bounce, and `snappy`, with a little [[19]](#sources) [[20]](#sources). The tokens live in `packages/tokens/tokens.json` beside the colours, and `pnpm gen` writes them to Swift as the `Motion` enum. A duration here is perceptual: about when the change looks finished.

| Token    | Spring | Seconds | For                                                                |
| -------- | ------ | ------- | ------------------------------------------------------------------ |
| `tap`    | snappy | 0.2     | A control answers: a check fills, a pill changes, a button presses |
| `fade`   | smooth | 0.2     | Text or an icon swaps in place, with no movement                   |
| `number` | smooth | 0.3     | Digits roll to a new value                                         |
| `enter`  | smooth | 0.3     | A toast, banner or dock arrives                                    |
| `exit`   | smooth | 0.2     | It leaves; shorter, because nobody waits for something to go       |
| `layout` | smooth | 0.35    | Something opens, folds, reorders or is inserted, and content moves |
| `weight` | snappy | 0.5     | Plates come off and go on in a picture as the weight changes       |
| `scroll` | smooth | 0.35    | The page scrolls itself to what opened, landing with the layout    |

The durations sit inside the 100 to 500 ms range the evidence supports, with small feedback shortest and exits shorter than entries [[13]](#sources) [[14]](#sources). Bounce stays low because exaggerated bounce reads as playful, not precise, and Apple advises caution above 0.4 [[19]](#sources).

**Rules.**

- **Animate state, not time.** Each animation is tied to the value that changed (`.motion(.layout, value: open)`) or to the write that changed it (`Motion.animate(.layout) { log.move(...) }`), never to a whole screen.
- **One view per thing.** Something that changes shape, like a lift folding into one line, stays the same view and changes its layout. Where two views must stand for one thing, such as a superset's folded and open forms, the shared parts are matched (`matchedGeometryEffect`, which moves one view into the other's place) so the drawing glides instead of cross-fading in two spots [[15]](#sources).
- **Fixed slots.** Icons, checks and chevrons sit in fixed-size frames, so swapping one never pushes the text beside it.
- **Numbers roll, never slide.** A changed number uses a numeric text transition, and digits are tabular so the width never jitters.
- **Repeated taps stay small.** Logging a set animates the check, the row and the next set's ring together for 0.2 s and moves nothing else; the haptic carries the rest [[12]](#sources) [[17]](#sources).
- **Content under bars stops at an edge.** On a screen whose title carries live text, such as the workout clock, scrolled content meets a hard edge under the bar instead of showing through behind the title.
- **No staging, no stagger.** Everything that a change moves moves together. Staggered starts did not help people track moving objects and sometimes hurt [[16]](#sources).
- **No motion that loops** while the lifter works, apart from the timers and the progress mark of part 3.

**Reduce Motion.** With the setting on, nothing slides, grows or scrolls by itself: `layout`, `weight` and `scroll` changes land at once, `enter` and `exit` become fades, and slides and pops become fades. `tap`, `fade` and `number` stay, because they move nothing across the screen. Information never travels by motion alone; the haptic and the state itself carry it [[12]](#sources) [[18]](#sources). The three entry points, `.motion(_:value:)`, `Motion.animate` and `.motionTransition`, apply this, so a screen cannot forget it.

**Enforcement.** A SwiftLint rule fails on `withAnimation`, `.animation(` and `.transition(` anywhere but the design system's motion file, and the tokens parser refuses a duration over 0.5 s or a curve other than `smooth` or `snappy`. Each screen in the sweep of [RFC 0006](0006-runtime-verification.md) already runs with Reduce Motion on.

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
12. [Apple, Human Interface Guidelines: Motion](https://developer.apple.com/design/human-interface-guidelines/motion). Official guidance. Add motion purposefully; make it optional with haptics as an alternative; keep feedback brief and precise; avoid motion on frequent interactions; let people cancel it.
13. [Nielsen Norman Group, Executing UX animations: duration and motion characteristics](https://www.nngroup.com/articles/animation-duration/). Practitioner research. Most interface animations 100 to 400 ms, about 100 ms for small feedback, 200 to 300 ms for large changes, entries longer than exits; 500 ms starts to drag.
14. [Google, Material Design: duration and easing](https://m1.material.io/motion/duration-easing.html). Official design system documentation. Mobile transitions about 300 ms, entering 225 ms, leaving 195 ms; over 400 ms feels slow.
15. [Heer and Robertson 2007, Animated transitions in statistical data graphics](https://homes.cs.washington.edu/~jheer/files/2007-AnimatedTrans-InfoVis.pdf). Peer-reviewed (IEEE InfoVis). Animated transitions beat static ones for tracking objects through a change; simple transitions beat elaborate multi-stage ones.
16. [Chevalier, Dragicevic and Franconeri 2014, The not-so-staggering effect of staggered animated transitions on visual tracking](https://visualcognition.psych.northwestern.edu/publications/ChevalierDragicevicFranconeri2014.pdf). Peer-reviewed (IEEE InfoVis). Staggering start times gave negligible or negative tracking benefit, losing predictability and common motion.
17. [Freiberg, Invisible details of interaction design](https://rauno.me/craft/interaction-design). Engineering report. Repeated animations on frequent actions become a cognitive cost; removing motion from core keyboard interactions made a tool feel faster; good motion is interruptible.
18. [W3C, Understanding WCAG 2.3.3: Animation from interactions](https://www.w3.org/WAI/WCAG21/Understanding/animation-from-interactions). Specification guidance. Motion triggered by interaction can cause dizziness, nausea and headaches for people with vestibular disorders; it should be possible to turn off non-essential motion.
19. [WWDC 2023, Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/). Official video. Springs keep velocity when retargeted, are SwiftUI's default animation, are set by perceptual duration and bounce; bounce 0 is the versatile default, be cautious above 0.4.
20. [Apple, SwiftUI Animation](https://developer.apple.com/documentation/swiftui/animation). Official docs. The `smooth` (no bounce) and `snappy` (small bounce) presets and their tunable durations.

Source 2 summarises older research and is secondary for the numbers it quotes; one critic argues the commonly cited thresholds rest on little direct experiment, which is why source 4 is included. Source 8 was read through its summary and is self-reported. Sources 13 and 14 are guidance distilled from practice, not experiments; they agree with each other on ranges. Sources 15 and 16 study charts with many moving marks, a harder tracking task than a phone screen, and used durations of one second or more; they inform how things move, not how long. Source 17 is one practitioner's report. Source 19 and 20 cover iOS 17 and later; Topset targets iOS 26.

### What we learned

1. Every source places "feels instant" at around a tenth of a second or less [1] [2] [4], and Apple's own thresholds are in the same range [3] [5].
2. Waiting on a network cannot meet that bound; keeping the user's data on the device can [6] [8].
3. Apple publishes concrete targets for launch, hitches, hangs and view-body cost [3] [7] [9] [10], and measures them in tests and in the field [11].
4. No source covers enforcing "no network in features" through module dependencies. That is this RFC applying [RFC 0002](0002-architecture.md)'s layering to a performance goal.
5. Interface motion should be short, with small feedback shortest and exits shorter than entries [13] [14]; brief, interruptible, and absent from frequent interactions where it adds nothing [12] [17]. Springs give interruptibility for free [19].
6. Continuity is what lets the eye follow a change: animated beats static, simple beats staged, and stagger does not help [15] [16]. Two copies of one object cross-fading break that continuity.
7. Motion must be optional for people it makes unwell, with information carried another way [12] [18].

## Alternatives considered

- **Optimistic updates over a network-first design.** The screen shows the change immediately and rolls back if the request fails, without a local database. Simpler than an outbox. Not chosen because it still needs a connection to load anything, so a session started in a basement shows nothing.
- **CloudKit sync built into SwiftData.** Apple syncs the database between a user's devices with no server code. Not chosen because AI clients read and write through Topset's API, so the server must hold the data, and CloudKit would be a second, parallel copy.
- **A full CRDT sync engine.** Conflict-free replicated data types merge concurrent edits automatically [6]. Not chosen because a training log has one writer per record most of the time, and AI changes arrive as proposals; a CRDT would add complexity for conflicts that rarely happen.
- **No motion at all.** Instant state changes are the fastest possible answer and suit keyboard-driven tools [17]. Not chosen because on a phone, layout that jumps without motion loses the lifter's place, and animated transitions measurably help people follow a change [15]; Reduce Motion gives this option to anyone who wants it.
- **Per-screen animation values.** Each screen tunes its own curves. Not chosen because that is how the app came to use five different curves with no Reduce Motion handling; one table is easier to keep consistent and to lint.
- **Budgets on a real device in CI.** More realistic numbers. Not chosen now because device farms add cost and setup; the Simulator is a reliable regression alarm and the phone confirms feel.

## Tradeoffs and risks

- **Sync is the hard part.** Moving the network out of features moves its difficulty into `Store`: retries, ordering, conflicts and schema changes. That concentration is intended, and no feature has a conflict policy of its own.
- **Two copies of the data can disagree.** The server and phone can diverge while offline. Ids made on the phone and idempotent writes keep the common cases correct.
- **Simulator numbers vary between machines.** Budgets use medians and generous margins on CI, and real-device profiling before release.

Revisit if budgets are raised more often than lowered, or if the field data shows hangs the tests did not.
