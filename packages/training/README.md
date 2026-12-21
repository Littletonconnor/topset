# @topset/training

Topset's training math as pure TypeScript functions: no I/O, no dependencies, pounds only, true RPE. The server runs it for every number an AI reads, and the iPhone runs a Swift port of it offline. Both run the same JSON fixtures in `fixtures/`, so the phone and the server can't drift.

Server does math, agents do judgment: an AI never computes these numbers, it quotes them.

## What's in it

| File                       | Does                                                                                          |
| -------------------------- | --------------------------------------------------------------------------------------------- |
| `src/e1rm.ts`              | Estimated 1RM for a set, the best set in a session, and the inverse (load for reps at an RPE) |
| `src/sets.ts`              | Hard sets, tonnage, top set                                                                   |
| `src/volume.ts`            | Per-exercise and per-week volume: hard sets per muscle, per muscle group, per exercise        |
| `src/muscles.ts`           | The catalog's 25 muscles and the 9 groups they roll up into                                   |
| `src/loads.ts`             | Snap a suggested load to what the gym can load; the "next weight up" step                     |
| `src/readiness.ts`         | Daily readiness (green, yellow, red) from HRV, resting HR and sleep                           |
| `src/progression/`         | `nextTarget`: double progression, fixed, and "AI adjusts" with its fallback                   |
| `src/weeks.ts`             | Monday-start calendar weeks, and program weeks from any first day, on local dates             |
| `src/summary.ts`           | Everything a progress report or `get_training_summary` needs for a period, in one call        |
| `src/exposures.ts`         | One pass over the history: each lift's sessions with best e1RM, top set, tonnage and PRs      |
| `src/prs.ts`               | e1RM, load, rep and volume PRs                                                                |
| `src/trend.ts`             | e1RM trend: lb a week, up, flat or down                                                       |
| `src/bodyTrend.ts`         | Body weight or a measurement: 7-day average, its 4-week change, and weekly averages           |
| `src/flags.ts`             | Stall and RPE drift                                                                           |
| `src/adherence.ts`         | Sessions and sets done against the plan                                                       |
| `src/periods.ts`           | "last_week", "this_block" and the rest as dates, and what each is compared with               |
| `src/periodVolume.ts`      | Hard sets a week per group against typical target bands                                       |
| `src/recovery.ts`          | Readiness for each day of a period                                                            |
| `src/block.ts`             | A block review's sets by week                                                                 |
| `src/warmups.ts`           | Warm-up sets before a lift's first working set                                                |
| `src/calibration/`         | How sure Topset is of each lift's strength, and the load a lift with little history starts at |
| `src/blockRamp.ts`         | A ramping block: each week's RPE range, and the sets a muscle earns by meeting its targets    |
| `src/ratingOffset.ts`      | How many reps a lifter's ratings run easy or hard, learned from what they lifted next         |
| `src/swaps.ts`             | Lifts to swap in, ranked to keep the stimulus, and a swapped-in lift's first e1RM             |
| `src/blockGoals.ts`        | A block's goal on a lift as a set: the suggestion from its pace, and how it is going          |
| `src/checkInHighlights.ts` | What a weekly check-in leads with: eight rules, decisions first, top three not seen           |

## The formulas, in plain words

### e1RM (estimated one-rep max)

`e1RM = load × (1 + (reps + RIR) / 30)`, where RIR (reps in reserve) is `10 − RPE`.

This is the Epley formula, the most common one, with one change: it counts the reps you had left, not just the reps you did. 185 × 8 @ 8 means you could have done 10, so it's treated like 10 reps to failure: 185 × (1 + 10/30) = 247.

- **No RPE logged:** assumes the set went to failure (RIR 0). The result says `rpe_assumed: true` so an AI can add the caveat.
- **A true single** (1 rep at RPE 10) is its own 1RM. Plain Epley would add 3.3%, which looks wrong when you just maxed.
- **Skipped** when reps + RIR is over 12 (estimates from long sets are unreliable), on warm-ups, on 0-rep attempts, and on sets with no load (timed, carries, cardio).
- **Bodyweight lifts** use your bodyweight: push-ups and weighted pull-ups add the logged load to it; assisted pull-ups subtract the assistance.
- **Rounding** is done in whole numbers internally (quarter pounds, half reps), so 185 × 8 @ 9 (exactly 240.5) is 241 in TypeScript and Swift alike.
- A session's e1RM is its **best set**, not an average.

### Hard sets and volume

A **hard set** is any working, drop, failure or AMRAP set at RPE 7 or harder, or with no RPE. RPE 7 is about three reps from failure, the usual line for a set that builds muscle. Warm-ups never count.

