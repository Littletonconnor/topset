# RFC 0015: Crash reporting and logging

Status: Accepted (12 Dec 2026). Extended to the API and to log guardrails (parts 7 and 8), 12 Dec 2026. Logging standard, request event and phone timings (parts 3, 4, 6 and 7), 23 Dec 2026. Slow moments on every screen (parts 3 and 6), 28 Dec 2026.

## Summary

A crash on a tester's phone is only fixable once someone can see where in the code it happened. Today that knowledge reaches the repository as a description typed by the person who saw the crash, which loses the stack trace, the build and the device, and which an agent cannot act on without asking follow-up questions.

This RFC adds Sentry's Apple SDK to the iPhone app, started first at launch in release builds, so every crash, app hang and out-of-memory termination is sent to one Sentry project with its stack trace, build number and device. Failures the app survives, such as a save that did not stick or a change the server refused, are sent as they happen, launches and screens are traced, so slow starts and dropped frames show up too, and the app logs what the lifter did in a fixed, searchable shape, so every report arrives with the steps before it. The TestFlight workflow uploads the build's debug symbols to the same project, so the stack trace shows function names, files and lines instead of memory addresses. Reports carry nothing that identifies the lifter and no training data. The free Developer plan covers the expected volume.

The API and MCP server report to a second Sentry project under the same rules (part 7), and lint and repository checks make every new catch report its error and every new log line keep the shape below (part 8), so logs ship with the code instead of being added after a failure nobody could see.

Logs are held to the same bar as crashes. For any request, sync or tap that went wrong or felt slow, one search should say what happened, where and why, without a word that identifies the lifter. Part 4 is the standard every line is written to, part 7 the one event each request leaves, and part 6 the checks a review of the logs runs.

## Problem

