# Training formulas

How Topset works out each number it shows, and why. The code is in [`src/`](src), and worked examples are in [`fixtures/`](fixtures).

A few words used throughout:

- **RPE** is how hard a set felt, from 6 to 10. It says how many reps were left: 10 is none, 9 is one, 8 is two, 7 is three, and 6 is four or more.
- **RIR** is reps in reserve, the number left: `10 − RPE`.
- **Estimated max** (e1RM in the code) is the most a lifter could lift once.
- A **step** is the smallest weight increase the gym allows for that lift, 5 lb by default on a barbell.
- An **isolation** lift works one joint, such as a curl. A **compound** lift works several, such as a squat.
- A **deload** is a planned lighter week. By default it is 10% lighter with one set fewer.

## Estimated max

`e1RM = load × (1 + (reps + RIR) / 30)`

This is the Epley formula with one change: it counts the reps left as well as the reps done. 185 × 8 @ 8 means the lifter could have done 10, so it counts as 10 reps to failure: 185 × (1 + 10/30) = 247.

- **No RPE:** the set is read as taken to failure, and the result is marked `rpe_assumed`.
- **A true single:** one rep at RPE 10 is its own max. Plain Epley would add 3.3%.
- **Not estimated:** warm-ups, sets with no reps or no load, and sets where reps + RIR is over 12, because long sets predict a max poorly.
- **Bodyweight lifts:** body weight counts. Added load is added to it, and assistance is taken away.
- **A session's estimate** is its best set, not an average.

## Hard sets and volume

A **hard set** is a working set at RPE 7 or harder, or with no RPE. Warm-ups never count. Each mini set of a rest-pause or myo-rep set, and each drop of a drop set, counts as half a set.

**Volume** is hard sets per muscle per week. A lift gives one set to each main muscle and half a set to each muscle that helps. The 25 muscles roll up into nine groups, and a group takes its best muscle from each set, not the sum. An incline press trains the chest and the upper chest, and counts as one chest set.

When left and right are logged as separate rows, each row is half a set.

Cardio adds no hard sets to any muscle. `src/cardio.ts` lists what counts: runs, walks, rides, classes, swims and the cardio machines. It is a day trained, and a day of only cardio is not a day of lifting.

**Tonnage** is load × reps over every set but warm-ups. The **top set** is the heaviest one, and a tie goes to more reps.

### Weekly ranges

Reports compare each group with a typical range for building muscle:

| Group                              | Hard sets a week |
| ---------------------------------- | ---------------- |
| Chest, back, quads, hamstrings     | 10–20            |
| Shoulders (three heads together)   | 16–52            |
| Arms (biceps and triceps together) | 16–36            |
| Calves                             | 8–16             |
| Glutes, core                       | 0–20             |

Glutes and core start at zero because squats, hinges and presses already train them. A count within one set of either end is shown as near the edge.

## Loads

Every suggested load is one the gym can make.

- **Barbells:** the bar plus pairs of the plates the gym has. 185 needs a 45 and a 25 on each side.
- **Other bars:** a curl, trap or safety squat bar counts at its usual weight, such as 25 lb for a curl bar, not the straight bar's. Theirs vary, so a lifter already lifting less than that keeps their weight.
- **Landmines:** one end of the bar, so the plates alone, one at a time.
- **Dumbbells:** the rack's steps, up to the heaviest pair.
- **Machines and cables:** the gym's step for a stack. Once the lifter's own sets show a bigger one, 4 weights over 3 sessions that all fit it, that lift's stack uses it.
- **Plate-loaded machines:** pairs of the smallest plate.

A tie rounds down, because a weight that is slightly light costs less than a missed rep.

## Progression

When a workout finishes, `nextTarget` decides the next load for each exercise and gives a reason of at most 80 characters, such as "Hit 8, 8, 8. Adding 5 lb." A program uses one of three rules.

- **Double progression**, the default: add reps up to the top of a range, then add weight and start again at the bottom.
- **Fixed:** the weight stays where the lifter or an accepted draft put it.
- **AI adjusts:** the lifter's AI sets the weight. The default rule takes over when the AI has been quiet for 10 days, has never been in touch, or the lift is still finding its weight, so training never waits on an AI.

Some prescriptions name a percentage of the estimated max, or an RPE alone. Those follow the latest estimate instead.

### Double progression

