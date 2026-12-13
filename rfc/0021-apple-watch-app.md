# RFC 0021: The Apple Watch app

Status: Proposed.

## Summary

Between sets a lifter's hands are chalked, gloved or holding a bar, and the phone is often on a bench or in a bag. Logging a set should take one glance and one gesture at the wrist, and the workout the wrist shows must be the same workout the phone shows, set for set. Today a lifter with an Apple Watch sees Topset's Live Activity in the Smart Stack and can log the next set from it, but cannot change the weight or reps, rate the set, or read the rest timer as the main screen.

This RFC adds a watchOS app built around one screen: the next set, large, with the Digital Crown changing the number and a double tap logging it. The phone's database stays the only record of the workout. The watch holds a small copy of the sets left, applies each change to that copy at once so every tap is instant, and sends the same change to the phone as a command, which the phone applies with the `WorkoutLog` calls the workout screen already uses. A HealthKit workout session runs on the watch for heart rate and to keep the app on screen between wrist raises, mirrored to the phone. Two Swift targets are added: `WatchSync`, the commands and the copy as plain Swift that builds and tests on Linux, and `Watch`, the watch's screens.

## Problem

Smartwatch use is made of very short interactions. A study that filmed twelve Apple Watch owners over 34 days recorded 1,009 interactions and found the watch used mostly as a watch, in brief glances [[1]](#sources). Apple's guidance for workout apps says the same for exercise: show the few values that matter, make the controls large and easy to hit, and keep everything else out of the way during the session [[2]](#sources). A logging screen on the wrist must therefore do one thing per glance.

### Logging a set needs the phone

The Live Activity appears in the watch's Smart Stack on watchOS 11 and later, with a small layout when the activity declares the `.small` supplemental family [[3]](#sources). Its Log set button logs the planned numbers. A set done at a different weight or for different reps, and its RPE, still need the phone. Comparable apps log sets, start rest timers and finish workouts from the watch without touching the phone, and save the workout once the watch reconnects [[4]](#sources).

### Automatic rep counting is not reliable enough to replace a tap

A watch could count reps from its motion sensors. A validation of one such app against a linear position transducer, across 30 trained adults doing bench press, squat and deadlift, found exercise recognition right in 88.4% of sets but repetition counts that agreed poorly with the truth: an overall correlation of 0.40 and an error of about 2 reps per set, and 1RM predictions that succeeded in 8.9% of attempts [[5]](#sources). Topset's numbers feed progression and the lifter's AI, so a wrong count costs more than the tap it saves. The lifter confirms every set.

### Two copies of a workout drift

The phone keeps the workout in its own SwiftData database (SwiftData is Apple's object store over SQLite, comparable to an ORM with a local database) and sends it to the server through the outbox. A second database on the watch would need its own sync, and sync from watchOS through iCloud has been reported to stall unless the watch is on its charger, with no explanation from Apple [[6]](#sources). Two writers to one workout also need conflict rules that the phone's design (RFC 0008: every tap writes locally first) does not have.

## Goals

1. **One gesture logs a set.** On the next-set screen, double tap (Series 9, Ultra 2 and later) or a tap on the button logs the set shown. Checked by a UI test that logs a set with one action.
2. **Every wrist tap is instant.** The watch screen changes in the next frame after a tap, from its own copy, with no wait on the phone. Checked by a `WatchSync` test that applies each command to a copy in under 1 ms, and by the screen reading only that copy.
3. **One record.** Every change made on the watch reaches the phone's database through `WorkoutLog`, in the order it was made, including changes made while the phone was out of range. Checked by `WatchSync` tests that replay a queue of commands against a copy and by Store tests that apply the same commands to a workout and compare the two.
4. **The wrist follows the phone.** A set logged or edited on the phone shows on a reachable watch within one second. Checked on a device; the phone sends a new copy after every workout write.
5. **Works with no watch app.** A lifter without the watch app keeps the Live Activity in the Smart Stack exactly as today.

## Proposal

The parts are ordered by how much of the experience depends on them: the one-screen design decides what the watch must know, the copy and commands decide how it stays right, and the workout session decides how it stays on screen.

### 1. One screen: the next set

The watch app has one main screen, the next set: the lift, "Set 2 of 3", the weight and reps in the largest type that fits, last time beneath, and one Log button marked as the scene's primary action with `handGestureShortcut(.primaryAction)`, so a double tap logs it on watches that support the gesture [[7]](#sources). Turning the Digital Crown changes the weight in the gym's plate step; a tap on the reps switches the Crown to reps. After a log the screen shows the RPE scale from 6 to 10 in whole numbers on the Crown, skippable, then the rest ring counting down with a haptic at zero, then the next set. A second page holds Pause, Skip lift and Finish; a summary closes the workout, as the guidance for workout apps asks [[2]](#sources).

The watch does not build programs, browse history or edit plans. Those need room and attention the wrist does not have [[1]](#sources), [[2]](#sources), and the phone already does them.

### 2. The phone's record, the watch's copy

The phone sends the watch a copy of the running workout: its name, each lift's sets with their planned and logged numbers, the rest end time, and the order sets are done in (a superset's rounds included). The copy is plain `Codable` Swift in the new `WatchSync` target, about the size of the Live Activity's state, which [RFC 0014](0014-health-and-glances.md) keeps under its 4 KB cap. It goes with `updateApplicationContext`, which always keeps only the latest copy, so the watch never applies a stale one after a newer one [[8]](#sources).

A tap on the watch makes a command: log this set with these numbers, change a set, rate it, skip a lift, adjust rest, finish. The watch applies the command to its copy at once (goal 2), then sends it. While the phone is reachable it goes by `sendMessage` for immediate delivery; otherwise by `transferUserInfo`, which queues it, keeps the order, and delivers it after either app is suspended or closed [[8]](#sources). Each command carries an id, so a command delivered twice is applied once.

The phone applies each command with the `WorkoutLog` call the workout screen uses for the same tap, then sends a new copy. Where the two disagree, the phone's copy wins, because it is the record the server and the lifter's AI read. Starting a workout from the watch asks the phone to start today's session and waits for the first copy; this is the only wait, and the screen says so.

### 3. A workout session on the watch, mirrored to the phone

The watch runs a HealthKit workout session (`HKWorkoutSession`, the object that tells watchOS a workout is in progress) for the length of the workout. During a session watchOS keeps the app on screen between wrist raises [[2]](#sources), the watch records heart rate and energy, and the app can play the rest haptic in the background. Since watchOS 10 and iOS 17 the session can be mirrored to the iPhone, which receives it and its live data [[9]](#sources). A workout started on the phone launches the watch app to start its session with `startWatchApp`, and the watch then starts mirroring to the phone [[10]](#sources).

When the watch session runs, it saves the workout to Apple Health with its heart rate, and the phone skips its own write-back for that workout so Health holds one entry. Without the watch app the phone writes the workout back as it does today.

### 4. Targets

- `WatchSync`: the copy, the commands, and `apply(command, to: copy)`, the function both sides trust. Plain Swift with no Apple-only frameworks, so it builds and tests on Linux beside `Training`, `Contracts` and `APIClient`.
- `Watch`: the watch's SwiftUI screens and its `WCSession` delegate (WatchConnectivity's object for talking to the phone). Imports `WatchSync` and `DesignSystem` only; it never opens the phone's database.
- The phone's side of the link lives in `AppFeature`, which already owns the database and the Live Activity: it sends copies after workout writes and turns commands into `WorkoutLog` calls.
- The Xcode project gains a watch app target whose folder is a synchronized group, as the app and widget folders are.

`Package.swift` adds watchOS 26 to its platforms. The Smart Stack Live Activity stays as it is for lifters without the watch app (goal 5).

## Research

### Sources

1. [Pizza, Brown, McMillan, Lampinen 2016, Smartwatch in vivo](https://api.crossref.org/works/10.1145%2F2858036.2858522). Peer-reviewed (CHI 2016): 12 Apple Watch owners filmed over 34 days, 1,009 interactions. Only the metadata and the university's summary could be read; the paper's duration figures could not.
2. [Apple, Human Interface Guidelines: Workouts](https://developer.apple.com/design/human-interface-guidelines/workouts). Official docs: workout sessions keep the app on screen; relevant data, large controls, a summary at the end.
3. [Apple, WWDC24 session 10068: Bring your Live Activity to Apple Watch](https://developer.apple.com/wwdc24/10068). Official: iOS 18 and watchOS 11 show Live Activities in the Smart Stack; `.supplementalActivityFamilies([.small])` gives a watch layout; an Info.plist key lets a tap open the watch app.
4. [Hevy, App Store listing](https://apps.apple.com/app/id1458862350). Industry, self-reported: the watch app logs sets, starts rest timers and finishes workouts without the phone, and saves once the watch reconnects; watchOS 9 or later.
5. [Oberhofer et al. 2021, Validation of a smartwatch-based workout analysis application](https://pmc.ncbi.nlm.nih.gov/articles/PMC8471343). Peer-reviewed (Sports): 30 trained adults; recognition 88.4% of sets; rep counts r = 0.40, RMSE 2.14 reps; 1RM prediction 8.9% successful. First-generation Apple Watch.
6. [Apple Developer Forums, CloudKit Core Data sync on watchOS 10 requires the watch on its charger](https://developer.apple.com/forums/thread/737661). Engineering reports from developers; Apple asked for a feedback report and gave no explanation.
7. [Apple, Enabling the double-tap gesture on Apple Watch](https://developer.apple.com/documentation/watchos-apps/enabling-double-tap). Official docs: Series 9 and Ultra 2; watchOS 11 lets an app mark one primary action per scene; it also works on Live Activities from iOS.
8. [Apple, WCSession](https://developer.apple.com/documentation/watchconnectivity/wcsession). Official docs: `updateApplicationContext` keeps the latest state; `sendMessage` needs the counterpart reachable; `transferUserInfo` queues in order and continues while suspended.
9. [Apple, Building a multidevice workout app](https://developer.apple.com/documentation/healthkit/building-a-multidevice-workout-app). Official sample: mirrors a watch workout to the iPhone with two-way messages; watchOS 10, iOS 17, Xcode 15.
10. [Apple, HKHealthStore.startWatchApp(with:completion:)](<https://developer.apple.com/documentation/healthkit/hkhealthstore/startwatchapp(with:completion:)>). Official docs: the iPhone launches the watch app with a workout configuration; the watch starts the session and `startMirroringToCompanionDevice()`.
11. [Apple Developer Forums, watchOS 26.0.2 / iOS 26.0.1 workout session mirroring failure](https://developer.apple.com/forums/thread/804276). Engineering report from a developer; only the title could be read, so no cause or fix is claimed.

### What we learned

1. Watch use is brief glances [1], and workout guidance asks for few values and large controls during a session [2]. A single next-set screen fits both.
2. The Smart Stack already shows the Live Activity on watchOS 11 [3], so a watch app is an addition, not a replacement; lifters without it lose nothing.
3. Comparable apps log on the wrist and reconcile with the phone later [4]. Their sync design is not published; this RFC's command queue is its own design, built on the delivery guarantees of [8].
4. Automatic rep counting from wrist motion disagreed with measured reps by about two reps per set in the one validation found [5]. That study used a 2015 watch and one app; newer hardware may do better, but no published validation of current watches was found, so the lifter confirms every set.
5. Sync from watchOS through iCloud has open reports of stalling away from the charger [6]. Keeping one database on the phone avoids depending on it.
6. Double tap reaches only Series 9, Ultra 2 and later [7]; every action it triggers is also a button.
7. Mirroring a watch workout session to the phone is supported since watchOS 10 and iOS 17 [9], [10]. Developers report mirroring failures on watchOS 26.0.2 and iOS 26.0.1 [11]; the command link in part 2 does not depend on mirroring, so a failed mirror loses only the phone's live heart rate.

## Alternatives considered

**No watch app; the Live Activity only.** Its best case: no new targets, the Smart Stack card already logs the planned set, and double tap works on it [3], [7]. It loses because the set done differs from the plan often enough (a missed rep, a heavier top set) that the lifter goes back to the phone, and it has no RPE or rest ring on the wrist.

**A watch app with its own database, synced through the server or iCloud.** Its best case: the watch works with the phone at home, and a future standalone watch would need it. It loses because the watch would need its own sign-in, network and conflict rules for a workout two devices write, and watch iCloud sync has open reliability reports [6]. The command queue already covers a phone left in a locker: the copy holds every set left, and commands wait in order [8].

**The phone's table on the wrist.** Its best case: the same layout as the phone, every set visible. It loses because a six-column table needs scrolling and small type on a watch, against the brief, large-type use the evidence describes [1], [2].

**Automatic rep counting.** Its best case: no tap at all. It loses on accuracy [5].

## Tradeoffs and risks

- **Two new targets and a watch build in CI.** The watch app adds build time to the macOS workflow. `WatchSync` is tested on Linux, so the logic is checked on every push; the screens are proven only in macOS CI and on a watch.
- **Delayed delivery.** Out of range, commands wait until the phone is near; the phone and server show those sets late. The watch says the sets are saved to the watch until the phone confirms.
- **The phone's copy wins.** An edit made on the phone and a different edit made on the watch to the same set, both offline, keep the phone's. This is rare and the watch shows the result on the next copy.
- **Mirroring failures on early watchOS 26 releases** would cost the phone's live heart rate, not any set.
- **Revisit** if Apple publishes reliable watch iCloud sync, if lifters ask to train with the watch alone, or if a current validation shows wrist rep counting within one rep.
