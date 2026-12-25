# @topset/catalog

Topset's exercise library: 1,752 exercises, how to do each one, the equipment a gym can have, and 25 ready-made programs.

It is plain JSON. The API imports it, and the iPhone app ships with a copy so search works offline.

| File                               | What it holds                                                                         | Edited in       |
| ---------------------------------- | ------------------------------------------------------------------------------------- | --------------- |
| [`exercises.json`](exercises.json) | Every exercise: name, muscles, equipment and how it is logged                         | `build.py`      |
| [`exercises.csv`](exercises.csv)   | The same exercises, for a spreadsheet                                                 | `build.py`      |
| [`guides.json`](guides.json)       | Cues and tips for each lift, each with its source                                     | The file itself |
| [`equipment.json`](equipment.json) | 145 pieces of equipment in 12 groups                                                  | The file itself |
| [`programs.json`](programs.json)   | The ready-made programs: shelf, equipment, days, why each lift is there and its swaps | The file itself |

## Usage

```ts
import catalog from "@topset/catalog/exercises.json" with { type: "json" };

const bench = catalog.exercises.find((exercise) => exercise.id === "barbell-bench-press");
```

```json
{
  "id": "barbell-bench-press",
  "name": "Barbell Bench Press",
  "aliases": ["bench press", "flat bench", "bench", "bp", "flat barbell press"],
  "movement_pattern": "horizontal_push",
  "primary_muscles": ["chest"],
  "secondary_muscles": ["front_delts", "triceps"],
  "equipment": ["barbell", "bench"],
  "loading_type": "barbell",
  "mechanic": "compound",
  "laterality": "bilateral",
  "tracking": "weight_reps",
  "distance_unit": null,
  "icon": "horizontal-press",
  "equipment_badge": "barbell"
}
```

## Exercise fields

| Field                                  | Meaning                                                                                                                 |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `id`                                   | A permanent slug. Training logs and AI apps refer to it, so it is never renamed                                         |
| `name`                                 | The display name                                                                                                        |
| `aliases`                              | Other names people search for, such as `rdl` and `ohp`                                                                  |
| `movement_pattern`                     | One of 40 patterns, such as `horizontal_push` or `hinge`                                                                |
| `primary_muscles`, `secondary_muscles` | From a list of 25. They decide how a set counts toward weekly volume                                                    |
| `equipment`                            | The main implement first, then the rest                                                                                 |
| `loading_type`                         | How weight is added: `barbell`, `dumbbell`, `machine`, `cable`, `bodyweight` or `time`                                  |
| `mechanic`                             | `compound` or `isolation`                                                                                               |
| `laterality`                           | `bilateral`, or `unilateral` for lifts logged per side                                                                  |
| `tracking`                             | What a set records: `weight_reps`, `reps`, `assisted_reps`, `time`, `weight_time`, `weight_distance` or `distance_time` |
| `distance_unit`                        | The unit a distance is shown in, or `null`                                                                              |
| `icon`                                 | One of 22 icon families                                                                                                 |
| `equipment_badge`                      | One of 12 equipment markers                                                                                             |

`meta.vocab` lists every allowed value.

## What's covered

Barbell, dumbbell, kettlebell, cable, machine, band and bodyweight lifts for every muscle group, along with Olympic lifts, strongman events, carries, jumps, throws and cardio.

Static stretching is left out on purpose. Every logged set counts toward a muscle's weekly volume, and a stretch would inflate it. Lifters can add their own exercises in the app.

## Making a change

You need Python 3.

**Add or change an exercise.** Edit its row in `build.py`, then run `pnpm gen` from the repository root and commit the result. A new exercise also needs a line under `lifts` in `guides.json`. To give an exercise a better name, change `name` and keep the old one as an alias. Never change its `id`.

**Write a guide.** Each guide has one to four cues in the order of the rep, then one to four tips: one plain line each, such as “Feet sliding? Set them wider.” Lifts done the same way share one.

- Take each cue from a named coach's own work, or the maker's for a machine. Read the page first and link it in `sources`.
- Write it in your own words: what to do, then why it works.
- Leave out what every gym poster says. A cue earns its place by changing the rep.

**Add equipment.** Every value an exercise uses must be in `equipment.json`, apart from `bodyweight`. An exercise lists the general kind first (`machine`) and the exact one after it (`leg_press_machine`), and owning the exact one is enough.

`pnpm verify` fails when the generated files are out of date, a lift has no guide, or an exercise uses unknown equipment.

## Choices worth knowing

- Kettlebells, plates, sandbags and other single implements load like a dumbbell, by total weight. A Smith machine loads like a machine, and log and axle bars like a barbell.
- Weighted versions of bodyweight lifts are separate exercises, so their history stays apart.
- Search ignores apostrophes, hyphens and plurals, so "farmers carry" and "pull ups" both work.
