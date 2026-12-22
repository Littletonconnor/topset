# RFC 0014: Apple Health, the Live Activity and widgets

Status: Accepted (11 Dec 2026).

## Summary

Topset's two promises outside the workout screen are that the lifter can see where they stand without opening the app, and that the training record an AI reads includes how recovered they were. The first needs the rest timer on the Lock Screen and in the Dynamic Island, and widgets for the next session, the week and a lift. The second needs heart rate variability (HRV), resting heart rate, sleep and bodyweight from Apple Health, on the phone and on the server.

On iOS 26 with Xcode 26.6, this RFC adds two Swift targets and one way of sharing data. `Health` is the only target that imports HealthKit: it reads one value per metric per day, stores it in the phone's database, and writes finished workouts back to Health. `Widgets` holds the widget and Live Activity views that the widget extension shows. The app hands the widgets a small JSON snapshot in an App Group container instead of letting them open the database, and the Live Activity's data and buttons live in the `Activities` target that [RFC 0002](0002-architecture.md) already names. Readiness is computed on the phone from the stored days, with the same readiness-v1 math the server uses, so Home shows it without a request.

## Problem

### Health data is private, local and slow to ask for

HealthKit keeps every sample on the device, encrypts the store while the phone is locked, and never tells an app whether the lifter refused to share a type: a refused type simply looks empty [[1]](#sources). An app that reads Health on every screen therefore pays for queries it cannot speed up, and cannot tell "no Watch" from "said no". Readiness needs 14 to 30 days of history per metric ([RFC 0008](0008-instant.md) puts every screen inside its frame budget), so it must come from data the app already holds.

### Readiness is a trend, not a reading

A single morning's HRV varies a lot from day to day. Studies of strength and interval training blocks find that short-term HRV changes track performance only weakly for an individual, and that smoothing helps group estimates while hiding individual swings [[2]](#sources). Low HRV during a spike in training load was associated with a higher injury risk in a small CrossFit cohort [[3]](#sources). Both point the same way: compare a day against the lifter's own baseline, and show it as context for the session, never as an order. Readiness-v1 already does this on the server; the phone needs the same inputs to show the same number.

### Widgets and Live Activities run in another process

A widget is rendered by WidgetKit in the widget extension, a separate program with a tight memory limit; reports from developers put it near 30 MB, and an extension that opens a full database store has been killed for exceeding it [[4]](#sources). WidgetKit also rations reloads: 40 to 70 a day for a widget the user looks at often, with reloads free while the app is in the foreground [[5]](#sources). A Live Activity cannot reach the network, its data is capped at 4 KB, and it lasts at most eight hours on the Dynamic Island [[6]](#sources).

### Buttons outside the app are App Intents

A button on a Live Activity or widget runs an App Intent; a `LiveActivityIntent` runs in the app's own process, even from the background [[6]](#sources). Intents and entities declared in a package must be described to the system through `AppIntentsPackage` [[7]](#sources). Developers report that Xcode's handling of intents in Swift packages changed between Xcode 16 and 26, and disagree on when the declaration is needed [[8]](#sources).

## Goals

1. **Readiness on Home with no request.** Home computes it from stored days; the readiness-v1 fixtures pass in `TrainingTests` as they do today.
2. **Health reads stay off the screens.** Only the `Health` target imports HealthKit, and only `AppFeature` imports `Health`, checked by the layer table in `scripts/src/layers.ts`.
3. **The server reads what the phone read.** Each day's metric reaches `POST /v1/metrics` through the outbox; a resend replaces its value. Checked by `apps/api/test/metrics.test.ts`.
4. **Widgets never open the database.** The widget extension links `Widgets`, `Activities` and `DesignSystem` only; it reads one JSON file under 16 KB.
5. **Logging from the Lock Screen is one tap.** The Live Activity's Log set button logs the next set through the same `WorkoutLog` call as the dock.

## Proposal

### 1. `Health`: one target owns HealthKit

`Health` imports `Store`, `Training` and `Contracts`. It asks for read access to HRV (SDNN), resting heart rate, sleep analysis and body mass, and write access to workouts, only when the lifter taps a button that asks. It then reads one value per metric per day for the last 35 days: the day's average HRV and resting heart rate, the most recent bodyweight in pounds, and the minutes asleep in the night that ends that day, so sleep counts toward the day the lifter wakes up, matching the server's rule. It reads on launch and when the app returns to the foreground, never in the background, because the store is encrypted while the phone is locked [[1]](#sources).

Days land in a `BodyMetric` model in `Store`, keyed by an external id such as `hrv_ms:2026-12-11`, and join the outbox as one entry that sends every unsent day in batches of up to 500. The server keeps one row per external id per source, in a new `data_sources` table with one Apple Health row per athlete. A finished workout is written to Health as a traditional strength training workout, and its Health id is stored on the workout so it is never written twice.

### 2. Readiness on the phone

Home reads the last 31 days of `BodyMetric` rows and calls `Readiness.score`, the existing Swift port of readiness-v1. It shows the band's word (Recovered, Take it steady, Go lighter), the score, and the input that moved it most, such as "HRV 14% under baseline". Before 14 days of data it says how many days it has. The phone and server compute from the same daily values, so an AI's `get_readiness` and Home agree.

### 3. `Activities`: the Live Activity's data and actions

`Activities` holds `WorkoutActivityAttributes`, whose content state is the workout name, sets done and total, the next set as `185 × 8`, and the rest timer's end and length, well under 4 KB. Its two intents, Log set and Add 15 seconds, are `LiveActivityIntent`s that call a handler the app installs at launch, so the intent runs `WorkoutLog` in the app's process and the Live Activity updates from that write. The `Logging` feature starts the activity when a workout opens, updates it on every write, and ends it on Finish or Discard. Timers are drawn with SwiftUI's timer text, which counts down without updates.

The same handlers serve Siri, the Shortcuts app, Control Center and the Action button. Start workout is a foreground intent [[9]](#sources): iOS opens the app, which starts today's workout from the same day Today's card offers, or opens Today when there is a choice to make. Log next set, Start rest and Skip rest are `LiveActivityIntent`s that run with the app closed and return one spoken line. The Siri phrases are declared in the app target; the two controls, Start workout and Log next set, are in `Widgets`.

### 4. Widgets read a snapshot from an App Group

The app writes `WidgetSnapshot` (today's session, this week's sessions and tonnage, and up to eight lifts with their e1RM history) as JSON into the App Group container whenever a workout is saved or the app leaves the foreground, then asks WidgetKit to reload while still in the foreground, where reloads cost no budget [[5]](#sources). The widget extension decodes the file and never touches SwiftData, which keeps it well inside its memory limit [[4]](#sources) and avoids two processes writing one store.

The `Widgets` target imports `Activities` and `DesignSystem`. It defines the Today, This week and One lift widgets in the Home Screen, Lock Screen and StandBy sizes from the design canvas, and the Live Activity's Lock Screen and Dynamic Island views. The extension in `apps/ios/TopsetWidgets/` holds only the `@main` bundle. One lift starts on the most-trained lift of the last 90 days and can be changed with Edit Widget, through an entity declared in `Widgets` and registered with `AppIntentsPackage` [[7]](#sources).

### 5. Entitlements

The app gets HealthKit and the App Group `group.app.topset.Topset`; the extension, bundle id `app.topset.Topset.Widgets`, gets the App Group. Simulator builds in CI are unsigned, so they compile without them. Release builds sign both with the App IDs' capabilities, which the team enables in the developer portal.

## Research

### Sources

1. [Apple, Protecting user privacy (HealthKit)](https://developer.apple.com/documentation/healthkit/protecting-user-privacy). Official docs. Read access is never revealed; the store is encrypted while locked; usage strings are required.
2. [Schneider et al. 2019, Heart Rate Variability Monitoring During Strength and High-Intensity Interval Training Overload Microcycles](https://pmc.ncbi.nlm.nih.gov/articles/PMC6538885). Peer-reviewed, Frontiers in Physiology.
3. [Williams et al. 2017, Heart Rate Variability is a Moderating Factor in the Workload-Injury Relationship of Competitive CrossFit Athletes](https://pmc.ncbi.nlm.nih.gov/articles/PMC5721172/). Peer-reviewed, Journal of Sports Science and Medicine; six athletes.
4. [Apple Developer Forums, WidgetKit memory limit and CoreData+CloudKit issue](https://developer.apple.com/forums/thread/732781). Engineering report; the 30 MB figure is self-reported.
5. [Apple, Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date). Official docs. Reload budget and the foreground exemption.
6. [Apple, Displaying live data with Live Activities](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities). Official docs. The 4 KB cap, eight-hour limit, no network, intents in the app's process.
7. [Apple, AppIntentsPackage](https://developer.apple.com/documentation/appintents/appintentspackage). Official docs.
8. [Apple Developer Forums, AppIntents don't show up in Shortcuts app when in SPM package](https://developer.apple.com/forums/thread/759160). Engineering reports; posters disagree about Xcode 26.
9. [Apple, supportedModes](https://developer.apple.com/documentation/appintents/appintent/supportedmodes). Official docs. iOS 26's foreground and background modes, in place of `openAppWhenRun`.

### What we learned

1. Health reads belong at launch and foreground, into local storage, because the app cannot read while locked and cannot tell refusal from absence [[1]](#sources).
2. HRV is useful against a personal baseline and weak as a single reading [[2]](#sources) [[3]](#sources). This RFC keeps readiness-v1's design and only moves where it runs.
3. Widgets should read prepared data, refreshed from the foreground app [[4]](#sources) [[5]](#sources).
4. The Live Activity's content must stay small and local, with timers drawn by the system [[6]](#sources).
5. Intents in a package need `AppIntentsPackage` per Apple's documentation [[7]](#sources); reports from Xcode 26 suggest it may be redundant for plain intents [[8]](#sources). This RFC follows the documentation and treats a device check as the proof.

## Alternatives considered

- **Widgets open the SwiftData store through the App Group.** Always fresh, no snapshot to keep in step. It loses because the extension's memory limit is tight [[4]](#sources), a schema migration would have to run in two processes, and the widget needs a few hundred bytes, not the database.
- **Health reads inside `Store`.** One fewer target. It loses because `Store` is the database and sync, and HealthKit's authorization and queries are a separate concern that features must not reach.
- **Readiness only from the server.** One implementation. It loses because Home would wait on the network, which [RFC 0008](0008-instant.md) forbids, and the Swift port already runs the shared fixtures.
- **Live Activity updated by push.** Works with the app closed. It loses because the workout already runs on the phone, and push needs APNs credentials Topset does not have.

## Tradeoffs and risks

- Health, the App Group and the extension's App ID must be enabled for the team before a signed build can include them; until then TestFlight export fails on the missing capabilities.
- The snapshot can lag the database by one save; every write path that changes it refreshes it, and the app refreshes it when it leaves the foreground.
- If App Intents in packages misbehave on a device, the intents move into the app and extension targets' own folders, which [RFC 0002](0002-architecture.md) allows for entry-point code that the system must find.
- Health data shared with Topset's server needs a privacy policy before an App Store release [[1]](#sources).