| What happened                                                      | What comes next                                                                                                 |
| ------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------- |
| Every set reached the top of the range, at or under the target RPE | Add a step                                                                                                      |
| Every set reached the top, but harder than the target              | Hold the weight. Drop it only when three rated sessions at it each read 2 or more points too hard               |
| Reps landed inside the range                                       | Hold the weight and add reps                                                                                    |
| Reps fell under the range                                          | Hold. After two in a row at this weight, apply the program's miss rule: hold (the default), drop 5% or drop 10% |
| Fewer sets than planned                                            | Hold, with no penalty                                                                                           |

Refinements:

- **Trusted ratings.** RPE takes practice. Until a lift has four sessions with a set at RPE 9 or harder, a rating within 2 points of the target counts as on target.
- **Two steps at once.** With trusted ratings, a lift adds two steps when its recent sessions at this weight left 2 or more points of room. A lift climbing fast enough to cover two steps between sessions also takes both.
- **Too hard inside the range.** With trusted ratings, a typical session 2 or more points too hard drops the weight 4% a point, at most 20%.
- **Limits.** A weight rises at most 5% a session, or 10% while the lift is still settling. One step is always allowed.
- **Big steps.** When a step is over 10% of the weight, as from 20 to 25 lb dumbbells, every set first goes 2 reps past the top of the range, or 4 if the heavier weight was missed before.
- **Long sets.** Sets of more than 15 reps are judged by reps alone.
- **Top set and back-offs.** Only the top set is judged.
- **New lifters.** On a barbell compound, every set inside the range at or under the target RPE earns a step.
- **Assisted lifts.** Progress means taking assistance away.

A drop that would not change the weight, or would cut far more than intended because the next weight down is so much lighter, becomes a hold.

After a deload, the lift goes on to the weight its last session before the deload had earned, or back to the weight it was at.

### Stalls

A lift has stalled when three sessions in a row bring no estimate above the best of the six before them. The count starts over after a break of more than two weeks.

1. **First stall:** keep building reps. If the same set has become at least 1 RPE harder, drop the weight now.
2. **Second stall:** drop 5%, or 10% when reps are 2 or more short of the range.
3. **From the third:** hold, and suggest a different lift for the next block. If reps are under the range, drop again, at most once every three sessions.

Assisted lifts do not follow these steps. When any lift misses its range three times with no reps gained and a stall cannot lower the weight, Topset gives an assisted lift 5–10% more help, moves to the next weight down when the best set was 3 or more reps short, or suggests an easier variation.

### Lifts without a load

- **Bodyweight lifts** add reps. Once every set runs 5 or more past the top of the range, Topset suggests adding weight.
- **Holds** climb 5 seconds a session, then add load if they carry any.
- **Carries** climb half the distance range at a time, then add load.
- **Cardio** repeats the farthest distance and aims to beat its time.

### Pace

A lift's pace is how fast its estimate climbs, in percent a week. It is the median slope between every pair of its last 10 sessions since a break of more than two weeks. With few sessions, it leans on what is usual: 1.5% a week for a new lifter, 0.5% for an intermediate and 0.25% for an advanced one, and half that for isolation lifts.

## Starting a lift

Calibration says how sure Topset is of a lift's strength. It is an estimate with a spread, where 0.10 means about ±10%. It is worked out from the logged sets each time and never stored.

### The first guess

In order of preference:

1. A related lift the lifter has logged. An incline press starts at 0.85 × the bench press, and a deadlift at 1.2 × the squat (1.23 for women).
2. Body weight. A new male lifter's bench press starts at 0.6 × body weight. Women, and lifters with no sex set, use a lower table.
3. The lightest sensible load: the empty bar that lift uses, the lightest dumbbell, one plate of a stack, or 135 lb for a lift from the floor.

### Learning from sets

Each session's best working set of 1–20 reps pulls the estimate toward itself. It pulls harder when the guess is unsure, and less when the set is a noisy one: isolation and dumbbell lifts, lower-body machines, 11 or more reps, or no RPE. RPE 6 is read as four reps left.

New lifters tend to rate a set harder than it was, so their sets are read one rep easier, and intermediates' half a rep. This fades over their first sessions near failure and is replaced by the lifter's own rating offset, below.

| State          | When                                                             |
| -------------- | ---------------------------------------------------------------- |
| **Finding**    | The spread is 0.20 or more                                       |
| **Settling**   | In between                                                       |
| **Calibrated** | The spread is 0.06 or less, from at least 3 sets over 2 sessions |

