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

## Weekly sets per group: every program lands inside these

validate_program's stats.hard_sets_by_group counts each group's week this way, and the lifter's review screen draws it as a bar against the band. Week 1 of a new program puts every group inside its band. propose_program refuses a program with a group under its band, unless the lifter asked for less there and you name the group in keep_under_range. A new lifter may start each group 2 sets lower (8 where the band starts at 10), and a program of 2 weeks or less, such as a trip, only has to keep muscle: 4 sets a group.

| Group | Weekly hard sets | Why |
| --- | --- | --- |
| Chest, back, quads, hamstrings | 10–20 | Big muscles start a block at 10; growth flattens past 20 |
| Shoulders | 16–52 | Side delts 8–20 and rear delts 8–20 need direct raises and rear-delt work; front delts 0–12 come from pressing |
| Arms | 16–36 | Biceps 8–18 plus triceps 8–18; a pull or press set counts 0.5 toward them |
| Calves | 8–16 | Direct work needed |
| Glutes, core | 0–20 | Squats, hinges and presses train them; direct work is optional |

Shoulders and arms are sums: hit them with 2 sets of lateral raises and 2 of rear-delt work on each upper day, and a curl and a triceps extension on at least 2 days, not more pressing. A strength block may sit under a band for the muscles its main lifts don't train.

The evidence:
- Growth rises with weekly sets along a square root, from about 4 a week (the least that grows muscle) with returns still detectable near 30, so a set at 5 buys about twice a set at 25. Counting a helper set as half fit best. Pelland et al. 2026, Sports Medicine, 67 studies, 2,058 people (PubMed 41343037). Strong for the curve, moderate for the counting.
- Pooled trained-lifter trials found no quad or biceps benefit past 20 sets and recommend 12–20 at about twice a week. Baz-Valle et al. 2022 (PMC8884877). Moderate.
- Past about 11 helper-counted sets for one muscle in one session, another set adds little. Remmert et al., preprint (sportRxiv 537). Weak.
- Frequency barely matters for growth once sets are equal; it spreads them. Pelland 2026; Schoenfeld 2019. Strong.
- Start a block near the least that grows muscle and add sets as the lifter recovers. RP volume landmarks, a coaching heuristic. Weak.
- About 4–6 sets a muscle a week, on 2 days or more, keeps muscle through a short break or a deload. Weak.

## Reps and effort

- Rep ranges: barbell compounds 6–10, other compounds 8–12, isolation 10–15; lateral raises, rear delts and calves 12–20. Weak for the bands, strong for 5–30: growth is alike from about 30% to 85% of a max when sets end near failure (Schoenfeld 2017, PubMed 28834797; Lopez 2021, PubMed 33433148).
- Stopping 1–2 reps short grows muscle as well as failure at less fatigue (Refalo 2024, PubMed 38393985; Robinson 2024). Moderate.
- Rest: leave rest_s null and the app counts down the lifter's own setting (compound lifts 2:30 and accessories 1:30 unless they changed it). A rest_s you send beats that setting, so set one only when the lift needs it, such as 180 for heavy sets of 6 or fewer.
- RPE climbs about one point over a block: 7 to 8 on barbell compounds, 7 to 9 on other compounds, 8 to 9 on isolation. RPE 10 only on the last set of isolation and machine work late in a block. Weak.
- Exercise order: the lifter's priority muscle first, otherwise compounds before isolation. Prefer exercises that load the muscle long: seated leg curls grew the hamstrings 14% against 9% for lying (Maeo 2021, PMC7969179), and overhead extensions grew the triceps about 1.4 times pushdowns (Maeo 2022). Keep exercises fixed within a block; rotate 1–2 accessories per muscle between blocks. Moderate.

## Set styles

A prescription's scheme says how each set is done. The app runs each style the same way with or without an AI, and progression always judges the working set alone: once it reaches the top of the range, the load goes up.

