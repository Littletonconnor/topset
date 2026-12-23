# RFC 0024: Every exercise type

Status: Accepted (2026-12-14).

## Summary

A strength log is only complete when it holds the whole session. Most programs end with a plank, a carry or a few minutes on the rower, and a lifter who cannot log those keeps a second app or loses part of the record. Topset's catalog already describes seven ways an exercise is measured, and the set contract already has fields for seconds and metres, but the app logs only weight and reps: 611 of the 677 catalog exercises can be picked, timed sets are stored as reps, and a program cannot prescribe a hold, a carry distance or a rowing piece.

This RFC makes every catalog exercise loggable, plannable and chartable with the same set table the app uses for lifts. Each measurement gets its own columns in that table, a timed set runs a hold timer inside its own row, distance is stored in metres and shown in the unit lifters of that activity use, and the progression rules extend to seconds, distance and machine assistance. The lifter's AI reads and writes the same fields over MCP. Nothing in this RFC depends on an AI.

## Problem

Strength programs mix loaded lifts with isometric holds, loaded carries and conditioning, and lifters record all three in the same session. The leading logs model this with one exercise type per measurement: weight and reps, bodyweight reps, assisted reps, duration, weight and duration, distance and duration, and weight and distance [[1]](#sources)[[2]](#sources). Each type has its own personal records: best time for holds, longest distance and best pace for cardio, most reps for assisted work [[1]](#sources). Topset's catalog uses the same seven values in its `tracking` field (`packages/schema/src/vocab.ts`), so the vocabulary is settled; what is missing is everything that reads it.

### Exercises that cannot be picked

The exercise picker and the program chooser list only `weight_reps`, `reps` and `assisted_reps` (`Logging/ExercisePicker.swift`, `Programs/ExerciseChooser.swift`). That hides 32 timed holds, 16 cardio machines and runs, 14 carries and sled pushes, and 4 weighted holds. A lifter who searches for "plank" finds nothing, and an AI that proposes a carry gets an exercise the phone cannot show. What changes: every catalog exercise is listed, and the ones that log something other than weight and reps say so under their name.

### Seconds stored as reps

A timed set today writes its seconds into `reps`, and the sync encoder sends `duration_s` and `distance_m` as null (`Contracts/LoggedSetRecord+Coding.swift`). The server and every AI therefore read a 45-second plank as 45 reps, which also counts it toward rep totals. An open-source workout manager that stored seconds, minutes, miles and kilometres as a unit on the repetition count later had to add a unit type and a conversion factor to every unit, so that time could be read as seconds and distance as metres [[7]](#sources). What changes: seconds go to `duration_s` and metres to `distance_m`, on the phone, on the wire and in every MCP read.

### Timing a hold with another app

Holding a plank while reading a phone's clock is awkward, and a hold that has to be typed afterwards is usually rounded to the target. Isometric holds are dosed by time the way lifts are dosed by reps: in trained adults, a one-minute and a three-minute plank differ in acute muscle response and in perceived effort [[5]](#sources). A log that records the target instead of the hold loses that difference. What changes: the set's check starts a timer in the row and logs the time actually held.

### Distance in one unit

Rowing machines report metres and pace per 500 m, and rowers train to that split [[3]](#sources). Treadmills and bikes in the United States report miles, and carries are programmed in yards or metres of floor. Showing a carry in miles or a rowing piece in yards forces a conversion mid-set, the same problem RFC 0022 solved for loads. What changes: Topset stores metres and shows each exercise's distance in the unit its equipment uses.

### Plans that stop at reps

A prescription's target is a load, a share of e1RM, an RPE, bodyweight, or a fixed number of seconds (`packages/schema/src/program.ts`). It cannot say "3 × 30–60 s", "3 × 40–60 yd at 70 lb" (shown in the lifter's unit) or "4 × 500 m", and next targets only carry reps. Loaded carries load the trunk and grip at levels comparable to heavy lifts [[6]](#sources), so they need the same progressive planning as any lift. What changes: targets carry a time range, a distance range and a load where the type uses one, and next targets carry seconds and distance.

## Goals

1. **Every exercise loggable.** The picker, the program chooser and Swap list all 677 catalog exercises. Checked by a unit test over the bundled catalog.
2. **Fields as the contract says.** A synced set carries `duration_s` for every type with time and `distance_m` for every type with distance, and never seconds in `reps`. Checked by contract tests on the encoder and on the server's read of stored sets.
3. **One-tap holds.** A timed set is started and logged with the row's check alone, and the hold timer's tick does no work on the main thread beyond drawing. Checked by a UI test and the `log_set` perf budget (50 ms).
4. **The right unit.** No screen shows a carry in miles, a treadmill run in yards or a rowing piece in anything but metres. Checked by tests over the distance formatter for every catalog exercise with distance.
5. **Progression without AI.** A plank, a farmer's carry and a rower piece each get a next target from rules alone. Checked by shared JSON fixtures in `packages/training` that the TypeScript and Swift ports both run.

## Proposal

The parts are ordered by how much of the record they fix: the stored fields first, because every later part reads them; then logging, because that is where the lifter meets the change; then plans and progression; then reading back.

### 1. Store what was measured

`WorkoutSet` on the phone gains `durationS` and `distanceM`, both optional. The sync encoder writes them to `duration_s` and `distance_m`, and `reps` stays null for types without reps. A set of a `time` or `weight_time` exercise that holds seconds in `reps` and nothing in `durationS`, the shape every timed set logged before this RFC has, is read as seconds everywhere on the phone, and the encoder sends that value as `duration_s` with `reps` null. The server reads stored rows by the same rule, so `get_sessions` returns such a set with `duration_s`.

The server never rejects a synced set over its fields, because the phone's database is the record (RFC 0008) and a rejected set would hold the whole push in the phone's sync queue. It applies the same seconds rule, stores the set, and reports a set that still lacks the field its type needs to error reporting with the tracking name and a count, never the values (RFC 0015). Writes from an AI through `log_session` keep the strict per-type check, because the caller can correct and retry.

Assisted sets keep the machine's help in `load_lb`, as the contract already says. e1RM and records for assisted lifts use bodyweight minus the help, which `E1RM.effectiveLoad` already computes.

### 2. One table, columns by type

Every exercise uses the live workout's set table: Set, the type's columns, and the check. The columns are below, written for a lifter who uses pounds. Load columns and loads are always in the lifter's unit through the one load formatter (RFC 0022), so a kilogram lifter reads kg, −kg and 32 × 40 m.

| Tracking              | Columns              | A set reads   |
| --------------------- | -------------------- | ------------- |
| `weight_reps`, `reps` | lb, Reps (unchanged) | 185 × 8       |
| `assisted_reps`       | −lb, Reps            | −40 × 8       |
| `time`                | Time                 | 0:45          |
| `weight_time`         | lb, Time             | 25 × 0:45     |
| `weight_distance`     | lb, yd (or m)        | 70 × 40 yd    |
| `distance_time`       | distance, Time       | 500 m in 1:58 |

Time is typed and shown as minutes and seconds. RPE rides on the last column, as on Reps today, and is optional on cardio. Pace (per 500 m for rowers and ski ergs, per mile or kilometre for runs and bikes) is computed from distance and time and shown with the piece wherever a past session is read, such as the lift's history; it is never typed. One table keeps supersets, swipe to delete, the set keypad and the Live Activity working for every type without a second layout.

### 3. The hold timer

On a set with time and no logged value, the check starts a three-second lead-in, then the Time cell counts up and fills toward the target. A haptic, a short vibration from the phone's motor, marks the target; the count continues past it. A second tap on the check, now a stop square, logs the seconds held. Tapping the cell instead opens the keypad to type a time, with no timer. The timer is a view that redraws once a second from the start instant, so it holds no state the store needs, survives the app going to the background, and shows on the Lock Screen through the existing Live Activity, the live card iOS keeps on the Lock Screen and in the Dynamic Island while a workout runs, much like a persistent web push notification that updates in place.

### 4. Distance units

The catalog gains a `distance_unit` field for exercises with distance, generated by `packages/catalog/build.py`: `short` for carries and sleds, `long` for runs, walks, bikes and ellipticals, and `metres` for rowers, ski ergs and swimming. The lifter's weight unit picks the system: `short` shows yards for pounds and metres for kilograms, `long` shows miles or kilometres, and `metres` always shows metres. One formatter does every conversion, under the same lint rule that keeps weight units out of user-facing strings (RFC 0022).

### 5. Targets and next targets

The `Target` union gains two kinds and widens one:

```ts
TargetTime     { kind: "time", seconds, max_seconds: int | null, load_lb: Lb | null }
TargetDistance { kind: "distance", meters, max_meters: number | null, load_lb: Lb | null, seconds: int | null }
TargetAssisted { kind: "assisted", assist_lb: Lb }
```

A range is `seconds` to `max_seconds` or `meters` to `max_meters`; null means a fixed value. `TargetDistance.seconds` is a goal time for a cardio piece. A steady cardio session is a `time` target. `NextTarget` gains `seconds` and `distance_m` ranges, `reps` becomes nullable for types without reps, and `decision` gains `add_time` and `add_distance`. `validate_program` rejects a target kind that does not match the exercise's tracking.

### 6. Progression for every type

The rules extend double progression, the default in RFC 0023, to the measure each type progresses on:

- **Holds** (`time`): each set's target rises 5 s from last time, up to the top of the range. At the top on every set, the target holds and the reason suggests a harder variation.
- **Weighted holds** (`weight_time`): as holds; at the top on every set at or under the RPE cap, load rises one step and time returns to the bottom.
- **Carries** (`weight_distance`): distance moves through its range like reps; at the top on every set, load rises one step and distance returns to the bottom.
- **Assisted lifts**: unchanged double progression on reps, where adding load means one machine step less help. At zero help the reason suggests the unassisted lift.
- **Cardio** (`distance_time`): no automatic change. The next target repeats last time's distance and time, and the lifter or their AI sets a new one.

Holds and carries count toward weekly hard sets for their primary muscles under the rules of RFC 0023; cardio counts toward none.

### 7. Reading it back

History and the exercise screen chart each type by its own best: longest hold, heaviest carry at its distance, best pace and longest distance for cardio, least help for assisted lifts. The workout summary lists every type's sets in the formats of part 2. `get_sessions` and `get_exercise_progress` return `duration_s`, `distance_m` and display strings in the lifter's units, so an AI quotes them without converting. A workout with cardio writes each cardio exercise to Apple Health through HealthKit, Apple's on-device health database and its API, as a workout of its own beside the lifting workout: the matching type (running, rowing, cycling and so on), from its first piece to its last, with its distance. HealthKit keeps one activity type per workout outside triathlons, so cardio cannot sit inside the strength workout as a typed activity [[4]](#sources).

### 8. Runs on their own

Added 2026-12-20. A run is a workout of one exercise: Outdoor Run or Treadmill Run with one set holding its distance and time. It is logged without a program, and runs from other apps come in from Apple Health.

- **Tracked live.** Added 2026-12-20, replacing Log a run on Today. Programs › Run or walk opens a sheet of four tiles (Outdoor run, Outdoor walk, Treadmill run, Treadmill walk; the last one outlined); tapping a tile starts it after a 3-2-1 that a tap skips. Nothing is typed. Outside, the phone follows GPS for fitness with the screen locked (`location` background mode, When In Use permission): fixes worse than 30 m, or implying more than 12 m/s, are left out, a pause takes its time out and starts a new line, and rises of 3 m or more add to the climb. A Health workout session on the phone reads heart rate from what the lifter wears (AirPods Pro 3, Powerbeats Pro 2) when Health lets Topset save workouts, and straight over Bluetooth (below); and the heart rate a watch saves to Health every few minutes fills in when nothing streams one (a reading no newer than the last is dropped); the session saves nothing, and the run reaches Health once through the export. The live screen is the same for runs and walks, in pages the lifter swipes between: the figures, most important first and read at a glance (time largest; distance; mile time now and average speed side by side; heart rate in its data red with its zone of five from 220 minus age and a red trace under it that beats at that rate like a heart monitor), each a number with its unit and at most two words under it, mile time and speed moving on every 5 seconds and reading up to the last distance that arrived so they hold still between bursts of steps or fixes), then steps on walks and treadmills; and outdoors a map of the route that follows the lifter. The live screen has no splits page; a finished run keeps its splits. The heart rate line shows once something sends one: beating (dimmer, with no pen, when the reading is older than 15 seconds), with its age when the latest is older than 15 seconds; until then it is left out. Average speed shows from the first second; mile time shows –:–– until there is ground enough to say; Weak GPS shows after 10 seconds without a usable fix; a light tap marks each whole mile; End shows only while paused. On a treadmill the distance is the steps the phone's motion coprocessor counts (Core Motion's pedometer, Motion & Fitness permission) times a stride: until the lifter has about five minutes of outdoor runs or walks, the phone's own step distance; after that a stride fitted against cadence by weighted least squares from 30-second outdoor stretches with good GPS, kept on the phone apart for runs and walks, older stretches fading past 120. Treadmill tests of watch-style calibration land within about 5 to 7 percent of the belt; the phone's own estimate has measured far worse (Stanford, npj Digital Medicine 2018: steps 7 percent under, distance 43 percent over), so the learned stride is what treadmills read once it exists. The belt keeps moving when the phone stops feeling steps (set down on the treadmill, or held still in a hand), so after 10 seconds without them the distance goes on at the pace of the last minute of steps; steps that arrive late replace that ground instead of adding to it. After 5 minutes without steps the lifter may have stepped off, so the distance stops and the screen shows No steps; it also shows after 30 seconds when no steps were felt long enough to know a pace. Edit beside the distance, on the live screen and the finished one, replaces it with the display's. Typed mid-run, what follows is measured to match and gaps are filled however long they last. It teaches the stride too, weighted like the ten outdoor stretches that make it learned, from the steps the phone did feel, and not at all when some ground went uncounted. End asks only Save or Discard; nothing has to be typed, and with under 10 m measured only Discard is offered. Pedometer totals count from the start, so the steps before the first reading count. The chevron at the top puts the run away: it keeps tracking and rides above the tab bar like a closed workout (time, distance, mile time, Pause or Resume; tap to go back), and Run or walk opens it again rather than a second one; iOS versions without the tab bar accessory keep it on screen. The run saves itself with splits, heart rate and climb, then a summary shows it: time largest, distance under it, then mile time, average speed, heart rate, steps (walks and treadmills) and climb small; then any record, then how it compares with the last four of the same kind, then the splits.
- **A run survives the app closing.** Added 2026-12-22. Every reading that moves a tracked run or walk on (a GPS fix, a heart rate, a pedometer total, a pause, a resume) is appended to one text file on the phone as it arrives, and a run is rebuilt by playing the file back through the same math, so it comes back exact. The file is readable with the phone locked, kept out of backups because it holds the route, and deleted once the run is saved or discarded. After a crash iOS relaunches an app that held a background location session, and Topset goes on tracking with no screen; a lifter who swiped the app away gets the run back on opening it. Within 20 seconds the next fix joins straight on. Longer than that, the steps the phone's motion coprocessor counted meanwhile, times the lifter's stride, fill an outdoor run's distance, and a treadmill's next total already holds them. The clock counts the time away when it was 5 minutes or less, or when at least 40 steps a minute say the lifter kept going; otherwise the run comes back paused where it was last tracked, so opening the phone hours later adds nothing. A stretch filled this way never teaches the stride. A run already saved when the app closed is recognised by its start and not offered twice.
- **On the Lock Screen.** Added 2026-12-22. A tracked run or walk is a Live Activity: time largest, then distance, mile time and heart rate (a reading older than a minute is left out), with one round Pause or Resume; End stays in the app, where it takes two taps. The compact island shows the clock. The system draws the clock, and the figures move on at most every 5 seconds. Three minutes with no update says Open Topset to catch up.
- **Spoken mile times.** Added 2026-12-22. As each mile (or km) is done the phone says its number, its time and, from the second one, the total, with music lowered under it and the phone locked (`audio` background mode). It speaks through whatever is playing sound, on silent too, unless Speak each mile or Sounds is off in You › Sounds and haptics. Miles that arrive several at once, after time away, aren't read out. On a treadmill with the phone locked, iOS may put Topset to sleep, and then the figures and the voice wait until it wakes; nothing is lost, because the pedometer keeps counting.
- **Heart rate over Bluetooth.** Added 2026-12-21. A Health workout session on iPhone reads heart rate only from devices paired in Settings, and a Whoop broadcasting never is, so a tracked run or walk also listens itself for Bluetooth's standard heart rate service (the Heart Rate Measurement characteristic: a flags byte, then the beat in one byte or two). It asks for Bluetooth once, on the first run (`NSBluetoothAlwaysUsageDescription`), and keeps listening with the screen locked through the `bluetooth-central` background mode. A device already connected to the phone wins, since the Whoop app keeps its band connected; otherwise Topset listens 3 seconds and takes the strongest signal, so a stranger's strap across the gym is not picked; with nothing heard by then, it takes the first one heard after, such as a Whoop whose broadcast is turned on mid-walk. A strap that drops out is asked for again and reconnects when back in range. Readings under 20 or over 250 bpm, and the 0 a strap sends before it touches skin, are dropped. Nothing about the device is stored or sent; Topset lets go of it when the run ends. The start sheet says nothing about heart rate (its card came out 2026-12-22); the live screen shows it once one arrives.
- **Add a past run.** The start sheet's Add a past run takes the distance (miles for a lifter on pounds, kilometres on kilograms), the time typed like the set keypad's (4 5 1 8 is 45:18), when it was, and an optional average heart rate. The mile (or km) time is worked out as the lifter types. Save writes a finished workout, so the run counts as a day trained, reaches Apple Health as a run and syncs like any workout.
- **Runs from Apple Health.** On each Health refresh the phone reads running workouts of the last 35 days that another app saved (an Apple Watch, Strava, Garmin, Nike Run Club) and adds each once, keyed by Health's workout id. Once Health access is granted, an observer query with immediate background delivery (the HealthKit background-delivery entitlement) wakes Topset when any app saves a workout, even when it's closed. Runs from the last three days are read and sent at once, so a lifter who records with Strava, Garmin or Nike Run Club and never opens Topset still counts in running clubs and miles challenges. Strava's API terms (November 2024) allow showing its data only to the athlete it belongs to, so Topset reads what Strava saves to Health on the phone rather than calling Strava. The same outing saved by two apps (a watch and Strava, or Strava while Topset tracked) comes in once: runs that started within two minutes of each other and measured within 5 percent of the same distance are one run, and the recording with splits and heart rate wins, even when it arrives after the other: it replaces a run brought in from another app, never one Topset tracked. You › Runs from your apps lists each app that has saved one with a switch (an app turned off stops bringing in new runs; runs already in stay), the one setting that makes Strava, Garmin Connect, Nike Run Club and others save to Health, and the last three runs brought in. A run's page names the app that recorded it. A run brings its distance, time, average and maximum heart rate, elevation gain, and splits per mile or km built from Health's distance and heart-rate samples. Topset's own exports are never read back. A run or walk tracked here that ended with no heart rate gets it later: on each Health refresh of the next 7 days, and whenever another app saves a workout, the readings Health has gained from between its start and end fill its average, its maximum and each split's average, and fill them again if more arrive. It takes at least one reading per 5 minutes, so a stray one never stands for the whole run. A run typed in stays as typed, because its start isn't exact.
- **Run detail.** A run's exercise carries an optional `run` object: average and maximum heart rate, elevation gain in metres, and up to 200 splits of metres, whole seconds and average heart rate. It is stored as one JSON column on the session's exercise, sent through sync, and read by MCP `get_sessions` as the pace, the heart rate and, at set detail, one line per split ("Mile 1 · 8:58 · 141 bpm").
- **Running records.** Fastest mile (or km) from whole splits, or from a run's average pace when it has no splits; fastest 5K, 10K and half marathon at the average pace of a run at least that long; the longest run; and the most distance in one Monday-to-Sunday week. A tie keeps the earlier day. The math lives in the shared training package with fixtures both ports run.
- **Runs and walks page.** Changed 2026-12-22, replacing the separate Running and Walking pages. Runs and walks are read by distance, not as lifts, so they leave History's lift lists for one row at the top of the tab: this week's distance, the last one and 12 small week bars. A lifter who has never run or walked sees no row, and a search still finds them by name. The row, and every way into a run or walk, opens Runs and walks: this week's distance, the last 12 weeks as bars with runs in blue and walks stacked in teal, then every run and walk under its week, each with a bar as long as its distance. Tapping a week's bar moves the list to that week. A filter shows only runs or only walks, and there adds what each has of its own: the mile time one by one with faster at the top, and the records. One run's page reads in the finished summary's order: time largest, distance, then mile time, average speed, heart rate, steps and climb small; then any record it still holds, and its splits as bars with the fastest whole one in gold.
- **Heart rate.** An iPhone has no heart-rate sensor, so heart rate comes from what the lifter wears during a tracked run, from what recorded an imported run, or is typed.
- **Walks.** Added 2026-12-20. A walk is logged and read the same way: the start sheet and Add a past run have a Run / Walk switch (Walk or Treadmill Walk), the Health import also reads walking and hiking workouts (as Walk, Treadmill Walk or Hike), and Walk, Treadmill Walk, Incline Treadmill Walk and Hike are walks on the Runs and walks page, with the fastest mile and the longest walk as their records. `get_sessions` gives a walk the same pace line. Running challenges and clubs count runs only.

## Research

### Sources

1. [Hevy 2025, Exercise performance tracking in the library](https://help.hevyapp.com/hc/en-us/articles/35382889578135-Exercise-Performance-Tracking-in-Library-Weight-Bodyweight-Cardio-and-Duration-Based-Exercises). Official docs. Records per exercise type: best time for duration, longest distance and best pace for cardio, most reps for assisted.
2. [Hevy 2025, Bodyweight vs assisted vs weighted exercises](https://help.hevyapp.com/hc/en-us/articles/38386262243223-Bodyweight-Exercises-in-Hevy-Bodyweight-vs-Assisted-vs-Weighted). Official docs. Assisted lifts log the help as a separate type from weighted bodyweight lifts.
3. [Concept2 2015 (updated 2024), 500m split: what does it mean?](https://www.concept2.com/blog/500m-split-what-does-it-mean). Official docs. Indoor rowing pace is time per 500 m; workouts are planned around it.
4. [Apple, Dividing a HealthKit workout into activities](https://developer.apple.com/documentation/healthkit/dividing-a-healthkit-workout-into-activities). Official docs. Only a swim-bike-run workout mixes activity types; in any other workout "all workout activities must use the same activity type as the containing workout".
5. [Al Sheikh Aleais et al. 2022, Acute dose-response of duration during the isometric forearm plank](https://pmc.ncbi.nlm.nih.gov/articles/PMC9365105). Peer-reviewed. 1, 2 and 3 minute planks differ in muscle thickness change, peak force loss and perceived effort.
6. [McGill, McDermott and Fenwick 2009, Comparison of different strongman events: trunk muscle activation and lumbar spine motion, load, and stiffness](https://pubmed.ncbi.nlm.nih.gov/19528856/). Peer-reviewed. Farmer's walk and other carries place high loads on the trunk; they are training, not warm-up.
7. [wger project 2025, RepetitionUnit model and unit-type migration](https://github.com/wger-project/wger/blob/master/wger/core/migrations/0021_add_unit_type_to_repetitionunit.py). Engineering report (open-source source code). A workout manager that kept time and distance as units of the repetition count added a unit type and a factor to seconds or metres for each unit.

Sources 1 to 4 are official documentation, sources 5 and 6 peer-reviewed research, and source 7 an engineering record from a team that built a workout log. Hevy's documents are self-published product documentation. Source 5 measures acute effects in 15 trained adults, not long-term training.

### What we learned

1. Seven measurement types cover the exercises strength lifters log. A commercial log uses the same split as Topset's catalog [[1]](#sources)[[2]](#sources), and an open-source one reaches the same three measures, repetitions, time and distance, from its own data [[7]](#sources).
2. Each type has a different "better": longer, farther, faster, or less help [[1]](#sources). A single e1RM chart cannot represent them.
3. Rowing pace is time per 500 m by convention [[3]](#sources); other cardio uses time per mile or kilometre.
4. Hold duration changes the training effect [[5]](#sources), so the time held is worth recording exactly.
5. Carries are hard training for the trunk and grip [[6]](#sources) and warrant planned progression like lifts.
6. HealthKit keeps one activity type per workout [[4]](#sources), so cardio inside a Topset workout reaches Health as its own workout of the matching type, beside the strength workout.
7. Storing time or distance in the repetition field works until something has to compare or convert it, and then each value needs its kind and a base unit [[7]](#sources). Separate fields in seconds and metres give that from the start.

## Alternatives considered

**A separate screen for timed and cardio exercises.** A large ring timer is easier to read from the floor, and a cardio card with big distance, time and pace fields reads like a cardio app. It loses because timed lifts would look unlike every other lift, past sets would hide behind dots, and supersets of a carry with a lift would need a third layout.

**Typed times, no timer.** The fewest moving parts: the Time cell is prefilled with the target and the check logs it. It loses because the lifter then needs another app's timer for every plank, which breaks one-tap logging and records the target instead of the hold.

**One distance unit for everything.** Simpler formatting and one setting. It loses because a carry in miles or a rower piece in yards does not match the equipment's display, which forces conversion mid-set.

**Leave non-lift exercises out.** Topset is a strength log, and leaving cardio to a cardio app is defensible. It loses because the catalog already holds these 66 exercises, programs use them, and an AI that proposes them would get a plan the phone cannot run.

## Tradeoffs and risks

The table's columns now depend on the exercise, so every view that draws sets (table, superset card, keypad, Live Activity, summary, history, export) has to read the type. The risk is a view that still assumes reps; contract tests on the encoder and a check over every catalog tracking value in the set formatter limit it.

The hold timer is the first live timer inside a set row. If it ever costs a frame, the row falls back to the typed time, which is always available.

A run from Apple Health and the same run typed by hand would count twice. The sheet says runs come in on their own, and a lifter can delete either from the day.

Cardio gets no automatic progression. If lifters log cardio often enough to want it, a pace rule can be added under a new RFC.
