# Exercise catalog (seed v0.2.0)

672 exercises that seed the app's exercise library. `exercises.json` is the source data, `exercises.csv` is the same data for viewing in a spreadsheet, and `build.py` is the script that generates and checks both. To change the catalog, edit a row in `build.py` and re-run `python3 build.py <out-dir>`.

## What's covered

| Area                 | Examples                                                                                                                                        |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| Chest                | Flat/incline/decline presses on every implement, board and guillotine press, flies, pec deck, push-up and dip variants, bands, suspension       |
| Shoulders            | OHP, push press, Z press, Arnold, Bradford, kettlebell and landmine presses, raises of every kind, rear delts, rotator cuff, handstands         |
| Back                 | Pull-up and chin-up variants, muscle-ups, rope climb, pulldowns, pullovers, rows on barbell, dumbbell, kettlebell, cable, machine, band, shrugs |
| Hinge                | Deadlift variants, RDLs, good mornings, pull-throughs, swings, back extensions, Jefferson curl                                                  |
| Squat and legs       | Squats on every bar and machine, leg press, lunges, split squats, step-ups, leg extensions and curls, Nordics, GHR, wall sit                    |
| Glutes and hips      | Hip thrusts, bridges, kickbacks, abduction and adduction, clamshells, multi-hip                                                                 |
| Calves               | Standing, seated, leg press, hack squat, single-leg, tibialis                                                                                   |
| Arms                 | Curls and triceps extensions of every kind, on barbell, EZ bar, dumbbell, cable, machine, band and suspension; wrist and grip work              |
| Core                 | Planks, leg raises, crunches, rollouts, Pallof press, chops, levers, planche, Turkish get-up, windmill                                          |
| Olympic lifts        | Snatch, clean, jerk and their power, hang, pull and high-pull parts; thrusters; dumbbell and kettlebell cleans and snatches                     |
| Strongman            | Log, axle, circus dumbbell, atlas stones, sandbag, tire flip, yoke, farmer's handles, sled                                                      |
| Jumps and throws     | Box, broad, depth and tuck jumps, jump squats, medicine ball slams and throws, wall balls                                                       |
| Carries and neck     | Farmer's, suitcase, overhead, trap bar, front rack, Zercher and sandbag carries; neck work                                                      |
| Cardio and condition | Treadmill, outdoor run, sprint, walk, hike, ruck, bike, rower, ski erg, swim, burpees, battle ropes, sled push                                  |

Static stretching is left out on purpose: every logged set counts toward a muscle's weekly volume, and a stretch would inflate it. Lifters can still make their own.

## Fields

| Field                                   | Meaning                                                                                                                                                                       |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `id`                                    | Stable kebab-case slug (`barbell-bench-press`). Agents reference exercises by this through MCP; never rename one, add an alias instead                                        |
| `name`                                  | Display name                                                                                                                                                                  |
| `aliases`                               | Search terms and gym slang (`rdl`, `ohp`, `hammer strength row`, `pec dec`)                                                                                                   |
| `movement_pattern`                      | Fine-grained pattern, 40 values (e.g. `horizontal_push`, `hinge`, `jump`)                                                                                                     |
| `primary_muscles` / `secondary_muscles` | From a fixed list of 25 muscle groups; drives volume-per-muscle math                                                                                                          |
| `equipment`                             | First item is the main implement; the rest is support (bench, rack, rope)                                                                                                     |
| `loading_type`                          | `barbell`, `dumbbell`, `machine`, `cable`, `bodyweight`, `time` (from the Foundations doc)                                                                                    |
| `mechanic`                              | `compound` or `isolation`                                                                                                                                                     |
| `laterality`                            | `unilateral` exercises are logged per side                                                                                                                                    |
| `tracking`                              | What a set records: `weight_reps`, `reps` (bodyweight, optional added load), `assisted_reps` (weight = assistance), `time`, `weight_time`, `weight_distance`, `distance_time` |
| `icon`                                  | One of the 22 icon categories the design thread is drawing (`horizontal-press`, `curl`, `hinge` ...)                                                                          |
| `equipment_badge`                       | Small equipment marker for the icon (`barbell`, `specialty-bar`, `dumbbell`, `kettlebell`, `cable`, `machine`, `smith`, `bodyweight`, `band`, `plate`, `cardio`, `other`)     |

`meta.vocab` in the JSON lists every allowed value, and `meta.pattern_to_icon` shows how the 40 movement patterns roll up into the 22 icons.

## Choices worth knowing

- Kettlebells and plates count as `dumbbell` loading (one implement, total weight); Smith machine counts as `machine`.
- Weighted versions of bodyweight moves (weighted pull-up, weighted dip) are separate entries so their history and e1RM stay apart.
- Neck work uses the `core` icon; hip abduction and adduction use the `abduction` icon; jumps use `squat`, throws `core` and rotator-cuff work `raise`. An exercise without its own drawing in the app shows its icon family's drawing.
- Strongman implements, sandbags, medicine balls and tires load like a dumbbell (one implement, total weight); log and axle bars like a barbell.
- Search reads apostrophes, hyphens and plurals loosely: "farmers carry", "pull ups" and "dips" all find their exercise.
- Not yet included: a `variant_of` link (e.g. paused bench → bench press) for grouping progress, instructions/cues, and difficulty. All are easy to add as fields later.
