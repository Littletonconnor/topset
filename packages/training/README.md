# @topset/training

Topset's training math: estimated maxes, volume, readiness, records, and what to lift next.

It is a set of pure TypeScript functions with no dependencies. They read no clock, database or network, so the same input always gives the same answer. The server uses them for every number it returns, and the iPhone app runs a Swift port of them offline. An AI connected to Topset quotes these numbers and never works them out itself.

How each number is worked out, and why, is in [Training formulas](FORMULAS.md).

## Usage

The package is private to this repository. Add `"@topset/training": "workspace:*"` to a package's dependencies, then import from the file that defines a function. There is no index file.

Estimate a one-rep max from a set of 185 × 8 at RPE 8:

```ts
import { setE1rm } from "@topset/training/e1rm.ts";

setE1rm({ type: "working", load_lb: 185, reps: 8, rpe: 8 }, { tracking: "weight_reps", loading_type: "barbell" });
// { e1rm_lb: 247, load_lb: 185, reps: 8, rir: 2, rpe_assumed: false }
```

Ask what to lift next time, after three sets that all reached the top of a 6–8 range:

```ts
import { nextTarget } from "@topset/training/progression/nextTarget.ts";

const set = { type: "working", load_lb: 185, reps: 8, rpe: 8 } as const;

nextTarget({
  rule: { kind: "double" },
  prescription: {
    sets: 3,
    reps: { min: 6, max: 8 },
    rpe: { min: 7, max: 8 },
    target: { kind: "load", load_lb: 185 },
    scheme: "straight",
    step_lb: null,
  },
  exercise: { loading_type: "barbell", tracking: "weight_reps" },
  history: [{ local_date: "2026-12-02", sets: [set, set, set] }],
  current_load_lb: 185,
});
// load_lb: 190, decision: "add_load", because: "Hit 8, 8, 8. Adding 5 lb."
```

Loads go in and come out in pounds. Text meant for a lifter is written in their own unit, pounds or kilograms.

## What's in it

| Area             | Start with                                                              | What it answers                                                     |
| ---------------- | ----------------------------------------------------------------------- | ------------------------------------------------------------------- |
| Strength         | `e1rm.ts`, `trend.ts`, `prs.ts`, `records.ts`                           | How strong is this lift, and is it climbing?                        |
| Volume           | `sets.ts`, `volume.ts`, `periodVolume.ts`                               | How many hard sets did each muscle get, and is that enough?         |
| Next workout     | `progression/nextTarget.ts`, `warmups.ts`, `loads.ts`                   | What weight and reps come next, and can this gym load it?           |
| During a workout | `progression/inSession.ts`, `progression/todayReading.ts`               | Should the next set or lift change, given how this one went?        |
| New lifts        | `calibration/calibration.ts`, `swaps.ts`                                | Where does a lift with little history start?                        |
| Effort ratings   | `ratingOffset.ts`, `rpeCheck.ts`                                        | Do this lifter's ratings run easy or hard?                          |
| Programs         | `programFit.ts`, `rampPlan.ts`, `blockReview.ts`, `blockGoals.ts`       | Does a program fit the week, and what should the next block change? |
| Reports          | `summary.ts`, `checkInHighlights.ts`, `flags.ts`, `adherence.ts`        | What happened in this period, and what needs a decision?            |
| Body             | `readiness.ts`, `bodyTrend.ts`, `bodyPace.ts`                           | How recovered is the lifter, and where is body weight heading?      |
| Comparisons      | `liftLevel.ts`, `liftStrength.ts`, `challengeScore.ts`, `milesScore.ts` | How does a lifter compare with others, or do in a challenge?        |
| Runs and carries | `measures.ts`, `runRecords.ts`                                          | How are time and distance read, and what are the best runs?         |
| Exercise names   | `exerciseNameIndex.ts`                                                  | Which catalog exercise does another app's name mean?                |

Each file in `src/` opens with a comment that says what it does.

## Shared with the iPhone app

The Swift port lives in the app's [`Training` target](../../apps/ios/Packages/TopsetKit/Sources/Training). Both versions run the JSON cases in [`fixtures/`](fixtures), which are worked by hand, so the phone and the server cannot drift apart. A change in behavior starts as a new case there and lands in both languages together.

## Commands

Run these from `packages/training`:

| Command                       | What it does          |
| ----------------------------- | --------------------- |
| `pnpm verify`                 | Types, lint and tests |
| `pnpm vitest run test/<file>` | One test file         |

The tests cover the shared fixtures, every combination of reps and RPE, the whole exercise catalog, speed budgets, and simulated lifters who train for a year.

The conventions for changing this code are in [`AGENTS.md`](AGENTS.md).