**Volume** is hard sets per muscle per calendar week (Monday start, in your own time zone). The exercise's primary muscles get 1 set each, its secondary muscles 0.5. Muscles roll up into 9 groups (chest, back, shoulders, quads, hamstrings, glutes, arms, calves, core) and a group takes its **best** muscle per set, not the sum, so an incline press (upper chest 1, chest 1) is one chest set, not two.

- When left and right are logged as separate rows, each row is half a set, so one set per side counts once.
- **Tonnage** is load × reps over non-warm-up sets; a unilateral set logged once counts both sides.
- **Top set** is the heaviest non-warm-up set; ties go to more reps.

### Loads

Every suggested load snaps to something your gym can load. Barbell: the bar plus pairs of the plates you own (185 needs 45 + 25 a side; 187.5 needs 1.25s, else it becomes 185). Dumbbells: the rack's steps, capped at the heaviest pair. Machines and cables: the stack step. Ties go down, the safer miss.

### Readiness (readiness-v1)

Compares today's HRV, resting heart rate and sleep to your own last 30 days.

1. For each input, take the 30-day average and how much it normally varies (standard deviation, never under 5% of the average so a very steady baseline can't make a tiny change look big).
2. Measure today in "normal swings" from your average: HRV 48 against 56 ± 4 is about 2 swings low. Cap at 3.
3. Combine: HRV counts half, resting HR and sleep a quarter each. Higher HRV and more sleep are good; a higher resting HR is bad.
4. Score = 75 + 12.5 per swing, clamped to 0–100. **Green 70+, yellow 50–69, red under 50.**

An input needs a value today and at least 14 days of history. With fewer than 14 days of data overall the band is `none`. Each input reports its value, baseline, percent change and whether it pushed the score up or down, so an AI can explain the colour. Many HRV samples in a day are averaged.

### Progression (nextTarget)

Runs when a workout finishes and answers "what do I lift next time?" for each exercise slot.

**Double progression** (the default): work in a rep range, say 6–8.

- Every set hit the top (8) at or under the target RPE → add the step (5 lb by default, snapped to your plates).
- Hit the top reps but harder than the target RPE → same weight until it feels right. Until the lift's ratings are **trusted** (4 sessions with a set at RPE 9 or 10), ratings within 2 points of target count as on target, so the load moves on reps alone.
- Inside the range → same weight, aim for more reps.
- **Reading effort**, once ratings are trusted, from the median of the last 2–3 rated sessions at this weight (one session is not a trend): 2 or more points of room at the top adds two steps; 2 or more points too hard, at the top or inside the range, drops 4% per point (20% at most).
- **Big steps**: when the next step is over 10% of the weight (20 → 25 lb dumbbells), every set first reaches the top of the range plus 2 reps.
- **Caps**: a weight rises at most 5% a session once calibrated, 10% while the lift is still settling; one step is always allowed.
- Sets of more than 15 reps are judged by reps, not RPE.
- Fewer sets than planned → same weight, no penalty.
- Under the bottom of the range → same weight. If that happens `miss_limit` times in a row (default 2) at the same weight, apply `miss_action`: hold, drop 5%, or drop 10%.
- For top set + back-offs, only the top set is judged. For assisted lifts, "adding weight" means taking assistance away.

**Fixed**: the weight stays where you or an accepted AI draft put it.

**AI adjusts**: no automatic change while your AI is sending weekly updates. After 10 days with nothing, the fallback rule (double by default) runs, so training never stalls on an AI.

**Deload weeks** apply on top (default 10% lighter and one set fewer), and the week after a deload goes back to the load before it. Deload sessions never count as misses.

**Percent-of-e1RM and RPE targets** follow your latest e1RM instead. First-time slots start at the planned load, or from your e1RM, or ask you to pick a weight for the top of the range at the target RPE.

Every result has a `because` line in the house voice, 80 characters max: "Hit 8, 8, 8. Adding 5 lb."

**Stalls** (`src/progression/stall.ts`): three sessions in a row with no e1RM above the best before them. The first stall keeps building reps at the same load; the second drops 5% (10% when 2 or more reps short of the range); from the third the load holds and the reason suggests a swap next block.

**Session start** (`src/progression/sessionStart.ts`): after more than 4 weeks away the first load drops 1% a week beyond the fourth (2% from age 65), at most 20%. A first working set 2 or more RPE points harder than the lift's e1RM predicts offers a lighter day, 5% off the sets still to come; the lifter decides. RPE 6 means 4 or more reps left, which is open-ended, so it never offers one. Warm-ups are never rated.

**Within a session** (`src/progression/inSession.ts`), while a lift finds its weight: warm-ups are never rated, so the first working set is the first signal. After a working set, two or more points off target (each rep short of the range, or past its top, counts as a point) moves the next set 4% a point, at most 10% up and 15% down; a first set 3 or more reps short, or at RPE 10 short of the range, drops the full 15%. One point off holds, and two changes is the most.

**Rating offset** (`src/ratingOffset.ts`): one number per lifter, in reps, for how far their ratings run from the truth. A set rated 8 or 9 says how many reps were possible (reps + 10 − RPE). A later set within 4 weeks at the same or a heavier load that beat it says the rating ran easy by at least that many; a later set at RPE 10 at the same load says exactly how many, either way. It starts at calibration's lean by experience and moves with each session's evidence, bounded to ±2 reps. Once it is a rep or more with a spread under half a rep, every rating is read that many reps easier or harder (RPE 6 and 10 never move): in progression, the set-to-set rule, the lighter-day offer, today's reading and calibration. Logged ratings never change.

**Today's reading** (`src/progression/todayReading.ts`): the first working set of each lift, read as an e1RM through the rating offset, against the lift's estimate. When the first two lifts both read 5% or more under, the lifts still to come that train the same muscle groups start 5% lighter. A good day adds nothing beyond the set-to-set rule. A top set with back-offs sets them from what it showed: on target it counts as is, off target its e1RM is turned back into the load that would have been.

**Swaps** (`src/swaps.ts`): lifts for the same main muscle group, tracked the same way, that the gym can load and the lifter's constraints allow (`src/constraintAreas.ts`), ranked by the same main muscle, the same movement, done before, long-length, then the same kind of load. A swapped-in lift related to the old one in the calibration ratios starts from the old lift's e1RM.

**A ramping block** (`src/blockRamp.ts`): effort climbs over each run of training weeks between deloads, by round(points × week index ÷ (run length − 1)). Barbell compounds and isolation climb 1 point and other compounds 2. The top stops at 9, or at 10 on isolation and machines. A muscle gains one set a week for each earlier week of the run in which every slot training it met its target, meaning every working set reached the bottom of the reps at or under the top RPE. The set goes to that muscle's slot with the fewest sets added so far, and only while no muscle passes the weekly cap of 20 (a set where the muscle helps counts 0.5) and the slot stays at 10 sets or fewer.

### Progress reports (trainingSummary)

The server computes every number in a weekly check-in or block review; the AI only writes the words. `trainingSummary` takes the whole history (PRs are judged against all of it), the period, what it's compared with, the plan and the block, and returns adherence, tonnage, lifts, hard sets, PRs, readiness and, with `series`, the weekly data the charts draw.

- **Periods** are the program's weeks inside a program, 7 days from the day it started (a Sunday start runs Sunday to Saturday), and calendar weeks, Monday to Sunday, outside one. "Last week" inside a program reads "Week 2". Longer periods (a block, 28 days) report hard sets as a **weekly average**, so they read against the same weekly bands.
- **PRs.** The first session of a lift sets its bests and is never a PR, and a tie is never a PR. Est. max (kind e1rm): a higher e1RM than ever. New best load: a heavier top set than ever. New best reps: more reps than ever at that load or heavier. New best total: the most tonnage in a workout, shown only when nothing else was new. Lifters read "new best", never PR. Always in that order.
- **Trend** is the least-squares slope of weekly best e1RM, worked as an exact fraction and rounded to a tenth half away from zero, so TypeScript and Swift agree. Under 1.0 lb a week either way is flat. No trend under 3 sessions.
- **Stall** looks at the last 3 calendar weeks: 3+ sessions with an e1RM and no e1RM PR among them. **RPE drift**: the same load × reps in 3+ of those sessions, rated never easier and at least 1 RPE harder by the end. Each session counts its easiest rating of that load × reps, since later sets tire.
- **Adherence.** A logged workout fulfils the planned day with the same `day_key` in the same week (the program's week, from its first day), so moving Monday to Tuesday still counts. Sets count only in workouts that fulfilled a planned day, so an extra workout can't hide a missed one. A planned day is due once it has passed or once it's logged, so today's workout is never called missed. Percent rounds half up and stops at 100. With nothing planned, everything logged counts and there's no percent.
- **Hard sets against targets.** Typical weekly ranges for building muscle (chest 10–14, back 10–16, quads 8–14, arms 16–28 for biceps and triceps together, shoulders 18–36 for the three delts, the rest 6–12), not the lifter's own; the caveats say so. Status uses validate_program's words: low, low_edge (within 1 set of the bottom), ok, high_edge, high.
- **Block change** is e1RM from the first week a lift has one to the last, leaving deload weeks out so a block that ends on a deload isn't read as a loss. A lift added later says which week it starts.
- **Warm-ups** follow the working set. Isolation work gets one feeler at 55% × 8, or none once its muscle has worked this session (unless the lift is still finding its weight, when it always gets the feeler). A compound for 8+ reps gets 50% × 8 and 75% × 4; for 7 or fewer it gets the empty bar × 10, then 40%, 60% and 80%, with 90% × 1 on top at 3 or fewer reps or 270 lb over the bar. Dumbbells and machines start lighter. A compound whose muscles already worked gets one set. Loads round down, each set clears the one before by a step or 10 lb and sits a step, 5% or 10 lb under the work, deadlifts from the floor start at 135, a jump over 45 lb or a quarter of the work gets a midpoint, and five sets is the most. Bodyweight, timed work and loads too light to ramp get none.
- **Calibration** says how sure Topset is of a lift: an e1RM and its spread (0.10 means about ±10%). It is rebuilt from the logged sets every time, nothing stored. With no sessions of its own, a lift starts from a related lift the lifter has logged (incline is 0.85 × bench, deadlift 1.2 × squat), else their bodyweight (a new man's bench is 0.6 × bodyweight; a woman's, or no sex set, uses the lower row), else its floor (the bar, the lightest dumbbell, one stack plate, 135 from the floor). Each session's best working set of 1–12 reps at RPE 7 or harder then pulls the estimate toward itself, more when the guess is wide and less when the set is noisy (isolation, dumbbells, lower-body machines, 11+ reps, no RPE, which is read as taken to failure, as e1RM reads it). New lifters are assumed to call sets a rep harder than they are until they have six sessions near failure. Time away adds doubt, and past four weeks the e1RM drops 1% a week (20% at most). The state is **finding** at a spread of 0.20 or more, **calibrated** at 0.06 or less with 3 hard sets over 2 sessions, **settling** between. The working load for reps @ RPE is e1RM × 30 / (30 + reps + RIR), taken from the light end of the spread while finding, halfway while settling, rounded down and never under the floor.
- **Lifts** come ranked: PRs first, then stalls and drift, then most hard sets. The caller shows the first few.
- **Fit check** (programFit) reads a program draft against the lifter's week before it starts, in this order: days (each on one of their weekdays, no two on one, no more than they train), time (each day's minutes against their session length; the fix drops enough sets from the longest day), equipment (every lift in their gym), each limit (matched to the movement patterns its body area loads; a limit with no match is shown as the lifter wrote it), sets a week (each group from the fewest a new program gives it, 2 fewer for a new lifter and 4 in a block of 2 weeks or less, to the top of its band; strength blocks are never low), each muscle to bring up (10, 12 or 14 sets a week by experience, two over where Topset starts a muscle, and within the first two lifts of some day) and lifts never logged, which start light. Each problem has one fix where one exists. The result is "Fits your week" or "N things to fix"; nothing blocks starting.
- **Wilks** scales a squat, bench press and deadlift total by body weight with the original formula, men's or women's coefficients. **Where it stands** (wilksStanding) reads the score against each lifter's best raw full-power meet total since 2015 on OpenPowerlifting's public-domain data, by sex and meet age class (14–18, 19–23, 24–39, 40–49, 50–59, 60–69, 70+, by the age reached this year; every age without one). The table keeps the score at 21 percentiles and reads straight between them, floored to a whole percent from 0 to 99.
- **Lift levels** (liftLevel) put one lift's estimated max at Beginner, Novice, Intermediate, Advanced or Elite. The base lines are men's estimated maxes at 180 lb body weight as multiples of it, for the squat, bench press and deadlift; front squat, incline and dumbbell bench press, overhead press, barbell row and Romanian deadlift reach them through the calibration priors' ratios. Lines bend along the DOTS body-weight curve (women's or men's coefficients, clamped to 40–150 or 40–210 kg) and ease by the McCulloch masters multiple from 40. A level shown before goes up only 1% past the next line and down only 3% under its own, so body-weight swings don't flip it. Any other lift has no level.
- **Block goals** (blockGoals) are sets to hit by a block's end, such as 260 × 5, compared by e1RM with the reps all out, so 270 × 3 counts toward 260 × 5. The suggestion projects the block-start e1RM at the lift's pace (never below zero) over its training weeks and writes it at the bottom of the lift's rep range (1 to 10 reps), rounded down to the load step and at least a step above the start. Each week a goal is reached, flat (the lift has stalled), on pace (within 1% of the goal's e1RM of the straight line from start to goal), ahead or behind, with whole weeks behind.
- **Check-in highlights** (checkInHighlights) come in this order: a goal behind two check-ins in a row, a flat muscle (+2 sets inside its band), the same weights rated at least 1 RPE harder on average across 2+ lifts (a lighter week while weeks are left), a strained muscle (−2 sets), a stalled lift and its next set, a short week (another week after two in a row), records, and a goal reached with 2+ weeks left (raise it when its pace points higher). The check-in shows the first three whose key was not seen; each key carries the value that changes.

## Commands

```
pnpm install        # from the repo root
pnpm verify         # typecheck, lint, tests
```

Tests: fixtures (shared with Swift), invariants over every rep and RPE combination, the full catalog, and speed budgets.
