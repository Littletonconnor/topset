# RFC 0017: History import

Status: Accepted (2026-12-12).

## Summary

A lifter who moves to Topset arrives with months or years of training in another app. Until that history is in Topset, first targets start from nothing, bests and estimated one-rep maxes (e1RM) are empty, and the lifter's AI reads a blank record. The objective is that the history arrives in one pass, from the file the other app already exports, with no question asked that the file can answer: a file shared to Topset opens the import, the source app and unit are detected, exercise names map to the catalog on their own, and the lifter reviews only the names that are genuinely unclear.

This RFC extends the importer that already reads Strong, Hevy and plain CSV files. It adds MacroFactor and Fitbod, opening a file straight from the share sheet, unit inference, a three-way exercise match that remembers the lifter's answers, duplicate detection that works across apps and without start times, and a preview that shows the bests the import will set. Imports stay file-based: none of these apps except one offers an official API, and Apple Health stores no sets for strength workouts.

## Problem

Switching cost is the main reason people stay in a training app they have outgrown: the log is the product, and leaving it means starting the record again [[9]](#sources). Every widely used tracker can export a file, but each writes a different layout, unit convention and exercise vocabulary [[1]](#sources)[[2]](#sources)[[3]](#sources)[[4]](#sources)[[5]](#sources). An importer that understands only some of them, or that asks the lifter to translate columns and names by hand, fails at the moment the lifter is deciding whether to stay.

### Getting the file in

The importer today starts from a Files picker inside setup or Settings. The lifter has to export from the other app, save the file somewhere, open Topset, find Import and then find the file. iOS lets an app declare the document types it opens, so that it appears in the share sheet of any app that shares such a file [[6]](#sources). Without that declaration, Topset is absent from the share sheet the other app shows right after its export, which is the one moment the file is in front of the lifter.

### Formats Topset cannot read

`apps/ios/Packages/TopsetKit/Sources/Store/Import/` reads three layouts. MacroFactor's workout log export has one row per set with the columns `Date, Workout Duration, Workout, Exercise, Exercise Base Weight (kg), Set Type, Weight (kg), Reps, RIR, Duration, Distance short (m), Distance long (km)`, a date with no time, a separate base weight for machines and sleds, reps in reserve (RIR) instead of RPE, and text that is UTF-8 encoded twice [[1]](#sources)[[10]](#sources). Fitbod's export has `Date, Exercise, Reps, Weight(kg), Duration(s), Distance(m), Incline, Resistance, isWarmup, Note, multiplier`, always in kilograms [[11]](#sources). Both fall through to "This file isn't one of those" today.

### Questions the file could answer

Strong's export has no unit column [[2]](#sources), so the review screen asks every Strong user which unit their app used. Many files settle it on their own, but only through loads that exist in one unit alone: 1.25 kg plates give fractions of .25 and .75, and metric dumbbells step by 2 kg (14, 18, 22). Round loads such as 45, 135, 225 or 102.5 are ordinary in both units and settle nothing. A lifter who already logs in Topset gives a second signal, because the same lifts should carry similar numbers.

### Exercise names

Each app names exercises from its own catalog: Strong and Hevy write `Bench Press (Barbell)`, MacroFactor writes `Neutral Grip Plate-Loaded Machine Row` [[10]](#sources). The current matcher accepts an exact name or alias and turns everything else into a new exercise of the lifter's own. A near miss such as `DB Incline Press` therefore becomes a separate exercise with its own history, which splits the record and hides progress from the lifter and the AI. The opposite error, a confident wrong match, is worse, because it merges two lifts' numbers silently. Record-linkage research has handled this since 1969 by sorting candidate pairs into three bands, match, possible match for human review, and non-match, so that people review only the middle band [[7]](#sources); token-based similarity with a character-level score inside each token is the most accurate family of name matchers in comparative studies [[8]](#sources).

### Duplicates

Workouts are skipped today when one already starts in the same minute. MacroFactor has no start time, so that test never matches, and a lifter who moved from Strong to Hevy has the same Strong workouts in both exports at different times. Importing both doubles every best's evidence and every week's sets.

## Goals

1. Topset appears in the share sheet for CSV files and CSV text, and sharing an export opens the import review with no further taps once Topset is open. Checked by a UI test that opens a CSV URL.
2. Exports from MacroFactor, Strong, Hevy, Fitbod and Topset itself are detected with no question about the source. Checked by fixture files per source in `HistoryFileTests`.
3. The unit question appears only when the file does not name its unit and the loads do not settle it. Checked by fixtures in pounds and kilograms with no unit column.
4. Exercise names known to each source's catalog match without review; the review step lists only possible matches. Checked by a fixture list of each source's 50 most common names, all matched, and a test that no name is matched below the review threshold.
5. Importing the same history twice, or the same workouts from two apps, adds nothing the second time. Checked by importer tests, including a fixture of one workout exported in pounds by one app and in kilograms by another.
6. The preview names the bests the import will set before anything is written, and one undo removes everything the import added. Checked by importer tests.
7. A 2,000-workout file reaches the preview within 1 second and is written within 5 seconds on an iPhone 15, off the main thread. Checked by a perf test in `TopsetUITests`.

## Proposal

![The import pipeline: a file arrives from the share sheet or Files, is detected and read into workouts, exercises are matched in three bands, duplicates are removed, the preview shows bests, and one batch is written with undo](assets/0017-import-pipeline.svg)

The parts are ordered by how much of the lifter's effort each removes.

### 1. Open from the share sheet

The app declares that it opens comma-separated text (`public.comma-separated-values-text`), tab-separated text and Excel workbooks (`org.openxmlformats.spreadsheetml.sheet`) [[6]](#sources). A file shared to Topset arrives through SwiftUI's `onOpenURL`, the hook that receives URLs handed to the app (the counterpart of a web app's route handler). The root view presents the import review as a sheet from wherever the lifter is; during setup, the Import step consumes it in place. The Files picker stays for files already saved.

Declaring document types only covers apps that share a file. An app that hands the share sheet its export as text or raw data, rather than as a file, gets no "Open in" entry for any app, and iOS lists document-type apps after the share-sheet row's recent apps, where the lifter has to scroll to find them [[13]](#sources). So Topset also ships a share extension: a small separate program, bundled inside the app, that iOS runs inside the sharing app's share sheet (the counterpart of a browser extension's content script, which runs in another page). Its activation rule, a predicate in its Info.plist, lists it only for items that are Excel workbooks, comma-separated, tab-separated or plain text [[14]](#sources), so it does not appear when the lifter shares a photo or a link.

The extension cannot open the database or the app. It writes the shared bytes to a folder in the App Group, the container that the app and its extensions share by entitlement [[15]](#sources), and shows one line: "Saved for Topset. Open Topset to review the import." When the app next comes to the foreground, it moves the newest waiting file out of that folder and opens the same import review as a file shared through `onOpenURL`. Text that has no header row with at least two columns is refused in the extension itself, so a shared note never reaches the review.

The Import screen lists the export path for each app in that app's words, so the lifter does not need to search: MacroFactor, More › Data Export › Granular Export › Export Workout Log [[1]](#sources); Strong, Settings › Export Strong Data [[2]](#sources); Hevy, Settings › Export & Import Data › Export Workouts [[3]](#sources); Fitbod, Settings › Export Workout Data [[11]](#sources).

### 2. One reader per source

`HistoryFile` gains a format registry: each source is a value with a header fingerprint, a column map and its own rules, in its own file. Detection reads the header, normalized, and picks the source whose required columns are all present, most specific first.

- **MacroFactor.** Repair double-encoded text when the byte-order mark appears as `ï»¿`, and only then. A workout is a run of rows sharing date, duration and workout name. The load is `Weight` plus `Exercise Base Weight`. RPE is `10 − RIR`, rounded to a whole number; an RIR of 4 or more maps to RPE 6, Topset's floor, which already means four or more reps left. Loads of exercises done with two dumbbells are halved, because the export records both dumbbells together [[10]](#sources) and Topset logs one dumbbell's weight. The start time is unknown, so the workout is placed at noon local time and marked as having no time. The title is the day name in brackets, `Push/Pull/Legs (Push)` becoming `Push`. The export arrives as an Excel workbook (`.xlsx`, a zip of XML files) whose `Workout Log` sheet holds the same columns [[16]](#sources); the reader opens it on the phone without a new dependency, using the zip's directory, a small XML reader and Apple's Compression framework, and turns date-formatted cells back into dates.
- **Fitbod.** Kilograms always; `isWarmup` marks warm-ups; dates carry their own offset.
- **Strong, Hevy, Topset.** As today.
- **Any CSV.** As today, by column synonyms.

Every source maps its set types the same way: warm-up sets stay warm-ups; failure sets without an RPE get RPE 10; drop, myo and mini sets are working sets. Timed and distance-only rows are left out and counted, as today.

### 3. Units

Topset stores pounds. A header that names its unit wins. Otherwise the reader looks only for loads that are evidence of kilograms, because round pound loads are also common kilogram loads and the reverse: 45, 135 and 225 are ordinary in both, and 2.5 lb plates make 102.5 lb as easy as 102.5 kg. Loads that are multiples of 2.5 therefore count for neither side. Two kinds of load count for kilograms: a fractional part of .25 or .75, which needs 1.25 kg plates, and a whole number below 60 that is even but not a multiple of 5 (12, 14, 16, 18, 22, 24, 26, 28), which matches the 2 kg steps of metric dumbbells and not the 5 lb steps of imperial ones.

A file with at least 30 weighted sets in which at least 10 percent of loads are kilogram evidence is read as kilograms, and the review shows the unit as a filled choice the lifter can change. When the lifter already has workouts in Topset, the reader also compares the file's best sets on lifts both share with the phone's: a median ratio between 0.85 and 1.15 reads as pounds, between 0.40 and 0.50 as kilograms. Any other file asks, with no unit preselected, because a wrong default multiplies or divides every load by 2.2. Kilograms convert at 2.2046226218 and round to 0.1 lb.

### 4. Exercise matching in three bands

Each imported name is scored against the catalog and the lifter's own exercises, and lands in one of three bands [[7]](#sources):

- **Sure.** An exact name or alias, a name from the source's mapping table, or a name the lifter already resolved for that source. Matched with no review.
- **Possible.** The best candidate scores above the lower threshold but not the upper, or the top two candidates score within 0.05 of each other. Listed on the review step with the best candidate filled in, so one tap confirms.
- **None.** Nothing scores above the lower threshold. Becomes the lifter's own exercise, as today, and is listed so the lifter can point it at a catalog exercise instead.

The score works on words, not characters: names are lowercased, punctuation removed, abbreviations expanded (`db` dumbbell, `bb` barbell, `ohp` overhead press, `rdl` Romanian deadlift), and equipment in brackets read as equipment. Each name's words are compared with each candidate's using a character-level similarity inside a word-level weighting that counts rare words more than common ones [[8]](#sources). An equipment mismatch, such as barbell against dumbbell, caps the score below Sure.

Scores run from 0 to 1. The starting cut-offs are 0.92 for Sure and 0.60 for Possible; the inner character-level match counts two words as the same above 0.90, the value the comparative study used [[8]](#sources). The rule and its three bands are fixed; only these numbers are tuned, against each source's mapping-table fixtures, so that every fixture name lands Sure and no wrong pair scores above 0.60.

Each source has a mapping table in `packages/catalog`, the same way the catalog's aliases are kept, covering that app's most-logged exercise names. The lifter's own answers are saved per source and name, so a second file from the same app never asks again.

### 5. Duplicates

A workout is a duplicate when the phone already has one on the same local date whose working sets, as exercise, load and reps, are at least 80 percent the same. The comparison runs after unit conversion and dumbbell halving, on the loads as Topset would store them; two loads are equal within 1 lb or 1 percent, whichever is larger, which absorbs rounding to 0.1 lb and kilogram plates that land between pound values. Reps must match exactly. This replaces the same-minute test. It catches the same workout exported by two apps, and MacroFactor workouts with no time. Workouts with the same date but different sets, such as two sessions in a day, both stay.

### 6. Preview that shows the profile it builds

Before anything is written, the review shows what the import brings: the source, workouts, sets, date range, duplicates left out, and the e1RM each main lift will start from, with the set that set it, such as Bench Press 245 lb from 225 × 3 @ 9. The numbers come from the same training math the app uses after a workout. Below that sits the possible-match list, then new exercises. One button imports.

### 7. Writing and undo

The import is written by a background model actor, a SwiftData context that runs off the main thread (comparable to a web worker with its own database connection), as one `ImportBatch`. Every workout is a finished session with source `import`, so it syncs, counts toward progress, appears in History, and reads to the AI as imported history. Undo in Settings › Import history removes the batch's workouts and the exercises the batch created that nothing else uses. The batch itself lives only on the phone; each of its workouts carries the batch id there, and undo queues one session delete per workout in the outbox, the same delete the app already sends when a lifter deletes a workout. The server, and so the AI, loses them on the next sync. No schema or route change is needed. Saved name answers stay, because they remain correct.

### Out of scope

- **Live sync from another app.** Of these apps only Hevy has an official API, and only for its paid tier [[3]](#sources). Re-importing a newer export adds only what is new, which covers the same need without an account link.
- **Apple Health strength workouts.** HealthKit records a strength workout's type, time, duration and energy, but no exercises, sets, reps or loads [[12]](#sources). Such a workout cannot set a best or an e1RM, so none is imported.
- **Spreadsheet files.** Every supported app exports CSV. A source that exports only spreadsheets needs a reader for the zipped XML format and is a separate decision.

## Research

### Sources

1. [MacroFactor 2026, Export Your Data (Workouts)](https://help.macrofactorapp.com/en/articles/356-export-your-data). Official docs. Export paths; does not list columns.
2. [Strong 2021, Can I export my workout data?](https://help.strongapp.io/article/235-export-workout-data). Official docs. CSV export path; no unit stated.
3. [Hevy 2026, How to Import Strong App CSV Files and Export Your Data in Hevy](https://help.hevyapp.com/hc/en-us/articles/38001424401943-How-to-Import-Strong-App-CSV-Files-and-Export-Your-Data-in-Hevy), and the Hevy API (`/v1/workouts`, `/v1/workouts/events`, API key for Pro members). Official docs.
4. [Fitbod 2026, What kind of data do we store?](https://help.fitbod.me/hc/en-us/articles/360004702573-What-kind-of-data-do-we-store). Official docs. Fitbod stores exercises, sets, reps and weight; the export layout is not documented.
5. [Repstack 2026, Strong CSV import](https://repstack.pages.dev/import/strong-csv/). Engineering report from an app that imports Strong files.
6. [Apple, CFBundleDocumentTypes](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundledocumenttypes) and [onOpenURL](<https://developer.apple.com/documentation/swiftui/view/onopenurl(perform:)>). Official docs, iOS 26.
7. [Fellegi and Sunter 1969, A Theory for Record Linkage](https://doi.org/10.1080/01621459.1969.10501049). Peer-reviewed. Three decision bands with clerical review for the middle band.
8. [Cohen, Ravikumar and Fienberg 2003, A Comparison of String Distance Metrics for Name-Matching Tasks](https://www.cs.cmu.edu/~wcohen/postscript/ijcai-ws-2003.pdf). Peer-reviewed workshop paper. Hybrid token and character scores matched names best.
9. [Setgraph 2026, Workout tracking apps: compare features and plan a safer switch](https://setgraph.app/articles/best-workout-tracking-apps). Secondary, industry. History export and import as the deciding factor in switching.
10. macro-hevy 2026, MacroFactor-to-Hevy importer, repository notes on the MacroFactor workout log export (github.com/rafaelmmedeiros/macro-hevy). Engineering report: columns, encoding, base weight, set types, no start time.
11. Fitbod-to-Hevy migration script 2021 (gist.github.com/Mikulas/155b1fa36b3aab10cd0857f281ae85ca). Engineering report: Fitbod CSV column order and formats.
12. [Apple, HKWorkout](https://developer.apple.com/documentation/healthkit/hkworkout). Official docs, iOS 26: activity type, dates, duration, energy, distance, events; no set data.

13. [Apple, App Extension Programming Guide: Share](https://developer.apple.com/library/prerelease/content/documentation/General/Conceptual/ExtensibilityPG/ExtensionScenarios.html), and the developer forum report "File Sharing: 'Open in App' option is not available along with Share extension" (developer.apple.com/forums/thread/735383). Official docs (archived) and an engineering report: share extensions receive items of any form; "Open in" and "Copy to" need a file.
14. [Apple, NSExtensionAttributes](https://developer.apple.com/documentation/bundleresources/information-property-list/nsextension/nsextensionattributes) and [App Extension Keys](https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/AppExtensionKeys.html). Official docs: `NSExtensionActivationRule` as a predicate over the shared items' type identifiers.
15. [Apple, Configuring app groups](https://developer.apple.com/documentation/xcode/configuring-app-groups). Official docs, Xcode 26: a container shared by an app and its extensions.
16. MacroFactor workbook readers 2026 (github.com/joshuawyadao/MacroFactor-Workout-Bridge, github.com/steradrian/gains pull 114). Engineering reports: the workout export is `.xlsx` with a `Workout Log` sheet and pound headers `Weight (lb)` or `Weight (lbs)`.

Sources 10, 11 and 16 are read from code and notes, not from the apps' own documentation; neither MacroFactor nor Fitbod publishes its column layout. The MacroFactor claim that two-dumbbell exercises export the total of both dumbbells comes from source 10 alone.

### What we learned

1. Every supported app exports one row per set, so one reader with per-source column maps covers them [[2]](#sources)[[3]](#sources)[[10]](#sources)[[11]](#sources).
2. Unit handling differs: Hevy and MacroFactor name the unit in the header, Fitbod is always kilograms, Strong does not say [[2]](#sources)[[5]](#sources)[[10]](#sources)[[11]](#sources).
3. Start times are missing from MacroFactor's export, so duplicate detection cannot rely on time [[10]](#sources).
4. Only Hevy offers an official API, and it needs a paid account [[3]](#sources). MacroFactor's only programmatic route is its private database, reached with the user's password, which is not an interface it offers to others.
5. Apple Health carries no set data for strength training, so it cannot backfill bests [[12]](#sources).
6. A middle band reviewed by a person keeps both error kinds low; full automation trades one for the other [[7]](#sources)[[8]](#sources).

## Alternatives considered

**Ask the lifter to map columns.** A column-mapping screen reads any CSV. It wins for rare apps, but it moves the work onto the lifter for the common ones, where the layout is known. The generic CSV reader covers rare apps by synonyms instead.

**Match every name automatically.** No review step is the fastest flow. It loses because a wrong match merges two lifts' histories without the lifter seeing it, and the AI then reasons from the merged numbers [[7]](#sources).

**Ask about every unmatched name.** Safest for data, but MacroFactor's names are specific enough that a first import could ask dozens of questions, which is the friction this RFC removes. Mapping tables and saved answers keep the list short.

**Server-side import.** Uploading the file to the API would let the web read it too. It loses because the phone owns logging and must work offline (RFC 0008 territory), and a 2,000-workout file is read on device in under a second.

**Hevy live sync.** Covered under Out of scope; it is a separate, later decision.

## Tradeoffs and risks

- **Undocumented formats change.** MacroFactor and Fitbod do not publish their layouts. Detection fails closed: an unrecognised header falls back to the generic reader or the "isn't one of those" message, never to a wrong reading. Fixture tests pin each layout, and a changed layout reported by a lifter is a fixture and a column map.
- **Dumbbell loads.** Halving MacroFactor's two-dumbbell loads rests on one source [[10]](#sources). A fixture from a real export pins it; if a real export shows one dumbbell's weight, the halving is removed.
- **Undo after reinstalling.** The batch record is phone-only, so after a reinstall imported workouts can be deleted one by one but not as a batch.
- **Unit inference can be wrong** on a short file of round numbers. The inferred unit is shown and changeable before import, and the import can be undone.
- **Thresholds need tuning.** The starting cut-offs are revisited if lifters often change a Possible guess or report a wrong Sure match.
- **Large imports and sync.** Each imported workout syncs as a session through the outbox. If a large import takes more than a minute to reach the server, a bulk route is the next step.