The working load is `e1RM × 30 / (30 + reps + RIR)`. It uses the light end of the spread while finding and halfway to it while settling, so a first session errs light.

### Easier and harder versions of a lift

A lift opens no lighter than a harder version of it shows the lifter can do. A push press gets help from the legs, so it starts no lighter than the last overhead press sets are good for. The pairs are in `src/progression/harderLift.ts`, and only ones whose order is certain are there. The order is all that is used: we found no study that gives a trustworthy ratio for a push press and a strict press.

The harder lift's best last set gives an estimated max, and that gives the load for the top of today's reps at the top RPE. It is never more than the weight that was lifted, and it counts for 4 weeks. Once the lift has been tried at that load in its last 12 sessions, its own sets decide, so a load that proved too heavy doesn't come back. A deload, a percent of a max, or a weight that the lifter or their AI set is left alone.

### Swaps

A lift can be swapped for another that trains the same main muscle group, is logged the same way, fits the gym and avoids the lifter's limits. Swaps are ranked by the same main muscle, the same movement, whether the lifter has done it, whether it loads the muscle at a long length, and the same kind of equipment. A related lift starts from the old one's estimate.

### A new rep range

A weight earned at 6–8 reps is wrong for 10–14. When a lift comes back at another range (a new program, a changed plan, heavy and light days), its opening weight is worked out again:

1. Take the best estimated max among last time's working sets. Sets more than 12 reps from failure count as 12, unless today's reps are as high.
2. If the reps it predicts at the next weight, at the top of today's RPE, are within half a rep of today's range, the weight stays.
3. Else open at the weight for the middle of the range, rounded down to what the gym has, and aim for the reps it predicts there. The reps always stay inside the range. When the lighter weight is a far bigger step, as from 10 to 5 lb dumbbells, the weight stays and the reps start at the bottom.

A lift that fell short of the same range last time keeps its weight and aims for the bottom of the range.

## Warm-ups

Warm-ups follow the first working set:

| Lift                                                | Warm-up sets                                                |
| --------------------------------------------------- | ----------------------------------------------------------- |
| Isolation                                           | 55% × 8, or none once its muscle has worked in this session |
| Compound, 8 or more reps                            | 50% × 8, 75% × 4                                            |
| Compound, 7 or fewer reps                           | Empty bar × 10, 40% × 5, 60% × 4, 80% × 3                   |
| The same, at 3 or fewer reps or 270 lb over the bar | Those four, then 90% × 1                                    |

Dumbbells and machines start lighter. A compound whose muscles have already worked gets one set. Loads round down, deadlifts from the floor start at 135 lb, and five sets is the most. Bodyweight and timed lifts get none.

## During a workout

**Set to set, too hard.** On every lift, a working set harder than its target eases the sets still to come: 4% lighter for each point, at most 15%. A point is one RPE over the target or one rep short of the range. A first set 3 or more reps short, or at RPE 10 and short of the range, drops the full 15%. When the next weight down is a much bigger step, as from 40 to 35 lb dumbbells, or the lift has no weight, reps come off first: one for each point and one more for fatigue, never under the range.

**Set to set, too easy.** Only while a lift is finding its weight, a set 2 or more points too easy makes the next one 4% a point heavier, at most 10%. It stops after two changes, or once a set lands on target.

**Next time.** A weight eased partway earns no step up. The lift starts at the same weight again until every set holds it.

**A lighter day.** When a first working set meets its plan but feels 2 or more points harder than expected, Topset offers 5% off the sets still to come. The lifter decides.

**Reading the day.** When the first two lifts both read 5% or more under their estimates, later lifts for the same muscle groups start 5% lighter. A good day adds nothing extra.

**After time away.** After more than four weeks off, the first load drops 1% for each further week, or 2% from age 65, and at most 20%.

## Rating offset

Some lifters rate every set too hard or too easy. The offset is one number per lifter, in reps, for how far their ratings run from the truth.

A set at RPE 8 or 9 claims a number of possible reps. If a later set within four weeks, at the same weight or heavier, beats that number, the rating was at least that many reps too hard. A later set at RPE 10 at the same weight shows the exact difference, either way.

The offset looks back 56 days, uses sets of 12 reps or fewer, and never passes 2 reps. It applies once it is at least one rep and well supported. Then every rating is read through it, except RPE 6 and 10. The logged rating never changes.

## Programs and blocks

A **block** is a run of training weeks with one purpose.