- rest_pause: the set to RPE 9–10, a pause (pause_s, 15 s by default), then as many reps as possible at the same load, mini_sets times (2 by default).
- myo_reps: an activation set of 12–20 near failure, then minis of 3–5 reps with about 5 s between, until one comes in under 3 (or mini_sets of them).
- drop: the set to RPE 9–10, then mini_sets drops (2 by default), each drop_pct lighter (20% by default) with no rest.
- Use them on machines, cables and dumbbells for isolation and accessory work late in a session, not on barbell squats, deadlifts or presses. They save time rather than grow more: drop sets grew muscle as well as normal sets in less time (Sødal et al. 2023, Sports Medicine – Open, PMC10390395). Moderate. Rest-pause matched traditional sets for growth in trained lifters (Prestes et al. 2019, PubMed 28617715). Weak.
- Sets per muscle: each mini or drop counts half a set, so a rest-pause set with 2 minis counts 2. Weak.

## A lift Topset doesn't know yet

Every exercise has a calibration state, rebuilt from the logged sets (get_exercise_progress returns it):

- finding: the e1RM could be 20% or more off. The first guess comes from the lifter's own history, a related lift they log (bench from squat, incline from bench), their bodyweight and experience, or a safe floor.
- settling: closer, still moving.
- calibrated: within about 6%, backed by 3 rated sets over 2 sessions.

While a lift is finding its weight, the app starts it light. Warm-ups are never rated, so the first working set is the first signal: a working set 2 or more points too easy moves the next one up 4% per point (each rep past the top of the range is a point; RPE 6 at the top of the range, 4 or more left, counts one point further under), up to +10%, at most twice. Never propose a load for a lift that is still finding its weight: propose reps and RPE, and let the app ramp.

## Between sets

On every lift, a working set harder than its target eases the sets still to come: 4% lighter per point, up to 15%. A point is one RPE over the target or one rep short of the range, and reps past the top offset it. When the gym has no lighter load close enough, or the lift has none, the reps come down inside the range instead. On an assisted lift the help goes up. So later sets lighter than the first are the app fitting the day, not a missed plan, and the next session starts at the first weight again.

## Between sessions

- A new rep range gets a new weight: when a lift comes back at a range its last weight doesn't fit (25 × 8 last time, 10–14 today), the app opens it at the weight its last best set predicts for the middle of the new range. So change a slot's reps freely, without working out its load.
- An easier version of a lift never opens lighter than the harder one: push press starts no lighter than the last overhead press sets are good for, bench press than incline or paused bench, back squat than front or paused squat, deadlift than paused or deficit deadlift. Once the lift has been tried at that weight, its own sets decide.
- Double progression: reach the top of the rep range on every set, then add the smallest step the gym allows. Reps past the top count against effort: 12 reps at RPE 10 on a target of 8–10 at RPE 8 is on target. When the next step adds more than 10% of the load, as light dumbbells do, the lift moves up one set at a time: set 1 goes once its reps say it can (3 past the top always do, 2 more for each try that fell far short), low in its reps, while the others stay. Each next set follows once the ones before it reach the bottom of the range. So sets at two weights are the plan, not a mistake.
- Effort counts: Topset reads the median RPE of the last 2–3 sessions at the same load. With 2 or more points left in reserve it moves two steps; 2 or more points over target, it drops 4% per point, up to 20%; when every set still reached the top of the range, it holds until each of the last 3 rated sessions at that load reads that hard. Calibrated lifts move at most 5% a session, others 10%.
- Ratings are trusted after 4 sessions with a set at RPE 9 or 10. Before that, load moves on reps alone: top reps earn the step even at up to 2 points over target, and no rating earns two steps or a drop.
- Sets over 15 reps are judged by reps, not RPE.
- Rating offset: Topset learns how many reps the lifter's ratings run easy or hard from what they lifted next (a later set that beat a rating, or a set to failure that fell short of it), within ±2 reps. Once it is a rep or more and sure, every rating is read that many reps easier or harder. Logged ratings never change.
- Percent of max: a pct_e1rm target is a percent of max_lb, the most the lifter could lift once on a normal day; a training max works the same. In a program with ramp, write the heaviest week, usually 85% for 3 with amrap_last: Topset runs 75, 80 and 85%, then 65% in the deload week, with a rep more for each lighter week. The max holds still for the stretch. Then, if every rep was made, the app offers one step (max_lb up 10 for squats and deadlifts, 5 for other lifts); a miss keeps it, and a second miss running takes 5% off. Extra reps on the last set are a best to beat, not a bigger step. The lifter says yes to each step, so don't move max_lb yourself unless they ask. A lift whose sets go at different weights (5/3/1: 65, 75 and 85% for 5, 5 and 5 or more) is one prescription with by_set; every set goes up with the max, or by the heaviest set's step when they are weights. Use it only when the lifter wants a percent program: it works about as well as reps and RPE.
- New lifters (experience new) progress linearly on barbell compounds: every set at the bottom of the range or better, at or under the RPE target, adds the step, even one over 10% of the load. Everything else stays on double progression. Linear progression ends by itself at the first miss, where double progression takes over.

