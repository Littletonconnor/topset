# RFC 0028: Coaching that learns each lifter

Status: Accepted (2026-12-16). Extends [RFC 0023](0023-training-methodology.md) parts 5 and 6, and [RFC 0025](0025-training-rules-from-simulated-lifters.md). Its block check-in is widened to weekly check-ins with goals by [RFC 0029](0029-block-goals-and-weekly-check-ins.md).

## Summary

Topset's progression should coach each lifter the way a good coach would after a few months of watching them: knowing how fast each of their lifts climbs, how honestly they rate effort, how much work each muscle needs, what to do when a lift stops moving, and whether a program fits their week before it starts. The rules of RFC 0023 apply the same fixed steps to everyone, so they serve the median lifter well and the rest less well. Lifters differ: in matched training, the spread in muscle growth between people is about 40 times the spread between two programs in the same person [[1]](#sources), and about half of lifters gain clearly more from extra sets while the rest do not [[2]](#sources).

This RFC adds a **lifter model**: a small set of numbers about one lifter, replayed from their own logged sets on the phone, like the calibration state. It holds each lift's pace, the lifter's rating offset, each muscle's response to volume, and today's reading. Nine rules read it: per-lift pace, stall responses chosen by cause, rating correction, a first set that sets the day, volume that adapts per muscle, blocks with a purpose, a fit check for every program, swaps that keep the stimulus, and a reason behind every number. Everything runs without AI. The lifter sees the result in three places only, the target, the lift's page and one check-in at the end of each block, so the screens stay as quiet as they are today.

## Problem