### Fit check

Before a program starts, it is checked against the lifter's week, in this order:

1. **Days:** each falls on a day the lifter trains.
2. **Time:** each fits their session length.
3. **Equipment:** every lift can be done in their gym.
4. **Limits:** no lift loads an area they need to protect.
5. **Sets a week:** each muscle group is inside its range, with a lower minimum for new lifters and very short blocks. A strength block is never marked low.
6. **Focus:** a muscle to bring up gets at least 10, 12 or 14 sets a week, by experience, and comes early in a day.

   Bringing up a muscle in a running program (on the phone, `Training/BringUp.swift`) runs 6 weeks. The muscle gains 2 to 6 sets a week, up to that floor. Others give a set for each one added that day, while they stay in their own range and above half of what they had (two thirds from age 60). Arms, shoulders and glutes may go under their range by the half sets they give as helpers on other lifts, never under that half. A day never grows by more than 3 sets or 12 minutes.

7. **New lifts:** lifts never logged start light.

Each problem comes with one fix where there is one. Nothing stops the lifter from starting anyway.

### Ramping blocks

In a ramping block, effort climbs from the first week after a deload to the last week before the next. Barbell and isolation lifts climb 1 RPE point, and other compounds climb 2. Effort stops at 9, or at 10 on isolation lifts and machines.

A muscle gains one set a week for each week in which every lift training it met its target. No muscle passes 20 sets a week, and no lift passes 10.

### Block goals

A goal is a set to reach by the end of a block, such as 260 × 5. Goals are compared by estimated max, so 270 × 3 can reach it. Topset suggests one from the lift's pace, at least a step above where the block started. Each week the goal reads as reached, on pace, ahead, behind or flat. On pace means within 1% of a straight line from start to goal.

### Block review

At the end of a block, Topset proposes the next one, and each change waits for the lifter's approval.

- **Purpose.** Muscle goals repeat a build block (8–12 reps at RPE 7–8). Strength goals go from build to heavy (3–6 at RPE 8–9) to a one-week test (1–5 at RPE 9). Lifters who want both alternate build and heavy.
- **Sets.** A muscle whose lifts climbed keeps its sets. One whose lifts went flat, at under a quarter of the usual pace, gains 2 sets a week, or loses 2 if the same weights also got harder. Both stay inside the weekly range.
- **Lifts.** A lift stalled through two or more blocks at one rep range moves to a neighboring one. A lift still stalled after a lighter restart is swapped.

## Reports

The server computes every figure in a weekly check-in or block review. An AI may write the words.

**Weeks** start on the program's first day while one is running, and on Monday otherwise. Longer periods show weekly averages, so they read against the same ranges.

**New bests.** There are four kinds: estimated max, load, reps at a load, and total tonnage in a workout. Total tonnage shows only when nothing else was new. A lift's first session sets its bests, so it is never one, and neither is a tie.

**Trend** is the slope of the weekly best estimate. Under 1 lb a week either way is flat. It needs three sessions.

**Flags.** These appear in weekly reports. Their stall is looser than the progression rule above:

- _Stall:_ three or more sessions in the last three weeks with no new best estimate.
- _RPE drift:_ over a lift's last three sessions, the same load × reps never felt easier and ended at least 1 point harder.

**Adherence** is planned work done. A workout counts for its planned day anywhere in the same week, so moving Monday to Tuesday is not a miss. An extra workout does not make up for a missed one, and today's workout is never counted as missed.

**Block change** compares a lift's first week with its last and leaves deload weeks out.

**Check-in highlights** show the first three that apply:

1. A goal behind for two check-ins in a row
2. A flat muscle, with 2 more sets suggested
3. The same weights at least 1 RPE harder across two or more lifts, with a lighter week suggested
4. A strained muscle, with 2 fewer sets suggested
5. A stalled lift and its next set
6. A short week
7. New records
8. A goal reached with two or more weeks left

**The coach's read** names the one thing holding the lifter back most in a finished week. It rules causes out in the order a coach does, because more sets fix none of the others. The first that applies is the answer:

