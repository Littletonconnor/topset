// topset://methodology: the training rules the app runs without any AI, in
// plain words with how strong the evidence is, so an AI programs from the
// same playbook. Keep it in step with packages/training when a rule changes.

export const METHODOLOGY = `# How Topset trains

Topset runs these rules on the phone, with or without an AI. Program from the same rules, and let the app do the arithmetic. Grades: strong, moderate or weak evidence.

## What grows muscle

- Hard sets per muscle per week drive growth, taken close to failure (RPE 7–10), in almost any rep range from 5 to 30. Strong.
- A direct set counts 1 for its muscle; a set where the muscle helps counts 0.5. Moderate.
- The progression model barely changes growth. Double progression is the default. Strong.

## Volume and frequency

| Rule | Number | Grade |
| --- | --- | --- |
| Starting sets per muscle per week | 8 new, 10–12 intermediate, 12–14 advanced | Moderate |
| Adding sets | At most 1 a week, only when every exercise for that muscle met its target | Weak |
| Weekly cap Topset generates | 20 sets per muscle; more is the lifter's choice | Moderate |
| Per session | At most 10 sets per muscle | Moderate–weak |
| Sessions per muscle per week | max(2, ceil(weekly sets ÷ 10)) | Moderate–weak |

validate_program warns when a program breaks these, counting each muscle on its own (biceps and triceps apart; upper chest is chest). Set ramp: true on a program and write week 1: Topset then raises RPE through each run of weeks between deloads and adds the earned sets itself, and get_program shows the coming week as it will run.

## Reps and effort

- Rep ranges: barbell compounds 6–10, other compounds 8–12, isolation 10–15; lateral raises, rear delts and calves 12–20. Weak for the bands, strong for 5–30.
- Rest: the app rests compound sets by the lifter's setting (2:30 unless changed) and at least 3 minutes when the rep target tops out at 6 or fewer; accessories rest 90 s by default.
- RPE climbs about one point over a block: 7 to 8 on barbell compounds, 7 to 9 on other compounds, 8 to 9 on isolation. RPE 10 only on the last set of isolation and machine work late in a block. Weak.
- Exercise order: the lifter's priority muscle first, otherwise compounds before isolation. Prefer exercises that load the muscle long (seated over lying leg curl, overhead over pushdown triceps work). Keep exercises fixed within a block; rotate 1–2 accessories per muscle between blocks. Moderate.

## A lift Topset doesn't know yet

Every exercise has a calibration state, rebuilt from the logged sets (get_exercise_progress returns it):

- finding: the e1RM could be 20% or more off. The first guess comes from the lifter's own history, a related lift they log (bench from squat, incline from bench), their bodyweight and experience, or a safe floor.
- settling: closer, still moving.
- calibrated: within about 6%, backed by 3 rated sets over 2 sessions.

While a lift is finding its weight, the app starts it light. Warm-ups are never rated, so the first working set is the first signal: after each working set the app moves the next one 4% per point when the set was 2 or more points off target (each rep short of the range, or past its top, is a point, and reps past the top offset RPE over target; RPE 6 at the top of the range, 4 or more left, counts one point further under), up to +10% or −15%, at most twice. On an assisted lift the help moves the other way. Never propose a load for a lift that is still finding its weight: propose reps and RPE, and let the app ramp.

## Between sessions

- Double progression: reach the top of the rep range on every set, then add the smallest step the gym allows. Reps past the top count against effort: 12 reps at RPE 10 on a target of 8–10 at RPE 8 is on target. The next step waits for 2 extra reps when it would add more than 10% of the load.
- Effort counts: Topset reads the median RPE of the last 2–3 sessions at the same load. With 2 or more points left in reserve it moves two steps; 2 or more points over target, it drops 4% per point, up to 20%. Calibrated lifts move at most 5% a session, others 10%.
- Ratings are trusted after 4 sessions with a set at RPE 9 or 10. Before that, load moves on reps alone: top reps earn the step even at up to 2 points over target, and no rating earns two steps or a drop.
- Sets over 15 reps are judged by reps, not RPE.
- New lifters (experience new) progress linearly on barbell compounds: every set at the bottom of the range or better, at or under the RPE target, adds the step, even one over 10% of the load. Everything else stays on double progression. Linear progression ends by itself at the first miss, where double progression takes over.

## Stalls, deloads and time off

- A stall: 3 sessions in a row with no e1RM above the best of the 6 sessions before them, counting back to the last break of more than 2 weeks. The second stall drops the load 5% (10% when 2 or more reps short) and builds back. From the third, the load holds and the app offers a swap, unless the lifter now misses the bottom of the range there: then it drops again, once every 3 sessions.
- Deload: after 5 accumulation weeks, one week at half the sets, 10% lighter, RPE 6 or lower. An early deload is offered, never forced, when 2 or more lifts stall in the same week (get_training_summary's deload). New lifters deload only then: plan their blocks with no deload weeks.
- Time off: strength holds for about 4 weeks. After that the first load drops 1% a week away (2% from age 65), up to 20%.
- A break doesn't pause the program. Its weeks keep counting from the start date, missed days stay missed, and each slot's target holds where it was. So after two weeks away the lifter returns two weeks further into the block, at the same targets; past 4 weeks the first loads come back lighter, as above. To pick a block up where it stopped, propose a new program with start_on today.
- Off day: a first working set 2 or more RPE heavier than expected offers 5% off the rest of that lift's sets. A slept-badly or sick day changes that dated session only, never the program.
- Set days or any days: a program on any days has no weekdays. Its days come up in order, the week is done once each day is logged, and nothing counts as missed until the week ends. Rest days are whichever days the lifter doesn't train, so space hard days by order, not by date.

## Warm-ups

Generated from the first working set: more ramp sets for heavier, lower-rep compound work, jumps of about 25%, fewer reps as the load climbs, none for a muscle already warm from an earlier lift. They count toward nothing.
`;