Muscle and strength grow at different rates in different people given the same program [[1]](#sources)[[2]](#sources), and lifters misjudge effort by different amounts [[3]](#sources)[[4]](#sources). A rule set that treats every lifter alike is right on average and wrong for most individuals. RFC 0023 made the first sessions measure the lifter; nothing after calibration keeps measuring them.

### Fixed load steps ignore each lift's pace

Double progression adds one load step when every set reaches the top of the range, and RFC 0023 adds a second step when effort runs two points easy. A lifter whose squat climbs 10 lb a week and one whose lateral raise climbs 2.5 lb a month get the same rule. The fast lift spends sessions below what the lifter can do; the slow one is pushed into missed sets, which RFC 0023 then reads as a stall. The pace of each lift is already in the log: the e1RM of its best set over the last sessions.

### Stalls get one answer in a fixed order

RFC 0023 answers every stall the same way: hold, then drop 5%, then offer a swap. Coaches pick the answer by cause [[5]](#sources)[[6]](#sources): fatigue across the body calls for a deload, a worn-out rep range for a new one, a big kit step for more reps, low volume for more sets, a lift that has stopped answering for a variation. Applying the same ladder to all of them wastes weeks on the wrong fix.

### Ratings are corrected only during calibration

RFC 0023 learns a rating bias while a lift is calibrating and then stops. Rating accuracy changes with training age, rep count and closeness to failure [[3]](#sources)[[4]](#sources), and the repository already detects ratings that ran hard (`packages/training/src/rpeCheck.ts`) without feeding that back into progression. A lifter who rates every hard set 8 when it was a 9 keeps getting loads that are too heavy.

### The day's readiness stays inside one lift

The set-to-set rule (`progression/inSession.ts`) moves later sets of a lift after a first set that misses its target. Readiness is a property of the lifter that day, not of one lift [[7]](#sources)[[8]](#sources), yet a first lift that reads 8% under its estimate tells the next lift nothing.

### Volume per muscle is the same for everyone

Blocks start every muscle in its band and add at most one set a week. Maintaining a lifter's earlier weekly sets grew muscle as well as raising them by 30% or 60% in trained men [[9]](#sources), while some individuals respond clearly to more sets [[2]](#sources). Neither "always add" nor "never add" fits; the right number of sets is the one the muscle's own lifts respond to.

### Blocks have no purpose beyond a ramp

Every block is an effort ramp and a deload. Periodized training improved 1RM more than non-periodized training (effect size 0.31) with no difference in muscle growth [[10]](#sources), so lifters training for strength lose a measurable gain, and no block re-anchors the e1RM that every target depends on.

### Programs start before anyone checks they fit

`validate_program` warns about volume and method (`apps/api/src/services/programMethodology.ts`), but nothing checks a program against the lifter's days, session length, gym, injuries or weak points. A program that needs 80 minutes in a 60-minute slot, or overhead presses for a lifter with a shoulder note, fails in its first week, and adherence depends on the lifter believing the plan is theirs [[11]](#sources).

### Swaps start from nothing

Swapping a lift picks from the catalog by name; the new lift starts its calibration from priors, and the old one's history is not used even when the two are siblings in `LIFT_RATIOS`.

### Reasons stop at one line

Every target carries an 80-character `because` (RFC 0023 goal 4). It names the rule but not the lifter-specific inputs behind it, such as the lift's pace or a rating correction. Explaining why a recommendation was made raises its acceptance [[12]](#sources), and the inputs are the part only Topset knows.

## Goals

1. **Each lift moves at its own pace.** In the simulated year, lifters whose true gain rates differ by 4× reach the same share of their ceiling (within 10 points) by week 52. Measured by a new simulation check.
2. **Ratings converge.** A simulated lifter who rates one rep easy or hard has their working sets land within ±1 RPE of target within 6 sessions of a lift being calibrated. Measured by the simulation.
3. **Stalls end sooner.** The median stall in the simulated year ends (a new best) within 3 sessions of its first response, and no stall lasts more than 9 sessions without a change of load, rep range or exercise. Measured by the simulation.
4. **Every program is checked before it starts.** 100% of programs proposed by the lifter, by Topset or by an AI carry a fit result, and every seeded misfit in a fixture set (days, minutes, equipment, constraint, volume) is flagged. Measured by fixtures in TypeScript and Swift.
5. **Every number explains itself.** Every target has a reason with up to three named inputs, readable on the phone and over MCP. Measured by fixtures.
6. **Nothing needs AI, and nothing slows down.** All rules run on the phone within the Instant budgets: the lifter model for 40 lifts over a year rebuilds in at most 10 ms, and logging a set stays at most 50 ms. Measured by the perf tests.

## Proposal

The parts are ordered by how much they change the lifter's next session. The lifter model comes first because every other part reads it. Every threshold is a named constant in `packages/training`, mirrored in the Swift `Training` target and held together by shared JSON fixtures, as RFC 0023 requires. Grades follow RFC 0023: **strong**, **moderate**, **weak**; weak rules are constants to tune against Topset's own logs.

### 1. The lifter model

The lifter model is derived, never stored: it is replayed from logged sets in order, so two devices always agree and a deleted set changes it at once. It holds:

| Part            | What it is                                                           | Read by    |
| --------------- | -------------------------------------------------------------------- | ---------- |
| Pace per lift   | e1RM change per week, with its spread                                | Parts 2, 5 |
| Rating offset   | Reps the lifter's ratings run easy (+) or hard (−), with its spread  | Parts 3, 4 |
| Muscle response | Per muscle group: how its lifts' pace changed after its sets changed | Part 6     |
| Today           | The first working set's e1RM against the estimate, this session only | Part 4     |

Each part starts from a prior and moves with evidence by the same weighted update as calibration (`mu += K(z − mu)`, RFC 0023 part 2), so a new lifter gets sensible defaults and an experienced one gets their own numbers.

### 2. Per-lift pace (weak)

A lift's pace is the slope of its best-set e1RM over its last 6 to 10 sessions since the last break of more than 2 weeks, fitted by the median of pairwise slopes, which ignores one noisy session. It is shrunk toward a prior by experience and lift kind (new lifters on barbell compounds 1.5% a week, intermediate 0.5%, advanced 0.25%; isolation half of that), and the prior's weight fades as sessions add up.

Pace sets the size and timing of a load step, never the shape of progression: double progression still adds reps, then load. The next load is the e1RM projected to the session date at that pace, converted to the target reps and RPE, rounded down to the gym's loads, and capped as RFC 0023 caps it (+5% a session once calibrated). A fast lift takes two steps where it has earned them; a slow lift on coarse kit builds reps longer before its step (RFC 0023's big-step rule). A pace at or under zero for 3 sessions is a stall (part 5).

### 3. Rating offset (moderate in direction [[3]](#sources)[[4]](#sources), weak in numbers)

One offset per lifter, in reps, replaces the calibration-only bias. It learns from three signals: a later set that beats what a rating said was possible (rating ran hard, `rpeCheck`), reps past the target at the same load and rating (ran easy), and RFC 0023's optional rep-outs, where the lifter predicts reps left before the last set. It starts at RFC 0023's bias (+1 new, +0.5 intermediate, 0 advanced), is bounded to ±2 reps, and is read wherever effort is judged: progression, the set-to-set rule and calibration. Logged ratings are never changed. Once the offset passes one rep with a spread under half a rep, the lift's reason names it ("Your 8s have run about a rep easy").

### 4. The first set sets the day (moderate [[7]](#sources)[[8]](#sources))

The first working set of each lift gives today's reading: its e1RM against the lifter model's estimate, after the rating offset. Inside a lift, RFC 0023's set-to-set rule stands. Across lifts, the reading carries forward: when the first two lifts of a session both read 5% or more under their estimates, later lifts that train the same muscles start 5% lighter, and the existing lighter-day offer (`offDayOffer`) appears once with the reading as its reason. A reading 5% or more over adds nothing beyond RFC 0023's set-to-set rule, because one good day is not a trend. A `top_backoff` slot computes its back-off sets from today's top set, not from the plan.

### 5. Stall responses chosen by cause (weak, from coach practice [[5]](#sources)[[6]](#sources); deload timing moderate [[13]](#sources))

A stall is detected as RFC 0025 defines it. The response is the first cause that matches, each with a one-line reason:

| Cause              | Signal                                                                           | Response                                                    |
| ------------------ | -------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| Whole-body fatigue | 2 or more lifts stalled this week, or today readings under 5% in 2 of 3 sessions | Offer an early deload (RFC 0023 part 6)                     |
| Kit step too big   | Next load step over 10% of the load                                              | Build reps to the top of the range plus 2 (RFC 0023 part 5) |
| This lift is tired | Same load and reps at a rating 1 or more higher across the run                   | Drop 5–10% and build back (RFC 0023's second stall)         |
| Too few sets       | The lift's muscle group sits in the bottom third of its band                     | Add 2 sets to that muscle next block (part 6)               |
| Rep range worn out | Same rep range for 2 or more blocks                                              | Move to the neighbouring range next block (6–10 ↔ 10–15)    |
| Stopped answering  | A drop has already been tried in this block                                      | Swap to a lift that keeps the stimulus next block (part 8)  |

Responses inside a block change only the load and reps of that lift; responses at the next block change the program and are proposed in the block check-in (see How the lifter sees it).

### 6. Volume that adapts per muscle (moderate in direction [[2]](#sources)[[9]](#sources), weak in numbers)

At the end of each block, each muscle group gets one of three answers from its lifts' pace and the lifter's ratings. Each lift's pace here is its own over the block's sessions (part 2's median of slopes, before the prior is blended in), as a share of its prior. A muscle is **flat** when the median share of the lifts whose primary group it is falls under a quarter (under 0.125% a week for an intermediate's compounds), and **climbing** otherwise, so a slow but real climb counts as climbing for every lifter:

- **Climbing**: keep its sets. More sets would cost time without a clear return [[9]](#sources).
- **Flat and not tired** (no rating 1 or more higher at the same load and reps across the block): add 2 sets a week, up to the top of its band, 20 a week and 10 a session (RFC 0023 part 6).
- **Flat and tired** (a rating rose at the same load and reps, or e1RM fell over the block): remove 2 sets, never below the bottom of its band.

A muscle with fewer than 3 sessions on its lifts in the block keeps its sets. Simulation check: across the simulated lifters, no muscle leaves its band, and a muscle that stays flat and not tired reaches the top of its band within 5 blocks.

The muscle response part of the lifter model records what each change did, so a muscle that grew after more sets gets the next increase sooner, and one that did not gets it later. Priority muscles from the block form start 4 sets higher, as they do today.

### 7. Blocks with a purpose (moderate for strength [[10]](#sources), weak in structure)

The lifter's goal picks the block sequence:

- **Build muscle**: accumulation blocks with RFC 0023's effort ramp and a deload. In the last accumulation week, barbell and machine lifts end with one rep-out at RPE 9 (barbell) or 10 (machine), which re-anchors the e1RM without a 1RM test.
- **Get stronger**: accumulation (8–12 reps), then intensification (3–6 reps at RPE 8–9), then a test week (one top set to RPE 9 at 1–5 reps on main lifts), then a deload. Periodization improves 1RM, and undulating rep ranges improved it most in trained lifters [[10]](#sources).
- **Both**: alternates the two.

Each block carries its name and purpose ("Build: more sets, same weights", "Heavy: fewer reps, heavier"), which the reason lines use.

### 8. Swaps that keep the stimulus (moderate for variation [[14]](#sources), weak for ranking)

Swap candidates are ranked by: the same primary muscle group, the same movement pattern, the long-length preference of RFC 0023 part 6, the lifter's gym, any constraint the lifter recorded, and whether the lifter already has history on it. The new lift's first load comes from the old one through `LIFT_RATIOS` when they are siblings, so it starts near its weight instead of at the floor. A swap made for a stall or a busy machine keeps the old lift's place, sets and rep range in the program.

### 9. A fit check for every program (weak)

Every program draft, whoever made it, gets a fit result before it starts. It checks, in this order:

1. **Days**: the program's days against the lifter's days, or its count for any-days programs.
2. **Time**: each session's minutes (working sets × (work + rest) + warm-ups, at the lifter's rest times) against the session length.
3. **Kit**: every exercise against the lifter's gym.
4. **Constraints**: every exercise against the lifter's recorded constraints, matched by the catalog's body areas and movement patterns.
5. **Volume**: every muscle group against its band (`validate_program`'s existing rules), with priority muscles above the rest.
6. **History**: stalled lifts kept without a change, and how many lifts start without a calibrated load.

Each finding carries one fix where one exists (drop a set, swap an exercise, move a day). The result is "Fits your week" or "N things to fix"; nothing blocks starting. `validate_program` returns the same result to the lifter's AI.

### 10. A reason behind every number (moderate [[12]](#sources))

Every target carries a structured reason: the rule's one line (RFC 0023's `because`), plus up to three named inputs from the lifter model with their values, such as the lift's pace, the rating offset or today's reading, and what happens next. The phone renders it in the lift's Why sheet; `get_exercise_progress` returns it so the lifter's AI quotes the same figures.

### How the lifter sees it

The nine parts surface in three places, so no screen gains a new kind of thing to read:

1. **The target.** The live workout and the lift's page show the number and its one line, as today. The Why sheet lists the inputs.
2. **The lift's page.** Next time gains the lift's pace ("Climbing about 5 lb every 2 weeks") or its stall response.
3. **The block check-in.** Changes that only move loads and reps apply on their own, because each is small and the next session corrects it. Changes to the program (sets per muscle, rep ranges, swaps, the next block's purpose) are gathered into one check-in at the end of each block, reviewed like any draft, each with its reason and a switch. The fit check heads every program review.

This keeps Topset's rule that program changes are drafts the lifter accepts, and it gives a lifter who never connects an AI the same check-in an AI would write. The lifter's AI reads the lifter model and may add a check-in of its own; it is never needed.

## Research

### Sources

1. [Damas et al. 2019, Myofibrillar protein synthesis and muscle hypertrophy individualized responses](https://pubmed.ncbi.nlm.nih.gov/31268828/). Peer-reviewed within-subject trial, n = 20; abstract read.
2. [Hammarström et al. 2020, Benefits of higher resistance-training volume are related to ribosome biogenesis](https://www.biorxiv.org/content/10.1101/666347v1.abstract). Peer-reviewed in J Physiol (preprint read), within-subject, n = 34.
3. [Halperin et al. 2022, Accuracy of reps-in-reserve predictions](https://sportrxiv.org/index.php/server/preprint/view/67). Meta-analysis, read as preprint.
4. [Zourdos et al. 2019, Proximity to failure and total repetitions influence RIR accuracy](https://read.qxmd.com/read/30747900/proximity-to-failure-and-total-repetitions-performed-in-a-set-influences-accuracy-of-intraset-repetitions-in-reserve-based-rating-of-perceived-exertion). Peer-reviewed; abstract read.
5. [RP Hypertrophy app, progressions](https://help.rpstrength.com/hc/en-us/articles/43864744488599-Hypertrophy-App-Progressions). Official docs.
6. [MacroFactor, Smart progressions](https://help.macrofactorapp.com/en/articles/305-understanding-and-using-smart-progressions). Official docs.
7. [Hickmott et al. 2022, Autoregulation of load and volume, meta-analysis](https://pmc.ncbi.nlm.nih.gov/articles/PMC8762534). Peer-reviewed.
8. [Larsen et al. 2021, Autoregulation methods for maximal strength, systematic review](https://www.peerj.com/articles/10663). Peer-reviewed, 14 studies, 356 participants.
9. [Scarpelli et al. 2024, Training volume increases or maintenance based on previous volume](https://openrepository.aut.ac.nz/items/87b4d27e-50d0-4dd4-b652-1cf456281ded/full). Peer-reviewed trial, 29 completers.
10. [Moesgaard et al. 2022, Effects of periodization on strength and muscle hypertrophy](https://pubmed.ncbi.nlm.nih.gov/35044672/). Peer-reviewed meta-analysis, 35 studies; abstract read.
11. [Rhodes et al. 2017, Factors associated with participation in resistance training](https://pubmed.ncbi.nlm.nih.gov/28404558/). Peer-reviewed systematic review, 51 data sets; abstract read.
12. [Cramer et al. 2008, The effects of transparency on trust in and acceptance of a content-based art recommender](https://link.springer.com/article/10.1007/s11257-008-9051-3). Peer-reviewed between-subjects study, n = 60; abstract read.
13. [Bell et al. 2023, Deload Delphi consensus](https://pmc.ncbi.nlm.nih.gov/articles/PMC10511399/). Peer-reviewed.
14. [Kassiano et al. 2022, Does varying resistance exercises promote superior muscle hypertrophy and strength gains?](https://pubmed.ncbi.nlm.nih.gov/35438660/). Peer-reviewed systematic review.

Several sources were read as abstracts or preprints, as marked. No vendor publishes its progression formula; their behaviour is taken from their documentation.

### What we learned

1. Individuals differ far more than programs do: between-person variation in growth was about 40 times the variation between two protocols in the same person [[1]](#sources), and 15 of 34 untrained lifters gained clearly more from 3 sets than from 1 while the rest did not [[2]](#sources). A coach that learns the individual has more room than one that tunes the average.
2. Keeping a trained lifter's earlier weekly sets grew muscle as well as raising them by 30% or 60% [[9]](#sources). Adding sets is a response to a muscle that stops responding, not a default.
3. Effort ratings are least accurate far from failure and in long sets, and improve with practice [[3]](#sources)[[4]](#sources), so a per-lifter offset learned from what they lift next is better than a fixed bias.
4. Load and volume autoregulation are at least as good as fixed loading for strength and growth [[7]](#sources)[[8]](#sources), which supports letting the first set of a day move the rest.
5. Periodized training gives a small strength edge and no growth edge [[10]](#sources), so blocks with a purpose belong to strength goals, and growth goals keep the ramp.
6. Varying exercises within limits does not hurt growth and can spread it across a muscle [[14]](#sources), so a swap that keeps the muscle and pattern is safe.
7. Explaining why a recommendation was made raised acceptance of it, while showing the system's confidence did not [[12]](#sources), so reasons name inputs and stay free of probabilities.
8. **Where this RFC goes further than its sources:** the pace priors, the 5% reading threshold, the stall-cause order, the ±2 set volume steps and the fit check's order are engineering choices to tune against Topset's logs and the simulated lifters.

## Alternatives considered

**Keep the fixed rules.** They are simple and proven on the median lifter. They lose because the evidence on individual variation [[1]](#sources)[[2]](#sources) says the median lifter is rare, and the log already holds what is needed to do better at no cost to the lifter.

**Let the lifter's AI do the tailoring.** An AI can read the log and judge. It loses because Topset must work as well for a lifter who never connects one, and an AI without the lifter model would recompute it differently in each conversation. The AI reads the same model instead.

**Apply every change on its own, with undo.** The quietest option: no check-in at all. It loses for program changes, which alter what the lifter does for weeks, and Topset's rule is that such changes are drafts the lifter accepts. Load and rep changes still apply on their own.

**A coaching dashboard of everything Topset has learned.** It makes the model fully visible. It loses as the default because it adds a screen of numbers that most lifters do not need to act on; the Why sheet shows the same inputs where they matter.

**Train a model on many lifters' data.** Population models can predict a first load without history. They lose because Topset has no such data, runs no models of its own, and every rule here must run on the phone.

## Tradeoffs and risks

- **More rules to keep in step.** The lifter model and its nine rules, in two languages, raise the cost of every change. Shared fixtures and the simulated lifters are the guard; a rule that cannot be shown to help in the simulation is not built.
- **Noisy learning.** Pace and rating offset learned from noisy ratings could chase noise. Both shrink toward priors and move by weighted updates, and both are bounded.
- **A check-in the lifter ignores.** If the block check-in goes unanswered, the next block starts as it was, with only load and rep changes applied; nothing waits on it.
- **Revisit** if Topset's own logs show the pace-based step missing more sets than double progression did, or if most lifters turn off check-in changes.