Crashes are diagnosed from their stack trace. In an industrial study of crash-report mining over 18 months, developers ranked stack-trace samples as the most useful information when fixing a crash, ahead of the affected URLs, report ids and user lists; the files a fix changed appeared in the top five suggested by the stack about 96% of the time [[1]](#sources). A large study of Android crash stacks found that the exceptions behind crashes cluster in a few kinds and a few library calls [[2]](#sources), which is the pattern grouping by stack trace exploits.

### Crashes reach the repository as prose

When a tester describes a crash in words, the trace, the build, the iOS version and how often it happens are lost. An agent then has to reproduce the crash before it can fix it, and about 28% of crashes in the study above could not be reproduced at all [[1]](#sources). What changes: the report reaches a place an agent can read, with the trace attached, without the tester doing anything.

### Apple's own crash reports are out of reach of agents

TestFlight collects crash reports from every tester, whatever their device's analytics setting, and shows them in Xcode's Crashes organizer [[3]](#sources). That organizer is an app on a Mac; there is no route from it to a cloud agent, and it does not report app hangs that end without a crash in a form that groups them with their cause. What changes: reports land in a service with an API and an MCP server.

### An unsymbolicated report is rarely useful

A release build's binary carries almost none of its function names. They live in a separate debug symbol file (a dSYM, the Apple equivalent of a JavaScript source map), matched to the binary by a build UUID. Without it, each frame of a stack trace is a hexadecimal address, and Apple's own guidance is that "an unsymbolicated crash report is rarely useful" [[4]](#sources). Symbols are needed for every build shipped, kept for as long as its crashes arrive [[5]](#sources). What changes: the workflow that builds the app uploads its symbols, so no build ships without them.

### Hangs and memory kills look like nothing happened

Topset's budgets forbid main-thread hangs of 250 ms or more ([RFC 0008](0008-instant.md)). A hang that the lifter ends by swiping the app away, and a termination by the system for using too much memory, leave no crash report on the phone. Sentry's SDK reports the first as an app hang, with the main thread's stack, once the main thread has been blocked for a set time (two seconds by default), and separates hangs that block every frame from those that still draw some [[6]](#sources). It infers the second at the next launch, as a watchdog termination [[7]](#sources).

### Failures the app survives are only in the phone's log

The app catches most of its failures: a database save, a sync request the server refuses, a stored record that no longer decodes. Each is written to the phone's system log and the app carries on, so the lifter sees stale data or a change that never syncs, and nobody else sees anything. The log stays on the phone. What changes: each such failure is sent as it happens, with where it happened and what kind of error it was.

### The server's failures stay in a log nobody reads

The API answers the app and every connected AI. An unhandled error in a route is written to Railway's log and answered with a 500; an error thrown inside an MCP tool is turned into an error reply by the MCP library and never reaches the route's error handler at all. Railway keeps the log, but nothing groups, counts or announces it, so a tool that fails for every AI looks, from the repository, like a tool that works. What changes: the API sends its errors and logs to Sentry with the same privacy rules as the app.

### Logs written after the fact miss the failure that needed them

A study of logging in four large open-source projects found that developers change a large share of log statements after first writing them, as afterthoughts, often to add the variable a failure needed [[16]](#sources). An industrial study found that catch blocks are among the places developers log most, because that is where a failure is known [[17]](#sources). A study of catastrophic failures in distributed systems found that almost all (92%) came from wrong handling of errors the code had already caught, many of them in handlers that were empty or only logged [[18]](#sources). What changes: a catch that swallows an error, and a log line that would leak the lifter's data, fail the build.

### A stack trace says where, not what the lifter was doing

A trace shows the code that failed but not the steps that led there: whether a workout was open, whether sync had just run, which screen was up. Without them, a bug that depends on order cannot be reproduced. Free-text logs written ad hoc do not fix this, because each one phrases its event differently and none can be counted or searched by value. What changes: the app records its main steps as structured logs that follow one set of rules.

## Goals

1. **Every release-build crash reaches Sentry.** A crash in a TestFlight build appears as a Sentry issue on the app's next launch. Checked by a deliberate crash in a TestFlight build during setup.
2. **Every stack trace is readable.** Frames in Topset's code show function, file and line. Checked on the same deliberate crash, and by the TestFlight job's log line "uploaded debug symbols to Sentry".
3. **Hangs and memory kills are reported too.** A freeze of 250 ms or more arrives with the code that ran all through it, and hangs that ended the app and watchdog terminations arrive at the next launch. Checked by `StallLooksTests`, which freezes an app on purpose and reads the function's name back, and by the issue types in Sentry.
4. **Survived failures are reported as they happen.** Every caught failure in the store, sync and export reaches Sentry once per launch, titled by its kind and where it happened, and normal conditions (no network, an expired sign-in) do not. Checked by `DiagnosticsTests`.
5. **Launches and taps are timed.** Each launch logs its steps, each tap is timed, and a freeze says which screen it was on and what came before it. Checked in Sentry's logs and performance view.
6. **Every report arrives with what the lifter was doing.** App, navigation, workout and sync steps arrive as searchable logs and as breadcrumbs on each event. Checked in Sentry's logs view, and by the types that keep messages literal.
7. **The API's failures reach Sentry.** An unhandled route error and an error thrown in an MCP tool each arrive as a Sentry issue, and every API log line arrives as a Sentry log, once `SENTRY_DSN` is set. Each request ends in one line that explains it. Checked by `crashReporting.test.ts`, `log.test.ts` and `requestLog.test.ts`, and in Sentry after a deploy.
8. **New code cannot skip its log.** A catch that drops an error, or a log field that names the lifter's data, fails `pnpm verify`. Checked by the tests of `log-shape`, `caught-errors` and `checkSwiftDiagnostics`.
9. **Nothing but an account id names the lifter.** Reports carry the Topset account id once the lifter signs in, and no name, email, IP address, screenshot, view hierarchy, request URL or training data. Checked by `CrashReportingTests`, which pins every one of these settings, and by `crashReporting.test.ts`.
10. **Free.** Volume stays inside the Developer plan's 5,000 errors, 5 million spans and 5 GB of logs a month [[8]](#sources). Checked in Sentry's usage page.

## Proposal

The parts are ordered by what each one makes possible: without capture there is nothing to read, without symbols the capture is rarely useful, and the privacy settings bound both.

### 1. Capture in release builds

The app depends on Sentry's prebuilt `Sentry.xcframework` from a `sentry-cocoa` release, declared in Swift Package Manager (Swift's package manager, the equivalent of an npm dependency) as a binary target pinned by version and checksum. It is the same framework `sentry-cocoa`'s `Sentry` product points at; naming it directly spares every build a clone of `sentry-cocoa`'s repository, about a gigabyte that each CI run had to fetch or restore before compiling. The framework is static and partly C++, so each target that links it links the C++ runtime too. Two targets link it: `AppFeature`, because `AppScene` in that target is where the app starts, and `Widgets`, because the widget extension is a process of its own that the app's reporting never sees. No feature target can call it.

`CrashReporting.start()` is the first line of `AppScene.init`, before the database opens, so a crash while opening it is caught. It does nothing in Debug builds, which run in the Simulator and under Xcode's debugger, where the crash is already visible. In release builds it starts the SDK with the project's DSN (a client key that can send events to one project and read nothing, so it ships in the app's source). When the DSN is empty, reporting stays off.

The widget extension starts Sentry itself, in `TopsetWidgetBundle.init` through `WidgetCrashReporting.start()`, once per process and in release builds only. It reports crashes and nothing else: Sentry advises against app hang tracking in widgets and Live Activities, where it reports false hangs, and watchdog terminations and launch traces belong to an app's lifecycle. It sends to the same project with the same DSN, kept in `CrashReportingKey` in `Activities`, which both processes link, and the same privacy settings; it asks the App Store for its environment the way the app does.

TestFlight and the App Store ship the same binary, so the environment is decided at run time. Reporting starts with the environment the previous launch learned, or `testflight` on the first launch. Right after, off the main thread, it asks StoreKit's `AppTransaction` where the build came from: `sandbox` is TestFlight and reports as `testflight`, `production` is the App Store, and `xcode` reports as `development`. It sets that on the reporting scope and keeps it for the next launch. Starting the SDK is timed, and the time goes out as a `crash reporting started` note with `ms`, beside Sentry's own app-start trace, so its cost against the 400 ms first-frame budget is read from real launches. TestFlight builds offer "Send a test crash" under About Topset, which ends the app through `SentrySDK.crash()`; it proves a crash arrives with Topset's frames and is never shown in an App Store build.

The SDK installs a crash handler, records a crash to disk, and sends it on the next launch [[5]](#sources). App hang tracking and watchdog termination tracking are on by default and kept on [[6]](#sources) [[7]](#sources). The SDK's hang report is used only for a hang the app never came out of: it looks at the main thread once, and one look is often at iOS's own code, which explains nothing. It counts after a full second, and is not sent from a launch nobody saw: iOS also starts the app unseen, as when Health hands over a run. Every shorter freeze is reported by `SlowWatch` (part 4). The SDK names each release after the bundle id, version and build number, so `app.topset.Topset@0.1+42.1` is TestFlight build 42.1, the number the TestFlight workflow comments on each pull request.

### 2. Symbols uploaded by the TestFlight workflow

After `apps/ios/scripts/testflight.sh` uploads the build to App Store Connect, it uploads the archive's dSYMs to Sentry with `sentry-cli debug-files upload --include-sources` [[5]](#sources). `--include-sources` also uploads the lines of Topset's code around each frame, so an issue shows the code that crashed; the repository is public, so this reveals nothing new. The CLI is a single binary downloaded from its GitHub release at a pinned version and checked against its SHA-256 before it runs, the same way SwiftLint is installed.

The upload needs `SENTRY_AUTH_TOKEN`, an organization token stored as a GitHub Actions secret. Without it, or when the upload fails, the script prints a warning and the build still reaches TestFlight: an unreadable report is worse than a readable one, but better than no build.

### 3. Survived failures

`Store` holds `Diagnostics`, the one place app code tells crash reporting what happened. Every catch site in the store, sync and export calls `Diagnostics.report(error, area:)` next to its log line. It turns the error into an issue that names the area (such as `sync.putSession`), the error's type and case, and its HTTP status or error code. For a decoding error it adds the path of keys to the field that failed, which names fields and never their values. It never keeps the error's message, because a server's validation message or a system error can quote the lifter's data. Normal conditions never become issues: no network, a cancelled task, an expired sign-in. All but the cancelled task go out as an `expected failure` note with the area and code, so a normal condition that climbs can be seen. Each issue is sent once per launch, so a sync retry loop or a list that redraws a broken record cannot spend the quota.

`Store` cannot import the SDK, which only `AppFeature` links, so `AppFeature` installs a sink into `Diagnostics` at launch. The sink sends each issue as an error event whose fingerprint (the key Sentry groups events by) is its area, kind and code, so one defect is one Sentry issue however often it happens.

A failure the code can carry on from, such as a read that falls back to an empty list, is written `Diagnostics.attempt { try … }`. It answers nil like `try?` and reports the error, with the file as its area. A record from the server the app cannot read is left out of the list and reported by count.

Performance tracing is on for every session: the SDK times each tap [[11]](#sources). Its screen and file tracing stay off: they patch every view controller and file read while the app launches, and a month of SwiftUI screens sent no app start or screen trace. Its database tracing stays off too: it writes down the main thread's whole stack at each read, so a tap that reads a lot waits for the tracing as well. The app times its own launch steps instead (part 7). Network spans stay off, for the reason in part 5.

Five more things measure speed on lifters' own phones:

- `Diagnostics.timing` times what a lifter waits for: starting, resuming and finishing a workout, logging a set, opening the app, a tab, a page or a sheet, and the server's answer where a loader waits for it. Each is a note with `ms`, and one over its budget ([RFC 0008](0008-instant.md)) also says `slow` and raises a warning issue, once per launch. `tags[slow,boolean]:true` in the logs is every slow moment, whatever it was.
- `ReturnWatch` times coming back to Topset step by step ("came back"), because the SDK's hang report looks away until the app is active, after most of that wait. iOS plays its own animation first, with Topset idle: `system_ms` is that part, `system_busy_ms` how much of it the main thread worked, and only the rest counts against the budget.
- `SlowWatch` times every turn of the main thread while the app is in use, so a screen nobody thought to time is covered too. One of 250 ms or more is a "screen froze" note, and a warning issue for that screen unless a timed wait already told of it. It says whether the screen was `opening`, or how long it had been in use (`since_shown_ms`), how much of it the main thread ran for rather than waited (`worked_ms`), and the `last_step` before it, by that note's own phrase. When the lifter leaves a screen, one "screen left" log says how it ran: `stutters` (turns of 50 ms or more), `longest_ms` and `late_ms_per_second`, the main thread's part of Apple's hitch ratio. The screen is a name from the code, and `low_power` and `hot` say when iOS itself was slowing the phone.
- `StallLooks` says what caused it. Once one turn of the main thread has gone on for 50 ms, a second thread looks at the calls it is in every 10 ms until the turn ends. Every slow warning, of a freeze or a timed wait, carries the paths most of those looks shared as its threads, the first named "main thread, 62% of the wait", and how many `looks` there were. None means the main thread was free, and the wait was for iOS, the disk or the server. A smooth screen is never looked at.
- Every request to the API is a note naming the endpoint in the contract, never the address, with its `ms`, `status` or `network_code`, and the `request_ref` the server logs too (part 7).
- Apple's MetricKit hands the app a daily summary of launch time, hangs, scrolling hitches, memory, CPU, disk and network use, and why the app was closed. The SDK forwards those figures and Apple's reports of heavy CPU use, disk writes and slow launches.

### 4. Logs of what the app did, and how to write them

A crash or issue says where the code failed; logs say what the lifter was doing when it did. `Diagnostics.note` records one step: the app opened or went to the background, a tab or sheet was shown, a workout started, a set was logged, a workout finished, a sync run ended. The sink sends each note as a Sentry log, searchable by its attributes [[12]](#sources), and adds it as a breadcrumb (one of the steps an event arrives with), so every crash and issue carries the trail before it.

#### The standard

Most logs are written for the person writing them: thin lines that say what the code is doing, which someone later has to find and join. The standard here is the opposite, one event rich in context for each thing that happened [[20]](#sources):

| Principle                                                          | In Topset                                                                                                                                                                   |
| ------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| One wide event per unit of work, built as it runs, sent at the end | Each API request ends in one `request` line; in the app, each sync run and each finished action is that event. A new fact joins the event and never gets a line of its own. |
| Say what happened, with its context                                | Which tool or route, app or AI, the outcome, the refusal code, how many rows, how long. Never "entering function".                                                          |
| Many fields, named the same everywhere                             | snake_case with the unit in the key (`ms`, `db_ms`, `rest_seconds`), and one name for one thing in the app and the API.                                                     |
| Values to search and count                                         | The message is a fixed phrase and every value is a field, so "p95 of logging a set, by build" is a query and not a text search.                                             |
| Keep every error and every slow request                            | Nothing is sampled, because the traffic is small. If the quota ever bites, ordinary successes go first and failures never do.                                               |
| Instrument on purpose                                              | What Sentry collects by itself is the floor. It cannot know an outcome that only Topset's code knows.                                                                       |

The source's most useful field is the user's id. Every event carries the lifter's Topset account id once they sign in, and nothing else that names them. It means nothing outside Topset's database, and it lets one search follow one lifter across phone, server and AI. Crash reporting adds it to what it sends; no log call names it, and the server's own output leaves it out. Two random references do the rest: `request_ref`, made fresh for each request, joins a failure on the phone to the server's line and means nothing afterwards, and the SDK's random number per install stands in for the id until the lifter signs in.

What never leaves the phone or the server: names, emails, record ids, tokens, IP addresses, request paths and bodies, anything typed, exercise and program names, loads, reps, RPE, bests, body and health figures, places, and error messages that might quote any of these. What may leave: the account id, counts, durations, statuses, flags, builds, and names the code itself defines.

In code, a line in each half looks like this:

```ts
// The API: a fact about a request joins its one line.
addToEvent({ tool: contract.name, tool_outcome: "ok" });
```

```swift
// The app: a step a person would describe.
Diagnostics.note("workout finished", area: "workout", ["exercises": 4, "minutes": 52])
```

#### How to write a line

Logs are only useful if they can be searched and counted, and that depends on how each one is written. Structured logs, a fixed message with values in named fields, can be filtered and redacted field by field and are cheaper to store and index than free text [[13]](#sources). Conventions that are only written down drift, so the parts that matter are enforced by types [[14]](#sources). Every note and issue follows these rules:

1. **The message is a fixed phrase in the past tense, naming the event**: `"workout finished"`, `"sync finished"`, `"tab shown"`. `Diagnostics.note` takes the message and the area as `StaticString`, a type that only accepts a string literal, so a value can never be interpolated into either. Two notes with the same message are the same kind of event.
2. **The area is the component, lowercase and hyphenated**: `app`, `navigation`, `workout`, `sync`, `program-book`. An issue's area adds the action after a dot, such as `workout-log.save` or `sync.putSession`, because the area is half of the issue's fingerprint. Reuse an existing area before adding one.
3. **Values go in attributes, with snake_case keys and typed values**: `["exercises": 4, "minutes": 52]`. A value is `Diagnostics.Value`: an integer, a decimal, a flag, or a `.name` from a fixed set such as a tab or an enum case's raw value. Units go in the key (`rest_seconds`, `minutes`), never in the value.
4. **Nothing the lifter typed, nothing that names them, no performance figures**: no names of programs or exercises, no loads, reps, RPE, bests' values or health readings, no ids (the sink adds the account id itself), no error messages. What a note may carry is the shape of what the app did: how many exercises or sets, how many bests were set (not what they were), how long a workout or rest lasted, which button or screen was used. These place a bug (a summary that breaks with zero bests, a timer that misfires on long rests) without saying how strong the lifter is. This is why `.name` exists instead of free text: it is for names the code defines.
5. **Severity follows the kind**: notes are `info`, issues are `error`, and an action over its time budget is a `warning` issue. A failure the lifter would notice is an issue, not a note.
6. **One note per step a person would describe**, not per function. A note on the set-logging path costs the main thread a lock and a hand-off to one serial background queue, where the Sentry calls run in order, so it stays well inside the 50 ms budget ([RFC 0008](0008-instant.md)); a note inside a loop or a view's body is a mistake.

Sentry tags events with the release, build, environment, device and iOS version itself, so notes never repeat them. Issues carry two tags of their own, `area` and `kind`, which are the fields to filter the issue list by.

### 5. Nothing about the lifter

Training and health data are the most sensitive data the app holds. The SDK's defaults already omit IP addresses and user details (`sendDefaultPii` is off), screenshots and view hierarchies [[11]](#sources); `CrashReporting` sets each explicitly so a later SDK default cannot change them. It also turns off network breadcrumbs, failed-request events and network spans, because request URLs carry the lifter's ids. The app sets one thing about the lifter on its reports: the account id, when sync has an account, and nothing again after signing out. The widget extension sets none.

What a report does carry: the stack traces of every thread, the device model, iOS version, app version and build, free memory and disk, and breadcrumbs of screen changes and taps (the name of the control, never its text). Sentry's SDK ships its own Apple privacy manifest (`PrivacyInfo.xcprivacy`) declaring this collection [[11]](#sources).

### 6. Reading reports

Sentry publishes an MCP server that lists issues and reads their events, stack traces included. Connected to the AI client a maintainer or agent uses, it lets an agent find a crash by build or frequency and open a pull request that fixes it, without a person retyping the crash.

Arriving is not enough; the logs also have to answer. A review of them starts from the open issues and two weeks of logs grouped by message, and asks:

1. **Can one event explain it?** Take a real failure and answer what, where, why and which build from that event alone. Every question left over is a missing field.
2. **Does every failure arrive?** Read each `catch`, `try?`, `.catch(` and early `return nil`, and ask what the lifter loses there and whether anyone would know. A message in the code that never arrives is a finding too.
3. **Does a success that wasn't one say so?** A 200 that carries a refusal, a sync that skipped records, a list left empty by a failed read.
4. **Can the phone and the server be joined?** Take one failed sync and find its request on the server.
5. **Is it one event or several?** Lines that always appear together are fields of one.
6. **Is it timed?** Every action with a budget in [RFC 0008](0008-instant.md) sends how long it took, and a breach raises an issue. Then rank what was slow: `tags[slow,boolean]:true` over two weeks by message and screen, "screen left" by `late_ms_per_second`, and the server's `request` lines by route, each by build and by phone model.
7. **Is a normal failure still recorded?** No network or a declined permission is not an issue, but it is a step in the trail.
8. **Could a field name the person behind the account id?** Read real events, not only the code, and check combinations: a rare value beside an exact time can single someone out.
9. **Would someone act on it?** An issue nobody would fix is noise: fix its cause, lower it to a log or drop it.
10. **Would anyone hear about it?** A new kind of failure reaches the maintainer through an alert, without anyone going to look.

Findings are ranked by harm: anything that identifies a lifter, then failures nobody would see, then failures nobody could explain, then missing timings, then noise.

### 7. The API and MCP server

The API depends on `@sentry/node`, pinned like every other dependency, and imports it in one file, `apps/api/src/crashReporting.ts`; lint bans it everywhere else, as it bans each library outside the folder that owns it. `main.ts` starts it before anything else when `SENTRY_DSN` is set, with the environment Railway names (`production`) and the commit Railway serves as the release. Without a DSN it starts nothing: local work, tests and CI send nothing and need no setting. The DSN, like the app's, can only send.

The API writes every log line as one JSON object to stdout, and in development to `.logs/api.log`, through `src/log.ts` [[15]](#sources). It is a short module of Topset's own, because the format is a single `JSON.stringify` call. That logger gains a forward: each line also goes to Sentry as a log, its scalar fields as searchable attributes, and an `error` line that carries an error (`err`) also becomes a Sentry issue, tagged with the line's fields. A `warn` line that carries an error becomes an issue too, at Sentry's lower "warning" level: something to work through, not something to wake up for. Each kind of issue is sent at most 20 times an hour, so an outage cannot spend the month's quota; every occurrence is still a log line. Two places make sure an unexpected error reaches that line: the HTTP app's error handler, as before, and `bind`, the one path every MCP tool call takes, which logs `tool failed` with the tool's name before the MCP library turns the error into a reply. Uncaught exceptions and unhandled promise rejections are reported by the SDK itself. On shutdown the process waits up to two seconds for what is queued.

The server's privacy rules match the app's. The SDK's data collection is switched off item by item, through a type that fails the build when an SDK update adds an item, so each new kind of data is a decision [[19]](#sources): no user details beyond the account id, no cookies, headers, request or response bodies, query strings, database query values, MCP tool arguments or results, or local variables. Each event's request is dropped, because a path carries record ids, and request logs name the route as registered (`/v1/sessions/:id`), never the path. Database errors end with the values the query was given, and quote the value they refused; one function, `src/scrub.ts`, cuts those, with emails, tokens and record ids, from every error's text before it is written to stdout or sent. Steps recorded for outgoing calls are dropped, because their addresses name accounts. Tracing stays off: request and database durations are already fields of every request line.

**One line explains a request.** Thin lines spread over a request have to be found and joined before they answer anything [[20]](#sources). So everything learned while a request runs is added to one event (`src/requestEvent.ts`) and sent as the single `request` line when the reply is ready:

- the route, status and duration, with the number of queries, their total time and the slowest;
- who called: the app and its build, or an AI and which one;
- the MCP tool and whether it worked, was refused or failed, because an MCP reply is a 200 either way;
- why it was refused: the reply's error code, the reason a sign-in failed, or the contract field and rule a body broke, never the value;
- `request_ref`, a random id for this one request, returned in the `X-Topset-Request` header. The app may send its own, so a failure on the phone and the server's line can be read together without naming the lifter.

An AI's call to a tool, for example, leaves this (values made up):

```json
{
  "level": "info",
  "msg": "request",
  "method": "POST",
  "route": "/v1",
  "status": 200,
  "ms": 84.2,
  "tool": "get_exercise_progress",
  "tool_outcome": "refused",
  "refusal": "not_found",
  "db_queries": 3,
  "db_ms": 21.7,
  "db_slowest_ms": 11.3,
  "request_ref": "1f0c9a52-7d0e-4c57-9f51-0a4f6f0f3b11"
}
```

Some requests need a person though nothing threw. A reply slower than one second, and a request from the app that breaks the contract, each raise a warning issue grouped by route. A slow one carries the whole event with it, and `uptime_s`, which tells a server that had just started from one that was busy. An unreachable database and sign-in keys that cannot be fetched raise an error. Every five minutes one line samples memory and how long the server's thread was held up. The health check is logged only when it is slow or fails; it was half of all lines.

The packages run inside the API or the app and report through them.

### 8. Logs that ship with the code

The rules in part 4 apply to both halves, and the build enforces what can be checked mechanically:

1. **Every API log line has one shape.** The lint rule `log-shape` checks each `logger.log(level, message, fields)`: the level is a literal, the message a fixed lowercase phrase, and the fields an object literal whose keys are snake_case. A spread or computed key fails, because a key that cannot be read cannot be checked. The same rule checks every `addToEvent` call; the one spread allowed is the event itself, whose keys were checked where they were added.
2. **No field names the lifter's data.** One list, `scripts/src/logKeys.ts`, names the words a key may not contain: ids, emails, tokens, paths, names, loads, reps, RPE, health readings and the like. The API's lint rule and the check on the app's `Diagnostics.note` keys both use it. A plural key is a count: `exercises` is allowed, `exercise` is not.
3. **No caught error disappears.** In the API, the lint rule `caught-errors` requires a catch that binds its error to throw or log it; a failure that is part of normal use, such as a cursor that does not parse, is caught without binding the error. In the app, `pnpm check:repo` requires each catch-all `catch` in `Store` and the targets that import it to call `Diagnostics.report`, throw, hand the error on, or show it to the lifter; an expected case is caught by its pattern. `try?` is refused on reading or saving the database, encoding, decoding and applying a record, where a failure is never normal: `Diagnostics.attempt` takes its place. Targets below `Store` cannot reach `Diagnostics` and throw instead.

Every rule fails the build rather than warning, so an agent writing new code meets it in the same change.

## Research

### Sources

1. [Medeiros et al. 2024, The Impact of Bug Localization Based on Crash Report Mining: A Developers' Perspective](https://arxiv.org/pdf/2403.10753). Peer-reviewed, ICSE-SEIP 2024. 750,000 crash reports grouped over 18 months in three teams.
2. [Kechagia and Spinellis 2014, Undocumented and Unchecked: Exceptions That Spell Trouble](https://www.spinellis.gr/pubs/conf/2014-MSR-api-exceptions/html/journal.pdf). Peer-reviewed, MSR 2014. 4,902 crash stack traces from 1,800 Android apps.
3. [Apple, Acquiring crash reports and diagnostic logs](https://developer.apple.com/documentation/xcode/acquiring-crash-reports-and-diagnostic-logs). Official docs. TestFlight testers share crash reports regardless of the device's analytics setting.
4. [Apple, Adding identifiable symbol names to a crash report](https://developer.apple.com/documentation/xcode/adding-identifiable-symbol-names-to-a-crash-report). Official docs. What symbolication is and why an unsymbolicated report is rarely useful.
5. [Sentry, Uploading debug symbols (Apple)](https://docs.sentry.io/platforms/apple/guides/ios/dsym/). Official docs. `sentry-cli debug-files upload`, `--include-sources`, the token it needs.
6. [Sentry, App hangs (Apple)](https://docs.sentry.io/platforms/apple/guides/ios/configuration/app-hangs/). Official docs. Two-second default; fully and non-fully blocking hangs, the default on iOS since SDK 9.0.
7. [Sentry, Watchdog terminations (Apple)](https://docs.sentry.io/platforms/apple/configuration/watchdog-terminations). Official docs. Out-of-memory and other system kills inferred at next launch.
8. [Sentry, Pricing](https://sentry.io/pricing/). Official. Developer plan: one user, 5,000 errors a month, 30-day retention, free.
9. [Ronacher 2017, The Troubles With iOS Symbolication](https://blog.sentry.io/ios-symbolication-troubles). Engineering report from the vendor's team: release builds keep symbols only in dSYMs, so every shipped build's dSYMs must be kept.
10. [Firebase, Get readable crash reports in the Crashlytics dashboard (Apple platforms)](https://firebase.google.com/docs/crashlytics/get-deobfuscated-reports?platform=ios). Official docs for the main alternative.
11. [sentry-cocoa 9.38.0, `Options.swift`](https://github.com/getsentry/sentry-cocoa/blob/9.38.0/Sources/Swift/Options.swift). Official source code. The default of each option this RFC sets; the SDK's privacy manifest is in the same repository at `Sources/Resources/PrivacyInfo.xcprivacy`.
12. [Sentry, Set up logs (Apple)](https://docs.sentry.io/platforms/apple/guides/ios/logs). Official docs. `SentrySDK.logger`, attribute types (string, integer, double, boolean), no flag needed from SDK 9.27.0.
13. [OpenTelemetry, Logs best practices (.NET)](https://opentelemetry.io/docs/languages/dotnet/logs/best-practices/). Official specification project guidance: structured logs with message templates are more efficient to filter, redact, store and index than unstructured text. Read in part; the page is longer than could be fetched.
14. [Shkuro, Renard and Singh, Positional Paper: Schema-First Application Telemetry](https://arxiv.org/pdf/2206.11380). Preprint from an engineering team running telemetry at scale: naming conventions without enforcement drift; typed, declared attributes with privacy rules hold.

15. [Sentry, Set up logs (Node.js)](https://docs.sentry.io/platforms/javascript/guides/node/logs/). Official docs. `Sentry.logger`, attributes, sending without a flag in current SDKs.
16. [Yuan, Park and Zhou 2012, Characterizing Logging Practices in Open-Source Software](https://www.cse.cuhk.edu.hk/lyu/_media/conference/icse2012_characterizing_logging_practices.pdf). Peer-reviewed, ICSE 2012. Log statements in four large C/C++ projects are changed often after they are written, many as afterthoughts.
17. [Fu et al. 2014, Where Do Developers Log? An Empirical Study on Logging Practices in Industry](https://www.microsoft.com/en-us/research/publication/where-do-developers-log-an-empirical-study-on-logging-practices-in-industry/). Peer-reviewed, ICSE SEIP 2014. Exception handling is one of the main places code logs.
18. [Yuan et al. 2014, Simple Testing Can Prevent Most Critical Failures](https://www.usenix.org/conference/osdi14/technical-sessions/presentation/yuan). Peer-reviewed, OSDI 2014. 92% of catastrophic failures studied came from wrong handling of errors the code had signalled, many in empty or log-only handlers.
19. [@sentry/core 11.29.0, `DataCollection`](https://github.com/getsentry/sentry-javascript/blob/11.29.0/packages/core/src/types/datacollection.ts). Official source code. Every category of data the JavaScript SDKs collect, its default, and `ExhaustiveDataCollection`.
20. [Tane, Logging Sucks](https://loggingsucks.com/). Practitioner essay. One context-rich event per request in place of many thin lines, with errors and slow requests always kept.

Claims about the SDK's options were checked against [[11]](#sources), with Xcode 26.6 and iOS 26. Plan quotas are as published in December 2026.

### What we learned

1. Stack traces are what developers use most when fixing a crash, and they point at the changed file most of the time; about a quarter of crashes cannot be reproduced, so a trace may be the only evidence [[1]](#sources) [[2]](#sources).
2. Apple already collects TestFlight crashes, but only into a Mac app, and symbolicates them only when symbols reach App Store Connect [[3]](#sources) [[4]](#sources).
3. A release build's trace is readable only with that build's dSYM, so symbols must be uploaded by the job that builds, every time [[4]](#sources) [[5]](#sources) [[9]](#sources).
4. Hangs and memory kills are invisible without an in-process detector; Sentry's SDK covers both with defaults on [[6]](#sources) [[7]](#sources).
5. The free plan's quota is far above what one tester produces [[8]](#sources).
6. Logs help only when they are structured: a fixed message with typed, named attributes can be searched, counted and redacted, and conventions hold when types enforce them rather than prose [[12]](#sources) [[13]](#sources) [[14]](#sources). This RFC goes further than its sources in banning interpolated messages outright, which a literal-only parameter type makes possible in Swift.
7. Logging is often added after the failure that needed it, catch blocks are where failures are known, and dropped or log-only error handling causes most catastrophic failures; a check at the catch site moves the log into the change that writes the code [[16]](#sources) [[17]](#sources) [[18]](#sources).

## Alternatives considered

**Xcode's Crashes organizer only.** Free, already collecting, already symbolicated because the export uploads symbols to Apple. It loses because it is reachable only from Xcode on a Mac, with no API an agent can use, and reports app hangs without the grouping and two-second threshold the SDK offers [[3]](#sources).

**Firebase Crashlytics.** Free without a quota and widely used; its dSYM upload works the same way [[10]](#sources). It loses because it brings the Firebase SDK and a Google project for one feature, has no MCP server for reading issues, and its hang reporting is weaker. Sentry covers the API later at no extra service.

**MetricKit alone.** Apple's framework delivers crash and hang diagnostics to the app once a day, with no dependency. It loses because the app would then need its own endpoint, storage, grouping and symbolication, which is the product this RFC adopts.

**Doing nothing.** Crashes keep arriving as descriptions, and each fix starts with questions.

**Railway's log alone for the API.** It already holds every JSON line, for free, with search. It loses because it neither groups errors into issues nor alerts on a new one, and it holds the server's lines apart from the app's, so a failure that crosses both is read in two places.

## Tradeoffs and risks

- **A dependency in the app.** The SDK adds a binary framework of a few megabytes and code that runs at launch. It starts before the first frame because a crash handler installed later misses crashes during launch, the ones that stop the app opening at all. The 400 ms first-frame budget ([RFC 0008](0008-instant.md)) has no launch test yet, and CI's Debug builds never start the SDK, so its cost is measured on a release build once that test exists; if it breaks the budget, the SDK starts after the first frame and launch crashes are given up.
- **One more service and secret.** Sentry holds the reports and `SENTRY_AUTH_TOKEN` lives in GitHub. A missing token degrades to unreadable traces, never to a failed build.
- **Quota.** A crash loop on many phones could spend 5,000 errors in a day; runtime issues are sent once per launch to keep one phone from doing the same. On the Developer plan, events over the quota are dropped, not billed.
- **App Store release.** Builds name their store at run time (part 1). The App Store privacy label must still list crash and performance data, linked to the lifter through the account id, product interaction data too, and none of it used for tracking; that is set in App Store Connect.