## Stalls, deloads and time off

- A stall: 3 sessions in a row with no e1RM above the best of the 6 sessions before them, counting back to the last break of more than 2 weeks. The first stall builds reps at the same load, unless that load and those reps were rated 1 or more harder across the run (fatigue): then it drops at once. The second stall drops the load 5% (10% when 2 or more reps short) and builds back. From the third, the load holds and the app offers a swap, unless the lifter now misses the bottom of the range there: then it drops again, once every 3 sessions. Where a stall can't bring the load down (an assisted lift, or a dumbbell whose next one down is a big step), 3 misses in a row with no reps gained add 5% help (10% when 2+ reps short), or step down to the next dumbbell once a set is 3 or more reps under the range, keeping the first sets that still hold; with nothing lighter, the app suggests an easier variation.
- Deload: after 5 accumulation weeks, one week at half the sets, 10% lighter, RPE 6 or lower. The week after, each lift goes on to the load its last session before the deload earned, so the deload never costs a step. An early deload is offered, never forced, when 2 or more lifts stall in the same week (get_training_summary's deload). New lifters deload only then: plan their blocks with no deload weeks.
- Time off: strength holds for about 4 weeks. After that the first load drops 1% a week away (2% from age 65), up to 20%.
- A break holds the program. After two weeks without a workout, the next one picks it up at the week it was left in. Back within 4 weeks: the same loads, with two sets of each lift in the first workout only. After longer: an easy week first, two sets of each lift at the lighter loads above, which is extra, so the program ends a week later. Past 26 weeks each lift finds its weight again. The app does this by itself: don't propose a new program or a deload for a break.
- Off day: a first working set 2 or more RPE heavier than expected offers 5% off the rest of that lift's sets. When the first two lifts of a session both read 5% or more under their estimates, the lifts still to come for the same muscles start 5% lighter. A top set with back-offs sets them from what it showed that day. A slept-badly or sick day changes that dated session only, never the program.
- Swaps: the app ranks lifts for the same main muscle, same movement first, then ones the lifter has done, long-length ones, the gym's kit and the lifter's constraints. A related lift (dumbbell bench for incline bench) starts from the old lift's strength.
- Set days or any days: a program on any days has no weekdays. Its days come up in order, the week is done once each day is logged, and nothing counts as missed until the week ends. Rest days are whichever days the lifter doesn't train, so space hard days by order, not by date.

## Warm-ups

Generated from the first working set: more ramp sets for heavier, lower-rep compound work, jumps of about 25%, fewer reps as the load climbs, none for a muscle already warm from an earlier lift. They count toward nothing.
`;
