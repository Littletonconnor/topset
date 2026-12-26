# RFC 0006: Runtime verification

Status: Accepted (11 Dec 2026).

## Summary

Runtime verification checks a program by running it and watching what it does. Types, lint and tests check the code; none of them launch the real app on a real (simulated) phone with real data, or call the real server the way an AI client does. A change can compile, pass lint and pass every test, and still show white text on white in dark mode, clip a label at the largest text size, hang when a screen opens, or return an MCP response that Claude cannot parse. Agents have been observed declaring features finished that did not work end to end, and giving them a way to drive the product fixed most of it [[1]](#sources).

In this repository runtime verification also does a second job. The reviewer does not read Swift, so for every change to the app, the evidence a reviewer can check is what the app looks like and how it behaves. This RFC makes both halves of the product easy for an agent to start and read, opens every screen of the app and calls every tool of the API on every change, holds appearance to reviewed baselines for shared components, has the agent drive what it changed and redraw its frame on the design canvas, and keeps watching after release.

## What runtime verification is

In the research literature, runtime verification is checking whether a run of a system satisfies or violates a correctness property [[2]](#sources). It watches one run, including everything the code depends on: the operating system, the frameworks, the build, the data and the network. It can show a property is broken on a run; it cannot prove it holds on every run. So the runs have to be chosen to cover every screen and every tool, in every configuration that changes how they behave.

## Problem

### Agents cannot see what they built

An agent edits SwiftUI code without seeing the screen. Unless it can build, launch, navigate and screenshot the app, and read the app's log as text, it reports a screen as finished on the strength of the code alone.

### Failures that exist only at runtime

Many iOS failures appear only when the app runs: SwiftUI's runtime warnings (shown in purple in Xcode, such as state changed during a view update), main-thread hangs, layout that clips text at large accessibility sizes, insufficient contrast in one colour scheme, controls too small to tap, and missing accessibility labels. On the API side: a tool whose output does not match its declared schema, a route that leaks another user's data, or a tool that answers too slowly for an AI client's timeout.

### Checking one screen in one state

Agents check the screen they changed, in the configuration they happen to run. Topset supports light and dark, every Dynamic Type size (the user's chosen text size, which on iOS ranges up to very large accessibility sizes), and reduced motion. A change to a shared component breaks screens nobody opened.

### Accessibility judged by eye

Contrast, hit areas and labels cannot be judged reliably from a screenshot. Apple's accessibility audit, run inside a UI test, checks contrast, element detection, hit regions, element descriptions, Dynamic Type support, clipped text and traits, and fails the test on any issue [[3]](#sources).

### The phone is the only full test

Some features cannot be checked off a real device: HealthKit data from a watch, haptics, the feel of a gesture, and real-world speed. A process that pretends otherwise ships them unchecked.

## Goals

1. **Both halves are one command away.** An agent can start the API, build and launch the app in the Simulator with seeded data, and read both logs as text, without a person.
2. **Every screen is opened before every merge.** Each screen opens in light and dark, at the default and the largest accessibility text size, with no runtime warnings in the log, no accessibility audit issues and no load over its budget. Any one fails the change.
3. **Every tool and route is called before every merge.** Each MCP tool and REST route is called over real HTTP against seeded Postgres, with and without its scope, and its output is parsed with its schema.
4. **No screen or tool is missed.** The lists the sweeps use come from the same source as the app's screens and the server's registry. A screen or tool the sweep does not cover fails a check.
5. **Shared components do not change appearance silently.** Design system components are compared with reviewed baselines on a pinned simulator and OS.
6. **Every user-facing change comes with evidence.** The change description links each changed screen's frame on the design canvas, redrawn to match the code, and includes the result of each changed tool called through the local server.
7. **Production is watched.** Hangs, launch times and crashes from real use reach the API, and a scheduled probe calls the live MCP server.

## Proposal

The parts are ordered by how deterministic they are: an app that reports its own errors, then the two sweeps that run on every change, then baselines, then the agent driving its change, then production.

### 1. A running product that reports its own errors

- **API.** `pnpm dev` starts Postgres, applies migrations, loads seed data and serves the REST API and MCP server on a free port it prints. Logs are JSON lines in `.logs/api.log`.
- **App.** `pnpm ios:run --seed week3` builds the app, boots a pinned Simulator, installs it, and launches it with a seed and a fixed clock passed as launch arguments, pointed at the local API. `pnpm ios:logs` streams the app's log as text.
- **One logger.** The app logs only through `Logger`, Apple's structured logging API, under one subsystem name, so its log can be filtered from the system's ([RFC 0004](0004-lint.md) bans `print`).
- **Agents drive the Simulator.** XcodeBuildMCP, an open-source MCP server, gives agents tools to build, launch, tap, read the accessibility tree and take screenshots of the Simulator without Xcode open [[4]](#sources). It is configured in the repository's `.mcp.json`, pinned to one release, with its error telemetry turned off (`MOBILEBUILDMCP_SENTRY_DISABLED`; the project now ships as the `mobilebuildmcp` npm package). Xcode 26.3 and later also expose Xcode itself to agents over MCP [[5]](#sources), which suits a session on the Mac with Xcode open; it is optional, because it needs the Xcode app running.
- **Fail loudly in development.** Debug builds run with Swift's runtime concurrency checks and the Main Thread Checker on, and the `Store` tests run once per CI build under Thread Sanitizer, which detects data races at runtime that slipped past the compiler.

### 2. The screen sweep

One UI test opens every screen of the app.

- **The list is derived.** `AppFeature` defines a `Screen` enum listing every screen and conforms it to `CaseIterable`, which gives Swift code a list of every case. The sweep loops over that list, so a new screen is swept the day it exists. The structure check fails if a file named `*Screen.swift` has no case.
- **Each screen opens directly** through a deep link with a seed and a fixed clock, such as `topset://screen/logging?seed=week3&now=2026-12-02T18:00`, so every run sees the same data.
- **Each screen runs** in light and dark, at the default and the largest accessibility text size, and with reduced motion where it animates.
- **It fails on** any issue from `performAccessibilityAudit` [[3]](#sources), any SwiftUI runtime warning or error-level entry in the app's log, and any screen whose load signpost passes its budget ([RFC 0008](0008-instant.md)).
- **It saves a screenshot** of every screen and configuration to `artifacts/screens/`. CI attaches them to the pull request, so the reviewer flips through the change on a phone.
- **How it is built (12 Dec 2026).** The sweep is the `TopsetUITests` target, run by `pnpm ios:sweep`. Each launch passes launch arguments a debug build reads: the screen, the seed, an empty phone (`-TopsetFresh`, because a UI test cannot delete the app) and the appearance (`-TopsetAppearance`, because the simulator's own setting is ignored when tests run from the command line), plus the system's text size argument. Screens come from the same names the screenshot tour uses, listed once in the test target. Screenshots are kept in the test results and copied to `build/sweep`. After the tests, the app's log since the start of the run must hold no error or fault.
- **Rollout.** The sweep runs by hand on a Mac and does not block merging. Its nightly CI run was removed on 15 Dec 2026: it took over an hour on two macOS runners and failed most nights. Once it comes back clean by hand, it can join the iOS check.

### 3. The tool sweep

The API's equivalent. MCP tools are a product surface: an AI client is a user.

- **The list is derived** from the MCP tool registry and the route table. A test fails naming any tool or route without a fixture.
- **Each tool is called** through the official MCP client over HTTP, with real OAuth scopes, against seeded Postgres. Its output must parse with its output schema.
- **It fails on** any error-level log entry, any write without a change-log entry, any AI write that skips a proposal, any response over its latency budget, and any tool description that breaks the voice rules (pounds only, RPE from 6 to 10).
- **Scopes are checked.** Each tool is also called without its scope and must refuse.

### 4. Visual baselines for shared components

Design system components (buttons, set rows, cards, the RPE strip) are rendered in each state and compared pixel by pixel with committed reference images, on one pinned simulator and OS version, because rendering differs between OS versions. Only components get baselines: a whole-screen baseline changes with every content edit and teaches reviewers to approve diffs unread. Updating a baseline is an explicit command whose before and after images appear in review.

The components are listed once, in `DesignSystem`'s component gallery, which is also its preview. The baseline test renders each entry offscreen at 2x in light and dark and fails when more than 0.1% of pixels differ by more than 2 in any channel. A missing baseline is recorded and passes, because only a Mac can draw the first one and failing broke main for each new component; CI prints new and differing images in its log so they can be reviewed and committed. Updating one means deleting its image in the change that redraws the component. Glass controls are left out, because offscreen rendering does not draw glass.

### 5. The agent drives its change and keeps evidence

Before saying a change is done, the agent:

- **For a screen change:** launches the app with a seed, navigates to each changed screen through the Simulator, performs the change's main interaction, reads the log, and redraws the screen's frame on the design canvas. Photos of the app are not taken for a pull request (Connor, 26 Dec 2026): they hold up the Mac runners and go out of date.
- **For an MCP or API change:** connects to the local server as an AI client and calls each changed tool, pasting the request and result.
- **Lists what only a phone can confirm.** The pull request template has a "Needs your phone" section for HealthKit data, haptics, the Live Activity on the Lock Screen, real-world speed and feel.

### 6. Verification after release

- **Field metrics.** MetricKit, Apple's on-device metrics framework, delivers launch times, hang and hitch rates, and crash and hang diagnostics from real use once a day [[6]](#sources). The app sends them to the API, and `pnpm perf:field` prints them, so an agent investigating "it felt slow" starts from real numbers.
- **A scheduled probe** connects to the live MCP server as a test athlete and reads a program, so a broken server is noticed before an AI client notices it.

## Research

### Sources

1. [Young 2025, Effective harnesses for long-running agents (Anthropic)](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents). Industry report. Agents marked features done without end-to-end checks; giving them a way to drive the product fixed it.
2. [Leucker and Schallhart 2009, A brief account of runtime verification](https://doi.org/10.1016/j.jlap.2008.08.004). Peer-reviewed (JLAP). Runtime verification checks whether a run satisfies or violates a correctness property.
3. [WWDC 2023, Perform accessibility audits for your app](https://developer.apple.com/videos/play/wwdc2023/10035/). Official video. `performAccessibilityAudit` in UI tests; audit types for contrast, hit region, Dynamic Type, clipped text and more; the test fails on issues.
4. [XcodeBuildMCP](https://github.com/getsentry/XcodeBuildMCP). Official repository. MCP server to build, run, inspect and screenshot apps in the Simulator; error telemetry can be disabled.
5. [InfoQ 2026, Xcode 26.3 brings agentic coding](https://www.infoq.com/news/2026/02/xcode-26-3-agentic-coding). Secondary news report. Xcode exposes its own tools to external agents over MCP.
6. [Apple, MetricKit](https://developer.apple.com/documentation/metrickit). Official docs. On-device launch, hang, hitch and crash metrics and diagnostics.
7. [Apple, Understanding hangs in your app](https://developer.apple.com/documentation/xcode/understanding-hangs-in-your-app). Official docs. Hangs come from long main-thread work; tools report them from 250 ms.
8. [Software Engineering at Google, ch. 14: Larger testing](https://abseil.io/resources/swe-book/html/ch14.html). Industry book. Larger tests and production probing catch what unit tests cannot; screenshot diffs need human review.
9. [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing). Official repository. Reference-image comparisons for SwiftUI views, sensitive to device and OS.

Source 5 is secondary; source 4 was read through its README and its maintainer's announcement.

### What we learned

1. Static checks do not show that a product works; driving it does [1] [8].
2. Runtime verification proves properties of the runs it watches [2], so the runs must be enumerated from the product's own lists.
3. Apple's accessibility audit turns accessibility into a failing test [3].
4. Agent tooling for the Simulator exists both from Apple and from the community [4] [5]; the community tool runs headless, which CI and cloud-triggered work need.
5. Field metrics are the only measure of real-world feel short of the phone itself [6] [7].
6. Image baselines depend on the rendering environment and need human review [8] [9], which is why this RFC limits them to components.

## Alternatives considered

- **Screenshot baselines for every screen.** Catches any visual change. Not chosen because content and seed changes would change baselines on most pull requests, and reviewers would learn to approve them unread.
- **Rely on SwiftUI previews.** Fast and built into Xcode. Not chosen because previews run outside the real app, with no navigation, real data or accessibility audit, and are not available to a headless agent.
- **Apple's Xcode MCP server only.** First-party. Not chosen as the only route because it requires the Xcode app running with the project open [5], which CI and headless sessions do not have.
- **A third-party crash reporting service.** Richer dashboards. Not chosen for now because MetricKit covers crashes, hangs and launches with no new dependency; revisit when there are users other than the maintainer.

## Tradeoffs and risks

- **The sweep is slow.** Every screen in four configurations takes minutes on a Mac. It runs in `verify` only when iOS code or its inputs changed.
- **The Simulator is not a phone.** Performance numbers from it are a regression alarm, not the truth, and some features do not work in it. The "Needs your phone" section makes that gap explicit.
- **Audit false positives.** The audit occasionally flags an intended design. Each exception is filtered by element and issue type in one place, with a reason.

Revisit if Apple ships a supported headless agent interface, or if the sweep's run time starts to slow pull requests noticeably.