1. A lift that one of the lifter's limits points away from: swap it
2. A muscle they want to bring up that no lift trains directly: add a lift
3. A job no lift in the program does, for a muscle they want to bring up: add the lift
4. A stuck muscle whose rated sets mostly end at RPE 6 or under, where the program allows it: go to RPE 8–9
5. A stuck compound lift with a median rest under 2 minutes: rest 3
6. Two weeks of short sleep while a compound lift is stuck, the same weights feel harder, or the lifter is losing weight on purpose: sleep more
7. Cardio up by a third or more while a leg lift is stuck: 2 sets of each leg lift for a week. Not while losing weight
8. The same weights at least 1 RPE harder across two or more lifts: a lighter week
9. A stuck muscle with room in its range: 2 more sets a week, or up to 4 when it is under its range. Past the top, or after 5 stuck weeks on enough sets: another lift
10. A job no lift does, for any other muscle: add the lift

A lift is _stuck_ when three or more sessions over three or more weeks have not beaten its best estimate from the last 6 weeks. A muscle is stuck when more than half its lifts are. A lift done once a week counts, which the two-week check above misses. The furthest under its range goes first, after any muscle the lifter wants to bring up. A lifter losing weight on purpose is never told to add sets: holding steady is the win. Nor is one on a muscle goal whose weight fell 1% or more in 4 weeks.

For sleep and cardio one stuck lift is enough, whatever the rest of its muscle does.

**Short sleep** compares the week's last 14 nights with the 28 before them. Each of the two weeks has to average under 6 hours, or at least an hour under the usual. It needs 10 of the 14 nights, and 14 of the 28 for a usual. A night under 3 hours is a watch taken off, so it is left out. The aim is the usual, or 7 hours when there is none or it is under 6. Several short nights in a row can cost strength on compound lifts and not on single-joint ones ([review](https://pubmed.ncbi.nlm.nih.gov/29422383/)), and ten people on the same diet lost more lean weight sleeping about 5 hours than about 7½ ([crossover trial](https://pmc.ncbi.nlm.nih.gov/articles/PMC2951287/)). No study sets these cut-offs: they are Topset's own. The answer says the two happened together, never that one caused the other.

**More cardio** compares the last 14 days with the 28 before them, by distance or by time, walks left out. It needs 4 pieces in the 14 days and some in 3 of the 4 weeks before.

**Change nothing** is the answer when nothing above applies and a lift went up: this week's best set beats at least 2 earlier sessions at no less weight. Short sleep with lifts going up is left off the list and never called a problem.

**Jobs** are what a muscle's lifts have to cover between them: a leg curl and a hinge for the hamstrings, a leg extension, a pulldown and a row, an incline press, side and rear raises, an overhead triceps extension and a curl, calves and abs. The offer is for muscle programs of three days or more, past the lifter's first year, while weeks are left and they aren't losing weight. It adds 3 sets a week when the muscle has room, or swaps a pushdown for an overhead extension. One "Not now" ends it for that job, and two end it for the program. Ready-made programs cover every job, except the first program and the two-day ones, which say what waits.

Effort and rest need 4 readings each before they are judged. What was looked at and is fine is listed beside the answer; what was never logged is left out.

## Body weight goals

A lifter can choose to gain, hold or lose weight for 12 weeks. The pace is a share of the body weight they start at:

| Way  | Aim a week | Fine from | To                                 |
| ---- | ---------- | --------- | ---------------------------------- |
| Gain | 0.25% up   | 0.1% up   | 0.5% up, or 0.35% up when advanced |
| Hold | level      | 0.2% down | 0.2% up                            |
| Lose | 0.6% down  | 0.3% down | 1% down                            |

1. Leave out the first 7 days, when food and water move weight more than fat or muscle do.
2. Draw a straight line through the weigh-ins of the last 28 days. It needs 5 of them over 14 days.
3. The pace is off when the line is outside the fine range by more than its standard error, so day-to-day swings never set it off.

Topset says how the pace is going and leaves what to do about it to the lifter. While losing, sets stay as they are, a lift that holds is the win, and flat lifts never bring up a lighter week. Losing is never offered to a lifter whose birth year says they may be under 18.

## Your own number of sets

Lifters differ in how many sets a week each muscle does best on, and one lifter's gains tend to repeat. So the last year of workouts is read for what each number did.

1. Weeks in a row within 1.5 sets of each other make a stretch, counted like a program's sets: 1 for a lift that trains the muscle directly and half for one that helps. It needs 5 weeks. Lighter weeks, weeks under 60% of the usual sets and the week under way are left out, and more than 2 weeks off starts a new stretch.
2. A stretch's gain is the slope of a straight line through one lift's estimated max each day, a month at a time. The same lift is used for every stretch: the one with the most of them, with at least 5 days in each. Lifts that hurt lately are left out.
3. A stretch in which body weight fell 1% a month or more is left out, because the lost weight explains it. Nothing is said while losing weight on purpose.

