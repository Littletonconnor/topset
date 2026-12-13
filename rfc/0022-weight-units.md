# RFC 0022: Weight units

Status: Accepted (13 Dec 2026).

## Summary

Most lifters outside the United States train with kilogram plates and think in kilograms. A log that shows only pounds makes them convert every set in their head, mid-workout, and turns a round 100 kg into 220.5 lb on every screen. Topset is meant to be the best place to log a set, so the lifter's own unit has to be a first-class choice.

This RFC adds one setting, pounds or kilograms, chosen with a native menu in You › Units and equipment. Topset keeps one canonical unit in storage and on the wire, pounds as a full-precision number, and converts only at the edges: when a person reads a number and when a person types one. Every load Topset computes for a kilogram lifter (plate math, rounding to the gym, progression steps, milestones) is computed in kilograms, so a kilogram lifter never sees a converted remainder such as 99.8 kg. Logged sets are never rewritten when the setting changes. AI tools read the lifter's unit from `get_athlete` and receive every display string already in it.

## Problem

Unit errors are a known source of expensive failure: a spacecraft was lost because one team's software produced pound-force seconds where another expected newton seconds [[1]](#sources). The lesson recorded in that report is not to avoid units but to make each value's unit explicit at every interface. Topset has three such interfaces: storage, the phone's screens, and the numbers AI tools read and write.

### One unit for every lifter

