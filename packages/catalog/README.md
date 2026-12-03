# Exercise catalog (seed v0.1.0)

332 exercises that seed the app's exercise library. `exercises.json` is the source data, `exercises.csv` is the same data for viewing in a spreadsheet, and `build.py` is the script that generates and checks both. To change the catalog, edit a row in `build.py` and re-run `python3 build.py <out-dir>`.

## What's covered

| Area                | Count | Examples                                                                                                                                                             |
| ------------------- | ----- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Chest               | ~55   | Flat/incline/decline barbell, dumbbell, Smith, machine and plate-loaded presses, flies, pec deck, push-ups, dips                                                     |
| Shoulders           | ~40   | OHP, push press, Z press, Arnold, landmine and Viking press, lateral/front raises, upright rows, rear-delt work, face pull                                           |
| Back                | ~50   | Pull-up/chin-up variants, assisted, pulldowns, pullovers, barbell/T-bar/Meadows/Kroc/seal/cable/machine rows, shrugs                                                 |
| Hinge               | ~24   | Conventional, sumo, trap bar, deficit, rack pull, RDL, SLDL, good morning, pull-through, KB swing, back extensions, power clean                                      |
| Squat and legs      | ~65   | Back/front/low-bar/box/SSB/cambered/Zercher squats, hack, pendulum, belt, V-squat, leg press, lunges, split squats, step-ups, leg extensions and curls, Nordics, GHR |
| Glutes and hips     | ~16   | Hip thrust (barbell, Smith, machine), bridges, kickbacks, abduction, adduction                                                                                       |
| Calves              | 8     | Standing, seated, leg press, donkey, single-leg, tibialis raise                                                                                                      |
| Arms                | ~55   | Curls of every kind (preacher, Bayesian, spider, hammer, Zottman), pushdowns, skull crushers, overhead extensions, JM press, CGBP, wrist work                        |
| Core, carries, neck | ~35   | Planks, leg raises, cable crunch, ab wheel, Pallof, woodchops, farmer's/suitcase carries, neck curls                                                                 |
| Cardio              | 10    | Incline walk, bike, rower, stair climber, sled push/drag                                                                                                             |

Specialty bars (trap bar, safety squat bar, cambered bar, Swiss bar, landmine) appear wherever they're commonly used.

## Fields

| Field                                   | Meaning                                                                                                                                                                       |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `id`                                    | Stable kebab-case slug (`barbell-bench-press`). Agents reference exercises by this through MCP; never rename one, add an alias instead                                        |
| `name`                                  | Display name                                                                                                                                                                  |
| `aliases`                               | Search terms and gym slang (`rdl`, `ohp`, `hammer strength row`, `pec dec`)                                                                                                   |
| `movement_pattern`                      | Fine-grained pattern, 37 values (e.g. `horizontal_push`, `hinge`, `elbow_flexion`)                                                                                            |
| `primary_muscles` / `secondary_muscles` | From a fixed list of 25 muscle groups; drives volume-per-muscle math                                                                                                          |
| `equipment`                             | First item is the main implement; the rest is support (bench, rack, rope)                                                                                                     |
| `loading_type`                          | `barbell`, `dumbbell`, `machine`, `cable`, `bodyweight`, `time` (from the Foundations doc)                                                                                    |
| `mechanic`                              | `compound` or `isolation`                                                                                                                                                     |
| `laterality`                            | `unilateral` exercises are logged per side                                                                                                                                    |
| `tracking`                              | What a set records: `weight_reps`, `reps` (bodyweight, optional added load), `assisted_reps` (weight = assistance), `time`, `weight_time`, `weight_distance`, `distance_time` |
| `icon`                                  | One of the 22 icon categories the design thread is drawing (`horizontal-press`, `curl`, `hinge` ...)                                                                          |
| `equipment_badge`                       | Small equipment marker for the icon (`barbell`, `specialty-bar`, `dumbbell`, `kettlebell`, `cable`, `machine`, `smith`, `bodyweight`, `band`, `plate`, `cardio`, `other`)     |

`meta.vocab` in the JSON lists every allowed value, and `meta.pattern_to_icon` shows how the 37 movement patterns roll up into the 22 icons.

## Choices worth knowing

- Kettlebells and plates count as `dumbbell` loading (one implement, total weight); Smith machine counts as `machine`.
- Weighted versions of bodyweight moves (weighted pull-up, weighted dip) are separate entries so their history and e1RM stay apart.
- Neck work uses the `core` icon; hip abduction and adduction use the `abduction` icon. Icon SVGs live in /mnt/project-files/design-system/exercise-icons/.
- Not yet included: a `variant_of` link (e.g. paused bench → bench press) for grouping progress, instructions/cues, and difficulty. All are easy to add as fields later.
