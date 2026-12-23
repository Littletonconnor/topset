# RFC 0023: Training methodology, calibration and warm-ups

Status: Accepted (2026-12-13). Amended by [RFC 0025](0025-training-rules-from-simulated-lifters.md): calibration past 12 reps, floor pulls on blocks, stalls against recent sessions, and big kit steps.

## Summary

Each workout should push the lifter to the right edge of what grows muscle, and it should do that from the first session, before the log holds enough history to know what "right" means. Today the rules know what to do once a lift has a clean history, but they guess on a first exposure ("pick a weight for 8 reps at RPE 8"), ignore how hard a set felt unless the lifter hits the top of the range, never warm the lifter up, and leave volume, deloads and stalls to the lifter or their AI.

This RFC defines one training methodology, grounded in the hypertrophy literature and in how the leading apps progress, and turns it into deterministic rules that run on the phone without any AI. Growth depends mostly on hard sets per muscle per week, taken close to failure, in almost any rep range from 5 to 30 [[1]](#sources)[[4]](#sources)[[6]](#sources). The progression model barely changes growth [[8]](#sources)[[9]](#sources), so double progression stays the default. What changes is the part the app controls: a calibration state for every exercise that turns the first sessions into measurement, an RPE-aware adjustment within and between sessions, stall and deload rules, a warm-up generator, and volume checks per muscle. The lifter's own AI reads the same rules over MCP and adds judgement on top; it is never needed for any of them.

## Problem

Muscle grows when a muscle gets enough hard sets, close enough to failure, often enough, and keeps getting slightly more over time [[1]](#sources)[[5]](#sources). A logging app that wants each session to push the lifter has to answer four questions for every exercise on every day: what load, how many reps, how hard, and how many sets. Topset answers the first two well only once a lift has history, answers the third only as a cap, and leaves the fourth to the program.

### First exposures are guesses

`nextTarget` returns `first_time` with either the e1RM-solved load of the same exercise or no load at all. With no history the lifter reads "First time. Pick a weight for 8 reps at RPE 8." Lifters in their first weeks misjudge reps in reserve by 4–5 reps [[12]](#sources), so a self-picked first load is often far too light or too heavy, and the second session inherits the error. Logged history for a related lift (bench for incline bench, squat for front squat) is ignored, as is the warm-up the lifter just did. Of the leading apps, three give no load at all for an unlogged exercise [[17]](#sources)[[18]](#sources)[[20]](#sources); the ones that guess do so from population data Topset does not have [[19]](#sources). The first sessions are where a new lifter decides whether the app understands them.

### Effort is read only at the top of the range

Double progression adds load when every set reaches the top of the range at or under the RPE cap, and otherwise adds reps. A set of 8 at RPE 5 against a target of 8 is treated the same as 8 at RPE 8, so a load that is clearly too light takes weeks of single-rep steps to correct. A controlled trial adjusted load by about 4% per RPE point off target with equal hypertrophy and a small strength edge [[8]](#sources). Single ratings are noisy (a mean error near 1 rep, a between-person SD near 1.5 [[11]](#sources)), so acting on every point would make loads jump; acting on none wastes the signal.

### Big load steps stall small lifts

The next load step is the gym's increment. On a 15 lb dumbbell lateral raise the next dumbbell is a 33% jump, which no lifter can take at the same reps. The rule then holds forever or the lifter edits the load by hand. Adding reps until the step is affordable gives the same growth [[9]](#sources), and the apps that handle this well do exactly that [[17]](#sources)[[18]](#sources)[[20]](#sources).

### Stalls, deloads and layoffs are left to chance

`miss_limit` and `miss_action` drop the load after repeated misses at the bottom of the range, and a program can list deload weeks. There is no stall rule based on e1RM, no offer of an early deload when several lifts fall, and no discount after weeks away. Surveyed athletes deload about every 5–6 weeks [[15]](#sources); strength holds for about four weeks off and declines after [[16]](#sources).

### Warm-ups ignore the working set

The app fills warm-up rows from one fixed ramp in `Store/WarmUpPlan.swift`: the empty bar, then about 50%, 70% and 85% of the working weight on a barbell, the same three sets before a heavy triple as before a set of 12. The ramp lives only in the app, so the server and the lifter's AI cannot see or explain it, and the most useful calibration signal of a session, how the last warm-up felt, is never read. A heavy last warm-up at about 75–85% of the working load is what improves working-set performance [[13]](#sources), while before sets of about 10 reps warm-ups make little difference [[13]](#sources), so the number of sets should follow the working reps and load.

### Volume per muscle is reported, not planned

`trainingSummary` reports sets per muscle group against bands, but nothing applies the per-session ceiling or the weekly ramp when a program is built or progressed. Growth stops rising detectably past about 11 fractional sets per muscle in one session [[2]](#sources), so a day with 16 chest sets wastes a third of its time.

## Goals

1. **Every exercise has a calibration state.** Each lifter and exercise pair has an e1RM estimate with a stated uncertainty and source, computed only from logged sets and the lifter's profile. Measured by shared fixtures that run identically in TypeScript and Swift.
2. **First loads land close.** At least 70% of first working sets on a never-logged exercise land within ±1 RPE of the target after the in-session ramp, and no first working set is above RPE 9. Measured from logged sets once the build ships.
3. **Calibration is fast.** An exercise reaches the calibrated state within 2 sessions in at least 80% of cases. Measured from logged sets.
4. **Every number says why.** Every prescribed load, rep target, warm-up and set change carries a `because` line of at most 80 characters naming its rule.
5. **Nothing needs AI.** Every rule here runs on the phone with no network and no model, within the Instant budgets (logging a set at most 50 ms). Measured by the existing perf tests.
6. **The AI reads the same rules.** MCP tools return calibration state and rule names, and `validate_program` flags the same volume limits the app applies.

## Proposal

The parts are ordered by impact on the lifter's next session. Calibration comes first because every other rule needs a load to work from; warm-ups come right after it because they are how calibration happens inside a session. Every number below is a named constant in `packages/training`, mirrored in the Swift `Training` target (the Swift module that ports `packages/training`, checked by the same JSON fixtures), so tuning a value is a one-line change with a fixture.

The evidence grade beside each rule follows the research: **strong** where several meta-analyses agree, **moderate** for one meta-analysis, a few trials or a large dataset, **weak** for coach or app convention and for engineering choices. Weak rules are constants to tune against Topset's own logs, not claims.

### 1. One e1RM model, used both ways

Topset already estimates e1RM from load, reps and reps in reserve with one formula. The same function solves a load for a target, so estimating and prescribing can never disagree:

```ts
e1rm = load * (1 + (reps + rir) / 30); // rir = 10 - rpe + rirBias
pct = (reps: number, rpe: number) => 1 / (1 + (reps + 10 - rpe) / 30);
// prescribed load = e1rm * pct(reps, rpe), rounded down to the gym's loads
```

At moderate reps it matches the widely used RPE chart within one or two points (5 reps at RPE 8 is 81.1% on both) [[10]](#sources). Sets above 12 reps are excluded from estimates, because both 1RM equations and RPE ratings lose accuracy there [[11]](#sources)[[14]](#sources).

### 2. Calibration state per exercise

Each lifter and exercise pair carries an estimate in log space: `mu = ln(e1rm)`, its variance, its `source`, and the count of qualifying sets. It is derived by replaying the lifter's logged sets in order, so it is never stored or synced and two devices always agree. The phone caches it with the other per-exercise stats.

**Prior, first available wins** (weak):

1. The exercise's own history, discounted after a layoff (part 5).
2. A sibling the lifter has logged: same movement pattern and equipment family, converted by a ratio.
3. A family anchor (squat, bench, deadlift) converted by a ratio.
4. Bodyweight × sex × experience, from Apple Health bodyweight and the profile.
5. The floor: the empty bar, 135 lb on floor lifts, the lightest dumbbell or the lightest stack plate.

Each source has a spread: own history 0.05 (plus 0.01 per week away, at most 0.15), sibling or anchor the anchor's spread plus the ratio's, bodyweight 0.30 (0.35 when sex is not set), floor 0.40. Ratios come from a single table (excerpt):

| Exercise                   | From       | Ratio | Spread | Grade                                           |
| -------------------------- | ---------- | ----- | ------ | ----------------------------------------------- |
| Front squat                | Back squat | 0.80  | 0.10   | Weak, crowd data [[21]](#sources)               |
| Incline barbell bench      | Bench      | 0.85  | 0.10   | Weak, crowd data [[21]](#sources)               |
| Dumbbell bench, per hand   | Bench      | 0.38  | 0.15   | Weak, crowd data [[21]](#sources)               |
| Romanian deadlift          | Deadlift   | 0.70  | 0.15   | Weak, crowd data [[21]](#sources)               |
| Overhead press             | Bench      | 0.64  | 0.10   | Weak, crowd data [[21]](#sources)               |
| Smith bench                | Bench      | 0.88  | 0.08   | Moderate, one controlled study [[22]](#sources) |
| Leg press, isolation lifts | none       | none  | none   | Machines vary too much: floor plus ramp         |

Bodyweight priors sit at or below the beginner tier of crowd strength standards (a new 180 lb man: squat 0.75×, bench 0.60×, deadlift 1.00×, press 0.40× bodyweight) [[21]](#sources), so the guess errs light.

**Update** (weak; noise from a large dataset [[14]](#sources)): after each session, a qualifying set (12 reps or fewer at RPE 7 or higher, or a rep-out) moves the estimate by a weighted update, `mu += K(z - mu)` with `K = s2 / (s2 + r2)`: a confident estimate moves little, an uncertain one moves a lot, and the variance shrinks with each set. Observation noise is 0.085 in log units for a rep-out, ×1.5 for isolation and dumbbell work, ×2 for lower-body machines and for 11–12 reps. When an exercise moves, unlogged siblings move by half that much on the same equipment and 0.3 on other equipment.

**Rating bias** (moderate in direction [[11]](#sources)[[12]](#sources)[[23]](#sources), weak in numbers): each lifter carries an RIR bias that starts at +1 rep for new lifters, +0.5 for intermediate and 0 for advanced, and is learned from rep-out sets where the lifter predicted their reps first. Rating error roughly halves after 4–6 sessions with a set at or near failure [[23]](#sources), so tolerance is tied to those exposures, not to calendar weeks.

**States the lifter sees** (copy says what to do next):

| State               | When                                                | The lifter sees                                                       |
| ------------------- | --------------------------------------------------- | --------------------------------------------------------------------- |
| Finding your weight | spread ≥ 0.20                                       | "Rate your first working set and Topset sets the rest."               |
| Settling            | 0.06–0.20                                           | Normal targets; "One or two more sets near your target lock this in." |
| Calibrated          | spread ≤ 0.06 and 3 qualifying sets over 2 sessions | Normal progression, no label                                          |

### 3. The first session is the calibration

1. **First load** (weak): `exp(mu − spread) × pct(reps, RPE)`, rounded down: the estimate's 16th percentile at RPE 7 (RPE 6 for new lifters and after a layoff over 12 weeks). A light first set costs one set; a heavy one costs the session. Week 1 of a controlled RPE study aimed at RPE 5–7 for the same reason [[8]](#sources).
2. **Warm-ups as the ramp** (weak): the lift gets its normal warm-ups from part 4, built on that first load, with one change: a lift that is not calibrated always gets at least the feeler set, even on a warm muscle. Warm-ups are never rated (Connor, 14 Dec): the first working set is the first signal, and the in-session rule moves the sets after it, with each rep past the top of the range counting as a point up. Part 4 is the only definition of the warm-up sets.
3. **Set-to-set adjustment** (moderate [[8]](#sources)): after a working set, a miss of 2 or more RPE points moves the next set by 4% per point, at most +10% up and −15% down; each rep short of the range counts as one point. A 1-point miss is noise and holds. A first working set that misses the bottom of the range by 3 or more reps, or ends at RPE 10 short of it, drops the next set by the full 15% and counts as a qualifying set for calibration, so the next session starts from it. At most two adjustments per exercise per session; once a set lands within ±1, the load stays, and if both adjustments still leave it over target, the rest of the exercise holds the lighter load.
4. **Optional rep-out** (weak; 12-rep cap moderate [[11]](#sources)[[14]](#sources)): on machines, cables, dumbbell isolation and bodyweight work, the last set may go to failure after the lifter predicts their reps left, capped at 12 reps. Barbell compounds stop at RPE 9, and new lifters do none. This uses the existing `amrap_last` field.
5. **New lifters on barbell compounds** (weak, from novice programs [[24]](#sources)): linear mode adds 5 lb upper body and 10 lb lower body per session while every rep is done at RPE 8 or less, and ends at the first RPE 9 or missed rep, which becomes the calibrated estimate. Linear mode is the one exception to part 5's trust rule: its ratings count at face value, because they only end it, never add load.
6. **Never a 1RM test.** True 1RM testing is reliable and rarely harmful under supervision [[25]](#sources), but Topset cannot supervise.

### 4. Warm-up generator

The rule moves from the app's `WarmUpPlan` into `packages/training` and its Swift port, so the phone, the server and the AI share it. Warm-ups are generated for every prescription with `warmups: auto` when `suggest_warmups` is on. They are logged as warm-up rows, prefilled, and never count toward volume, e1RM or bests. W is the first working load, R its reps, B the bar. The first tier that matches applies:

| Tier                 | When                                                                                                                                   | Sets (% of W × reps)                | Grade                                     |
| -------------------- | -------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------- | ----------------------------------------- |
| None                 | Bodyweight, band, assisted, timed or core; W ≤ B on a barbell; W ≤ 2 steps on dumbbells or a stack; isolation on a muscle already warm | none                                | Moderate [[13]](#sources)[[26]](#sources) |
| Feeler               | Isolation; or a compound with every primary muscle warm and R ≥ 8                                                                      | 55% × 8                             | Moderate–weak                             |
| Hypertrophy compound | Compound, R ≥ 8                                                                                                                        | 50% × 8, 75% × 4                    | Moderate [[13]](#sources)                 |
| Strength compound    | Compound, R ≤ 7                                                                                                                        | bar × 10, 40% × 5, 60% × 4, 80% × 3 | Moderate [[13]](#sources)[[27]](#sources) |
| Heavy                | Strength tier and (W ≥ B + 270, 315 lb on a 45 lb bar, or R ≤ 3)                                                                       | adds 90% × 1                        | Moderate                                  |

Dumbbell and plate-loaded compounds use lighter steps (50/70% and 30/50/70%). Floor lifts (deadlifts and rows from the floor) skip the bar set, and any step under 135 lb becomes one 135 × 5 set. Loads round down to what the gym can load; the last warm-up sits at least one step, 5% and 10 lb under W, and a set that cannot is dropped rather than rounded up. Jumps are at most 45 lb or 25% of W, with one set added between; a set less than a step or 10 lb above the one before is dropped. A muscle is warm once it was the primary muscle of an earlier exercise with a working set that session; then the strength tier shrinks to 70% × 3 and the hypertrophy tier to a feeler. At most 5 warm-up sets, none closer than 4 reps to failure, 45–60 s rest between them and 2–3 min before the first working set. Warm-ups never carry RPE. Fixtures, each derived from the table: squat 225 × 5 is the strength tier (225 is under B + 270, so no heavy set) and gives 45 × 10, 90 × 5, 135 × 4, 180 × 3; bench 135 × 10 is the hypertrophy tier and gives 65 × 8, 100 × 4; deadlift 315 × 3 is the heavy tier on a floor lift and gives 135 × 5 (in place of the 40% set), 185 × 4, 250 × 3, 280 × 1.

### 5. Progression between sessions

Double progression stays the default rule and keeps its name; these rules make it read effort (P1–P3 moderate [[8]](#sources)[[9]](#sources), the rest weak):

- **Add load** when every set reaches the top of the range at or under the target RPE: one step (5 lb on a barbell, the next dumbbell or stack step).
- **Add reps** otherwise, aiming each set at the top.
- **Read effort**, from the median of the last 2–3 exposures: 2 or more points under target adds two steps; 1 under adds one; 1 over holds; 2 or more over, or reps under the range, drops 4% per point.
- **Big steps**: when the next step is more than 10% of the load, reps climb one set at a time to the top of the range plus 2 before the step is taken.
- **Caps**: at most +5% per session once calibrated, +10% before.
- **Trust in ratings**: until an exercise has 4 sessions with a set at RPE 9 or higher, ratings count with ±2 tolerance and load moves on reps alone (linear mode for new lifters, part 3.5, is the exception). Lower-body machines keep one point of extra tolerance. Sets over 15 reps are judged by reps, not RPE.
- **Stall**: no gain in best e1RM over 3 exposures, or the same load × reps at a higher RPE. First, hold and build reps; a second stall in the block drops 5% (10% when 2 or more reps short); a third offers a swap at the next block.
- **Layoff**: no discount for 28 days away, then 1% per week (2% from age 65), at most 20%, with a wider spread so the next session re-calibrates quickly [[16]](#sources).

### 6. Blocks, volume and deloads

These shape programs that Topset builds and are checks on programs a person or an AI builds:

- **Effort ramp** (weak; reconciles published ramps [[17]](#sources) with the cost of staying far from failure [[6]](#sources)): over a default 5-week block, targets climb about one point, from RPE 7 to 8 on barbell compounds, 7 to 9 on other compounds and 8 to 9 on isolation, with RPE 10 only on the last set of isolation and machine work in the final weeks.
- **Rep ranges** (strong for the 5–30 window [[4]](#sources); weak for the bands): barbell compounds 6–10, other compounds 8–12, isolation 10–15, lateral raises, rear delts and calves 12–20.
- **Sets per muscle** (moderate [[1]](#sources)[[3]](#sources)): direct sets count 1 and indirect sets 0.5. Blocks start at 8 (new), 10–12 (intermediate) or 12–14 (advanced) per muscle per week, add at most one set a week when every exercise for that muscle met its target, and stop adding at 20. More than 20 is the lifter's choice, never generated.
- **Per session** (moderate–weak, preprint [[2]](#sources)): at most 10 fractional sets per muscle; sessions per muscle per week = max(2, ceil(weekly sets ÷ 10)).
- **Order and choice** (moderate [[7]](#sources)): the lifter's priority muscle first, otherwise compounds before isolation; prefer exercises that load the muscle at long lengths (seated over lying leg curl, overhead over pushdown triceps work); keep exercises fixed within a block and rotate at most 1–2 accessories per muscle between blocks.
- **Deload** (moderate in direction and timing [[15]](#sources); weak in numbers): after 5 accumulation weeks, one week at half the sets, −10% load and RPE 6 or lower. An early deload is offered, never forced, when 2 or more lifts stall in the same week.
- **Off day**: a slept-badly or sick day changes that dated session only (−5–10% load or one set fewer per exercise), as the MCP instructions already require; a first working set 2 or more points heavier than the estimate predicts offers the same for the sets still to come.

### 7. A program without AI

The first-program step of setup, and New program, offer "Find my program", next to building it yourself and asking your AI. It asks what the lifter wants most, and how many days a week when setup doesn't know, then opens one ready-made program. The six programs are written by hand in `packages/catalog/programs.json`, one version for each number of days, with a reason and ranked swaps on every lift; tests hold each to part 6's sets per muscle. Fitting one to a lifter swaps what their gym or a limit rules out, moves sets until every muscle is back in its range, and cuts the workout to its minutes (working set plus rest). A lifter in their first year starts with First Full Body whatever they want most. Focus and length, one row on the program's page, brings up as many as two muscles and sets a block of 4 to 8 weeks. It starts in one tap or opens in the editor like any other draft. The AI can draft a different one; this one is complete without it. It replaced "Build it for me", which filled a split by rule and left muscles outside their range in 49 of 75 mixes of days, goal and experience.

### 8. What the AI reads and writes

- **A methodology resource**, `topset://methodology`, states the rules above in plain words with their grades, so every AI programs from the same playbook as the app.
- **Instructions** gain three lines: read an exercise's calibration state before proposing loads; never propose a load for an exercise that is still finding its weight, propose reps and RPE and let the app ramp; respect the per-session and weekly set limits that `validate_program` reports.
- **`get_exercise_progress`** returns `calibration` (state, source, e1RM and its range) and the last `because` line. **`get_training_summary`** returns stalls, the weekly set ramp per muscle and whether a deload is due.
- **`validate_program`** flags more than 10 fractional sets per muscle in a session, more than 20 per week, fewer than 4, rep ranges outside 5–30, RPE 10 on barbell compounds, and a missing deload in blocks longer than 6 weeks.
- **The "AI adjusts" rule** keeps its fallback to double progression after 10 quiet days; since the fallback now includes every rule here, a quiet AI costs nothing.

## Research

### Sources

1. [Pelland et al. 2026, The resistance training dose response (Sports Medicine)](https://link.springer.com/article/10.1007/s40279-025-02344-w). Peer-reviewed meta-regression, 67 studies, 2,058 participants. The fitted slopes quoted here are from its preprint ([sportRxiv 460](https://sportrxiv.org/index.php/server/preprint/download/460/967/908)); the journal tables could not be read.
2. [Remmert et al., per-session volume (sportRxiv 537)](https://sportrxiv.org/index.php/server/preprint/download/537/1148/1071). Preprint on the same dataset; no journal version found.
3. [Baz-Valle et al. 2022, Systematic review of weekly volume](https://pmc.ncbi.nlm.nih.gov/articles/PMC8884877). Peer-reviewed.
4. [Schoenfeld et al. 2017, Low- vs high-load training](https://pubmed.ncbi.nlm.nih.gov/28834797/) and [Lopez et al. 2021](https://pubmed.ncbi.nlm.nih.gov/33433148/). Peer-reviewed meta-analyses; abstracts read.
5. [Robinson et al. 2024, Proximity to failure dose response](https://rke.abertay.ac.uk/en/publications/exploring-the-dose-response-relationship-between-estimated-resist/). Peer-reviewed meta-regression; slope sizes not on the page read.
6. [Refalo et al. 2022, Failure vs non-failure](https://pmc.ncbi.nlm.nih.gov/articles/PMC9935748) and [Refalo et al. 2024](https://pubmed.ncbi.nlm.nih.gov/38393985/). Peer-reviewed meta-analysis and trial.
7. [Maeo et al. 2021, Seated vs lying leg curl](https://pmc.ncbi.nlm.nih.gov/articles/PMC7969179), [Kassiano et al. 2022, Exercise variation](https://pubmed.ncbi.nlm.nih.gov/35438660/), [Exercise order meta-analysis 2021](https://lida.sport-iat.de/ta/Record/4059795?lng=en). Peer-reviewed.
8. [Helms et al. 2018, RPE vs percentage loading](https://pmc.ncbi.nlm.nih.gov/articles/PMC5877330). Peer-reviewed trial; source of the 2% per half point adjustment and week-1 RPE 5–7.
9. [Plotkin et al. 2022, Load vs repetition progression](https://pmc.ncbi.nlm.nih.gov/articles/PMC9528903), [Grgic et al. 2017, Periodization](https://pmc.ncbi.nlm.nih.gov/articles/PMC5571788), [Hickmott et al. 2022, Autoregulation](https://pmc.ncbi.nlm.nih.gov/articles/PMC8762534). Peer-reviewed.
10. [Tuchscherer RPE chart, explained](https://fitnessvolt.com/rpe-training/guides/tuchscherer-chart-explained). Secondary.
11. [Halperin et al. 2022, Accuracy of reps-in-reserve predictions](https://sportrxiv.org/index.php/server/preprint/view/67). Meta-analysis, read as preprint.
12. [Steele et al. 2017, Effort estimation in trained and untrained lifters](https://peerj.com/articles/4105). Peer-reviewed.
13. [Ribeiro et al. 2020, Warm-up and resistance performance](https://pmc.ncbi.nlm.nih.gov/articles/PMC7558980), [Fradkin et al. 2010 (PEDro record)](https://search.pedro.org.au/search-results/record-detail/24982), [Enes et al. 2025 (sportRxiv 559)](https://sportrxiv.org/index.php/server/preprint/view/559). Peer-reviewed and preprint.
14. [Reynolds et al. 2006, Prediction of 1RM](https://www.unm.edu/~rrobergs/478RMStrengthPrediction.pdf) and [Marzagao et al. 2026, e1RM equations on 303,494 sets (arXiv)](https://arxiv.org/pdf/2603.17495). Peer-reviewed and industry preprint.
15. [Bell et al. 2023, Deload Delphi consensus](https://pmc.ncbi.nlm.nih.gov/articles/PMC10511399/), [Rogerson et al. 2024, Deload practices](https://pmc.ncbi.nlm.nih.gov/articles/PMC10948666), [Coleman et al. 2024, Deload trial](https://pmc.ncbi.nlm.nih.gov/articles/PMC10809978/). Peer-reviewed.
16. [Detraining review summarising Bosquet 2013](https://www.strongerbyscience.com/detraining/). Secondary.
17. [RP Hypertrophy app, progressions](https://help.rpstrength.com/hc/en-us/articles/43864744488599-Hypertrophy-App-Progressions) and [Progressing for hypertrophy](https://rpstrength.com/blogs/articles/progressing-for-hypertrophy). Official docs and vendor article.
18. [MacroFactor, Smart progressions](https://help.macrofactorapp.com/en/articles/305-understanding-and-using-smart-progressions) and [What weight to start with](https://help.macrofactorapp.com/en/articles/377-how-do-i-know-what-weight-to-start-with). Official docs.
19. [Fitbod, How the algorithm works](https://fitbod.me/blog/fitbod-algorithm/). Vendor article.
20. [Alpha Progression guide](https://alphaprogression.com/en/blog/alpha-progression-guide). Vendor article.
21. [Strength Level standards](https://strengthlevel.com/strength-standards/male/lb). Crowd-sourced, self-reported best lifts.
22. [Cotterman et al. 2005, Smith machine vs free weights](https://read.qxmd.com/read/15705030/comparison-of-muscle-force-production-using-the-smith-machine-and-free-weights-for-bench-press-and-squat-exercises). Peer-reviewed; abstract read.
23. [Wiedenmann et al. 2026, Learning to rate reps in reserve](https://pmc.ncbi.nlm.nih.gov/articles/PMC13499321/). Peer-reviewed trial, n = 26.
24. [StrongLifts 5×5 program](https://stronglifts.com/stronglifts-5x5/workout-program/) and [GZCLP](https://liftosaur.com/programs/gzclp). Program documentation.
25. [Grgic et al. 2020, 1RM test reliability and safety](https://link.springer.com/article/10.1186/s40798-020-00260-z). Peer-reviewed review.
26. [Fitbod, Warm-up sets](https://help.fitbod.me/hc/en-us/articles/360006337634-Warm-Up-Sets) and [Hevy, Warm-up sets](https://www.hevyapp.com/warm-up-sets/). Official docs.
27. [StrongLifts warm-up](https://support.stronglifts.com/article/87-warmup) and [MacroFactor, Configuring warm-ups](https://help.macrofactorapp.com/en/articles/304-configuring-warm-ups). Official docs.

PubMed pages were often blocked during research, so several findings were read from abstracts, PMC copies or secondary summaries, as marked above. No vendor publishes its progression formula; their behaviour is taken from their documentation.

### What we learned

1. Growth rises with weekly sets along a square-root curve: about 4 fractional sets per muscle is the minimum effective dose, returns are still detectable near 30, and each extra set is worth about half as much at 25 sets as at 5 [[1]](#sources). 12–20 sets is the efficient range [[3]](#sources). Counting indirect sets as half fits the data best [[1]](#sources).
2. With volume equal, frequency hardly changes growth [[1]](#sources); its job is to keep each session under the point, about 11 fractional sets, where another set stops adding detectable growth [[2]](#sources).
3. Any load from about 30–85% of 1RM grows muscle similarly when sets end near failure [[4]](#sources). Closer to failure grows more [[5]](#sources), but stopping 1–2 reps short gives almost the same growth for less fatigue [[6]](#sources).
4. RPE-based and percentage loading, adding load and adding reps, and linear and undulating periodization all grow muscle equally [[8]](#sources)[[9]](#sources). The progression model is a usability choice; double progression is the easiest to read.
5. Lifters underestimate reps left by about 1 rep on average and by 4–5 in their first weeks [[11]](#sources)[[12]](#sources); the error halves within about 6 sessions of near-failure practice without feedback [[23]](#sources). Ratings are worse above 12 reps and on lower-body machines.
6. One near-failure set estimates e1RM to about ±9–10%, and 1RM equations are reliable only up to about 10 reps [[14]](#sources). Two or three such sets bring the estimate within about one load step.
7. Warm-ups help through one heavy set near 80% of the working load [[13]](#sources); before sets of about 10 reps they make little difference, so later exercises need one feeler or none. Apps converge on a 40/60/80% ramp with falling reps and skip bodyweight and core work [[26]](#sources)[[27]](#sources).
8. Deloads happen every 5–6 weeks in practice, cut sets more than load, and belong at the end of a block [[15]](#sources). Strength is preserved for about four weeks off [[16]](#sources).
9. The leading apps split on cold start: no recommendation until logged [[17]](#sources)[[18]](#sources)[[20]](#sources), a population prior [[19]](#sources), or a test week. None publishes its formula.
10. **Where this RFC goes further than its sources:** the calibration state, its spreads, the ratio shading, the sibling propagation, the RPE ramp and the stall thresholds are engineering choices built from the findings above, not tested rules. Peer-reviewed data on lift ratios exist only for the Smith machine [[22]](#sources); the others are crowd data [[21]](#sources), shaded down because those users log their best lifts.

## Alternatives considered

**Give no load until an exercise is logged.** This is the honest choice of three leading apps [[17]](#sources)[[18]](#sources)[[20]](#sources) and needs no tables. It loses because it hands the hardest decision to the person least able to make it: a new lifter misjudges effort by 4–5 reps [[12]](#sources). The proposal keeps its honesty by showing "Finding your weight" and letting the ramp, not the guess, set the working load.

**A test week of rep-max sets.** Testing measures directly and suits experienced lifters [[25]](#sources). It loses as a default because a week of maximal sets is a week without normal training for a new lifter, and unsupervised barbell failure is a risk Topset cannot manage. The capped rep-out on safe exercises keeps most of the information.

**Population priors from other lifters' data.** A model trained on many lifters gives better first guesses [[19]](#sources). Topset has no such dataset, and building one means pooling lifters' data on the server, which the privacy and no-AI principles rule out. Crowd standards shaded down cover the same ground.

**Let the lifter's AI do all of it.** An AI can read the history and propose loads every week. It loses because Topset must work fully without AI, and even with one the weekly cadence is too slow for set-to-set adjustment. The AI gets the methodology resource and adds judgement where it helps.

**Change nothing.** Double progression already produces growth [[9]](#sources). It loses on the first sessions, on small lifts with big steps, and on warm-ups, which are exactly where lifters notice whether the app understands them.

## Tradeoffs and risks

- **More rules to keep in step.** Every rule lives twice, in TypeScript and in Swift, held together by shared fixtures. The calibration replay adds work to logging a set; it is incremental (one weighted update per qualifying set) and has a budget in the perf tests.
- **Weak numbers.** Many constants are conventions. They are named, tested and graded so they can be tuned once Topset's own logs show how often first sets land within ±1 RPE (goal 2). If that rate stays under 70% after the first months, the spreads and ratios are revisited first.
- **Ratings stay noisy.** The rules act only on 2-point misses and on medians, so a lifter who rates loosely gets slower but safe progress, never a jump.
- **Prompts in the workout.** Warm-ups never ask for RPE. A lift finding its weight reads the same RPE the working sets already ask for, so it adds no tap. The cost: an easy first load only rises after the first working set, so a lift that starts far too light can take a session longer to find its weight.
- **Revisit** when the journal tables of the volume meta-regression, a journal version of the per-session preprint, or peer-reviewed lift-ratio data become available.