A number **did best** when it gained at least 1 lb a month more than the program's number now, and more than one standard error of the difference. Gains slow with time, so an older stretch also has to have gained twice as much. **Fewer sets did as well** when they gained within half a pound a month, less than 12 weeks apart, with little enough noise to say so.

The number has to be inside the muscle's weekly range, at most 4 sets more or 6 fewer than now. A number tried twice counts by its last time. After an answer, the muscle is left alone for 12 weeks. Changes in effort or rep range between stretches are not corrected for.

## A lift that hurts

The lifter says where it hurts: one of the joints the lift loads, or the muscle itself.

1. A sore joint gets another lift for the same muscle that asks less of that joint, from a list made by hand. It has to suit the lifter's gym and what they avoid, and can't be sore too. It starts 20% lighter than its usual weight and takes the slot in the program.
2. A sore muscle, or a joint with no easier lift, stops the lift for the day.
3. Today asks after 7 days if it feels better, or after 14 when it has hurt before. "No" asks again in 7.
4. Back in the program, its workouts go 60%, 75%, 90% and then 100% of the heaviest working set from the day it hurt, rounded to the gym. A lift with no weight to take off does that share of its reps. Hurting again on the way keeps the first weight to climb to.

Until six weeks after it comes back, a sore lift never counts as stuck. The steps are a careful choice, not a studied number: strength holds for about 4 weeks off, and trials that let some pain in did no worse.

## Readiness

Readiness compares today's heart rate variability (HRV), resting heart rate and sleep with the lifter's own last 30 days.

1. For each, take the 30-day average and its usual swing (one standard deviation, and at least 5% of the average).
2. Measure how many swings today is from average, up to 3.
3. Combine them. HRV counts half, and resting heart rate and sleep a quarter each. Higher HRV and more sleep help, and a higher resting heart rate hurts.
4. The score is 75 plus 12.5 a swing, from 0 to 100.

**Green** is 70 or more, **yellow** 50 to 69 and **red** under 50. A measure needs a value today and 14 days of history. Without them, there is no score.

## Comparisons

**Lift levels** place a lift at Beginner, Novice, Intermediate, Advanced or Elite, against lifters of the same sex, size and age. The base lines are multiples of body weight for a 180 lb man. They bend with body weight along the DOTS curve and ease from age 40 by the McCulloch multiples. A level goes up 1% past the next line and comes down 3% under its own, so a change in body weight does not make it flicker.

**Lift strength** picks the set a level comes from: the highest estimated max in the last 6 months from a set of 10 reps or fewer at RPE 8 or harder. A set with no RPE says too little about effort to earn a level. The 12-week gain is the best estimated max of the last 4 weeks over the best of the 4 weeks before the 12, in percent.

**Wilks** scales a squat, bench press and deadlift total by body weight, using the original formula. Its percentile compares the score with raw competition lifters of the same sex and age since 2015, from [OpenPowerlifting](https://www.openpowerlifting.org)'s public-domain data.

**Challenges** between friends reward consistency as well as strength:

- _Training weeks:_ 300 points for training every planned day, in proportion for fewer. Extra days add nothing.
- _Lift duels:_ the gain in estimated max against the usual gain at each lifter's level, from 2.5% a month for a beginner to 0.25% for elite.
- _Miles duels:_ raw distance, or a percentage of each runner's usual week. With a head start, each person begins as far along as their usual week falls short of the biggest one in the group, over the days it runs.
- _Tug of war:_ a workouts challenge with several friends splits into two even sides, and a side pulls with the average of its people's points.
- _Pass the ball:_ a workout, or 20 minutes of cardio, lets whoever holds the ball throw it on. Holding it at the end loses.
- _Bingo:_ one 3 by 3 card for everyone. The first to finish three in a row wins; with no row, the most squares.
- _Keep the sun up:_ it starts at 0.7 of the way up and goes down after 2 to 4 nights with nobody training. A workout lifts it so that about 70% of everyone's plan keeps it up to the end, and nobody lifts it past their own plan.
- _Relay:_ a leg is each person's usual week over the days it runs, split by how many carry the baton, a mile at least.
- _Match me:_ a called set is turned into the same share of each person's own best. No answer or no call in 48 hours is a letter, and four letters is out.