Competition rules specify bars of 20 kg and 15 kg and discs from 25 kg down to 0.5 kg [[2]](#sources), and gyms outside the United States are equipped the same way. A kilogram lifter in a pounds-only app converts each set before logging it, which costs time between sets and invites the exact errors the importer already guards against when it reads kilogram files ([RFC 0017](0017-history-import.md)). Every widely used strength log offers the choice: one converts all weights, history and plates when the unit changes [[3]](#sources), another sets a global unit with a per-exercise override [[4]](#sources). What changes: the lifter picks a unit once, and Topset shows and accepts that unit everywhere.

### Rounding a converted value

The quarter-pound rule on stored loads (`Lb` is a multiple of 0.25 in `packages/schema/src/primitives.ts`) cannot hold kilogram loads: 20 kg is 44.0924524 lb. Rounding that to 44 lb and converting back gives 19.96 kg, and errors grow when such values are added, as plate math and progression do. A double-precision number carries 15 to 17 significant digits [[5]](#sources), so a kilogram value stored as exact pounds and converted back returns the same kilogram value to far more places than any screen shows. What changes: stored loads keep full precision, and rounding happens only once, for display.

### Arithmetic in the wrong unit

A step of 2.5 kg expressed in pounds is 5.51155655 lb. Topset's rounding to the gym (`Loads.snap`), progression increments and plate math work in pounds today, so a kilogram lifter's suggestions would land between plates and display as 61.24 kg. The Quantity pattern separates the amount from its unit and converts at defined points instead of inside arithmetic [[6]](#sources). What changes: every load Topset proposes is computed in the lifter's unit from that unit's equipment, then stored in pounds.

## Goals

1. **The lifter's unit everywhere.** With kilograms chosen, no screen, widget, Live Activity, notification or export shows a load in pounds. Checked by SwiftLint: user-facing strings may not spell a weight unit outside the one formatter.
2. **Lossless round trip.** Any load typed in either unit and shown again reads exactly as typed, to two decimal places. Checked by tests over every 0.25 step from 0 to 500 in both units.
3. **No stray remainders.** Every load Topset suggests for a kilogram lifter is a multiple of that gym's kilogram step. Checked by the training fixtures run in both units.
4. **History unchanged.** Switching units changes no logged set. Checked by a store test that switches twice and compares every stored load.
5. **AI speaks the lifter's unit.** Every display string an MCP tool returns uses the lifter's unit, and `get_athlete` names it. Checked by MCP contract tests for a kilogram athlete.
6. **Still instant.** Formatting a load stays within RFC 0008's budgets (tap to visible change in one frame with at most 8 ms of main-thread work; log a set in at most 50 ms). The formatter is a pure function over a number and the unit, with no formatter object made per call or per view body. Checked by a perf test that formats 10,000 loads in under 10 ms.

## Proposal

### 1. Pounds in storage, at full precision

The database, the sync protocol, the JSON export and every MCP number keep pounds, under the same `_lb` names. One canonical unit means one migration-free schema, one set of server math, and no row whose meaning depends on a setting. `Lb` drops its quarter-pound rule and keeps its range of 0 to 2,000. Conversion uses the exact definition, 1 lb = 0.45359237 kg [[7]](#sources).

This comes first because every other part relies on it: a value that is lossless in storage can be shown in either unit, and a value rounded in storage cannot.

### 2. One setting, chosen natively

`Settings` gains `units: "lb" | "kg"`, synced like every other setting. A new lifter starts with the unit their phone's region uses for body weight, read from `Locale.measurementSystem` (metric gives kilograms, US gives pounds) [[8]](#sources). You › Units and equipment shows a single row, Units, as a SwiftUI `Picker` (the native equivalent of an HTML `<select>`) in menu style: the current value with an up-down chevron, opening a system menu with Pounds and Kilograms. A pull-down menu is the recommended control for a short list of choices, shown in place rather than on another screen [[9]](#sources)[[10]](#sources). The footer text under the row is removed: the menu is self-explanatory, and the voice rules ([RFC 0020](0020-voice-and-tone.md)) keep supporting text for what the lifter cannot see.

### 3. Convert at the edges, compute in the lifter's unit

The phone has one formatter for loads. It takes pounds and the setting and returns the number and its unit: whole numbers without decimals, otherwise at most two decimals with trailing zeros dropped (102.5 kg, 61.25 kg). Estimated one-rep maxes and changes stay whole numbers in either unit. Typed values go the other way: the number is read in the lifter's unit and stored as exact pounds. The CSV export, which people open in spreadsheets, writes loads in the lifter's unit and names it in the column header, as `Weight (kg)`.

Topset's own arithmetic on loads takes the unit as an input: rounding to the gym, progression steps, plate math, warm-ups and milestones convert pounds to the lifter's unit, compute on that unit's grid, and convert the result back. Every screen reads the setting through one observable value (SwiftUI redraws any view that read an observable value when it changes, much as a React component re-renders when its state changes), so a change redraws every load on screen without a relaunch.

### 4. Switching units

Switching changes how numbers read, and never a logged set. Equipment follows the unit, because a lifter who switches has kilogram plates: each gym's bar, plates, dumbbell range and machine step, and the default progression steps, move to the nearest standard equipment in the new unit (45 lb bar to 20 kg; 45, 35, 25, 10, 5, 2.5 lb plates to 20, 15, 10, 5, 2.5, 1.25 kg). Switching back maps to the nearest standard pounds again, which restores the usual pound gym. The lifter can edit any gym afterwards.

### 5. AI tools

`get_athlete` returns `units`. Every display string a tool returns (sets, e1RM, changes, report figures, insight figures) uses the lifter's unit, so a model that quotes Topset quotes the lifter's numbers. Numeric fields stay pounds under their `_lb` names, so a tool's schema means the same thing for every lifter. The server instructions tell the model to write to the lifter in their unit and to put loads into `_lb` fields as pounds; the server then rounds each AI-written load to what the lifter's default gym can load, with the same rounding Topset uses for its own suggestions (part 3), so a converted 220 lb lands on 100 kg on a kilogram gym and never on a weight the plates cannot make. The insight check that every number in an AI's text appears in the figures reads `kg` as well as `lb`.

### 6. Guardrails

The `pounds_only` SwiftLint rule and the `topset/pounds-only` lint rule are replaced by one rule each way: a user-facing string may not spell a weight unit (`lb`, `kg`, pounds, kilograms) outside the load formatter, so a new screen cannot hard-code either unit.

### 7. Decisions this replaces

This RFC supersedes the pounds-only parts of earlier decisions, which otherwise stand: the "Units in the type" rule in [RFC 0003](0003-types.md) (loads stay in a pounds type, and display converts), the pounds-only lint rules in [RFC 0004](0004-lint.md) (replaced by part 6), the "pounds only" voice check in [RFC 0006](0006-runtime-verification.md) and the "Pounds only" voice rule in [RFC 0020](0020-voice-and-tone.md) (both now read "the lifter's unit"). The root `AGENTS.md` rule "Pounds only" is rewritten to match on acceptance.

## Research

### Sources

1. [NASA 1999, Mars Climate Orbiter Mishap Investigation Board Phase I Report](https://llis.nasa.gov/llis_lib/pdf/1009464main1_0641-mr.pdf). Official report. Root cause: ground software output in English units where metric was required.
2. [International Weightlifting Federation, Technical and Competition Rules, Equipment](https://iwf.sport/weightlifting_/equipment/). Official specification. Bar and disc masses, including 2.5, 1.25 and 0.5 kg change discs.
3. [StrongLifts, How to Set Your Weight Unit](https://support.stronglifts.com/article/172-weight-unit). Vendor documentation. Converts all weights, history and plates on a unit change, rounding to loadable plates.
4. [Hevy, How to change units](https://help.hevyapp.com/hc/en-us/articles/34953292892823). Vendor documentation. Global weight unit plus a per-exercise override.
5. [Goldberg 1991, What Every Computer Scientist Should Know About Floating-Point Arithmetic](https://dl.acm.org/doi/10.1145/103162.103163). Peer-reviewed (ACM Computing Surveys). IEEE 754 double precision and its rounding behaviour.
6. [Fowler, Quantity](https://martinfowler.com/eaaDev/Quantity.html). Engineering pattern (secondary, from Analysis Patterns). Amount and unit kept together; conversion at defined points.
7. [NIST SP 811, Guide for the Use of the International System of Units, Appendix B](https://www.nist.gov/pml/special-publication-811). Official. 1 lb (avoirdupois) = 0.45359237 kg exactly.
8. [Apple, Locale.MeasurementSystem](https://developer.apple.com/documentation/foundation/locale/measurementsystem). Official documentation, iOS 16 and later. The region's measurement system: metric, US or UK.
9. [Apple Human Interface Guidelines, Pickers](https://developer.apple.com/design/human-interface-guidelines/pickers). Official guidance. Short lists belong in a pull-down button; show choices in context.
10. [Apple, MenuPickerStyle](https://developer.apple.com/documentation/swiftui/menupickerstyle). Official documentation, SwiftUI on iOS 14 and later. A picker shown as a menu button.

### What we learned

1. Unit failures come from interfaces where a number travels without its unit, not from offering more than one unit [[1]](#sources)[[6]](#sources). Topset keeps one unit at every machine interface and converts only for people.
2. Popular logs either convert everything on a switch [[3]](#sources) or let the unit vary per exercise [[4]](#sources). A per-exercise unit makes every comparison across lifts a conversion, so this RFC keeps one unit per lifter.
3. Rounding in storage loses kilogram values; full precision keeps them [[5]](#sources)[[7]](#sources).
4. Kilogram gyms load in jumps set by their smallest plates, 1 kg to 2.5 kg for a pair [[2]](#sources), so suggestions must be computed on the gym's own grid, not converted from a pound grid.
5. Platform guidance favours an in-place menu for a two-item choice [[9]](#sources)[[10]](#sources).

## Alternatives considered

**Store each load in the unit it was logged in, with a unit column.** Its best case is that no value is ever converted for storage. It puts a unit on every load in every table and tool, doubles the server's math paths, and makes every cross-session comparison convert anyway. Full-precision pounds give the same exactness with one unit.

**Store kilograms instead of pounds.** Kilograms are the SI unit, but every row, fixture and tool today is pounds; switching the canonical unit is a migration of all data for no gain in precision.

**Let AI tools read and write in the lifter's unit.** Its best case is that a model never converts. It makes the meaning of every numeric field depend on a setting the model must read first, so a model that skips `get_athlete` writes 100 lb for 100 kg. Fixed pounds in numbers, the lifter's unit in display strings, and server rounding for AI-written loads keep the schema constant and the lifter's view correct.

**Keep pounds only.** It avoids every part of this work and keeps out lifters who train in kilograms, who are most lifters outside the United States.

## Tradeoffs and risks

Every load string on the phone and the server goes through one formatter, which is a wide change once and a narrower rule afterwards. A model that ignores the instructions and writes kilograms into an `_lb` field proposes a load 2.2 times too light; the proposal is still reviewed by the lifter before it changes anything, and the instructions and tool descriptions name the unit on every load field. Revisit if lifters ask for per-exercise units, for example kilogram barbells with pound dumbbells in the same gym.
