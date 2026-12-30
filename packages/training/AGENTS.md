# packages/training

Pure training math for Topset. Read FORMULAS.md for what each formula does and why, and update it when a formula changes.

## Rules

- Pure functions only. No I/O, no clocks, no randomness, no dependencies. Inputs in, numbers out.
- Loads are pounds in every field and in the math. Display strings read the
  lifter's unit through `src/units.ts` (`formatLb`, `unitSymbol`, `loadText`),
  never a hard-coded "lb" or "kg". Pounds stay the default, so fixtures read
  pounds. RPE is a whole number from 6 to 10.
- Field names match packages/schema (the Zod contract). Inputs take only the fields the math reads.
- Every behaviour change starts as a case in `fixtures/*.json`, worked by hand. The Swift port runs the same files, so a fixture change is a contract change.
- Keep the speed budgets in `test/perf.test.ts` green. Do work once and cache by input (see `barbellLoads`, `muscleCredits`).
- `because` strings are the house voice: short, plain, at most 80 characters.
- Files under 200 lines, functions under 60.

## Commands

- `pnpm verify`: typecheck, lint, tests. Must pass with zero warnings.
- `pnpm vitest run test/<file>`: one test file.

## Where things live

- `src/` one file per measure; `src/progression/` for nextTarget; `src/summary.ts` composes the progress-report figures; `src/liftGym.ts` the bar or stack each lift is loaded on; `src/exerciseNameIndex.ts` matches other apps' exercise names to the catalog (server search and phone import); `src/programFit.ts` the fit check every program review heads with; `src/constraintAreas.ts` the body areas a lifter's limits name, for the fit check and swaps.
- `fixtures/` shared JSON cases (e1rm, hard-sets, set-style, volume, loads, progression, readiness, prs, trend, flags, adherence, periods, recovery, summary, exercise-names, warmups, calibration, in-session, session-start, range-fit, harder-lift, block-ramp, body-trend, pace, block-review, rating-offset, today-reading, swaps, fit, wilks, wilks-standing, lift-levels, lift-strength, block-goals, check-in, coach-read, muscle-jobs, run-records).
- `test/` fixture runner, invariant tests, perf budgets. Tests read `../catalog/exercises.json`.
- `test/sim*.ts` and `test/simulation.test.ts`: simulated lifters (personas, a body that gets stronger, life events) run through a year in the order the app runs the math, then checked. A finding names its check, lifter, lift and date; trace it with that lifter's seed. Some checks must never fail; the rest have a budget per lifter.
- `test/simEdgeLifters.ts`, `simLifters.ts`, `simRecord.ts`: 14 edge-case lifters (tiny kg loads, very strong, ratings off or missing, injuries, layoffs, hotel gyms, assisted pull-ups, each rule) train a year with every call into the math recorded. `writeSimLifters.ts` writes the recording before the Swift tests, and `DoubleProgressionTests` and `CalibrateLoadTests` (apps/ios TrainingTests) replay every call through the Swift port, so a change here that the port doesn't match fails Swift CI. Record any new call the sim makes into the math the same way.
