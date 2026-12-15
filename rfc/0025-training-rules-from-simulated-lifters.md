# RFC 0025: Calibration past 12 reps, floor pulls on blocks, recent stalls and big kit steps

Status: Accepted (2026-12-15).

## Summary

The training rules of [RFC 0023](0023-training-methodology.md) should find every lift's weight, keep it climbing and never leave a lifter on a load that is wrong for them. Four of its rules fall short for whole groups of lifters: a lift trained above 12 reps, or rated RPE 6 every time, never leaves "Finding its weight"; a lifter who cannot pull 135 lb from the floor is still asked for 135; one good day, or the strength an injury took, keeps a lift marked as stalled for months; and on coarse kit, such as 5 lb dumbbell steps, a 5% drop rounds to half the load and the lift cycles between two dumbbells.

This RFC amends those four rules. Calibration reads sets of up to 20 reps and sets rated RPE 6 or lower, as noisier readings. A floor pull under plate height is asked for at the load that fits, with the bar raised on blocks or stacked plates. A stall measures each run of 3 sessions against the 6 before it, back to the last break of more than 2 weeks. A drop that rounds past 20% and past twice its share holds the load instead, and reps do the work. Everything else in RFC 0023 stands.

## Problem

RFC 0023 turned the first sessions of every lift into measurement and added stall and drop rules. Its thresholds were engineering choices, not tested rules [[5]](#sources). The repository's simulated-lifter check (`packages/training/test/simulation.test.ts`) runs those rules through a year of training for lifters of every kind, and four of them misbehave for lifters the app must serve.

### Calibration ignores the sets some lifts are trained with

RFC 0023 excludes sets above 12 reps and sets rated under RPE 7 from the e1RM estimate, because both the 1RM equations and effort ratings lose accuracy there [[3]](#sources)[[4]](#sources). Growth happens in almost any range from 5 to 30 reps [[2]](#sources), so leg press at 10–15 and lateral raises at 12–15 are ordinary prescriptions. Their sets above 12 reps never count, and neither does any set from a lifter who rates every set RPE 6. Those lifts stay "Finding its weight" all year, and their loads keep moving inside the workout. Less accurate is not uninformative: rating errors grow with reps and with distance from failure, but they stay within a few reps [[4]](#sources), which a wider noise term can carry.

### A weak lifter's first deadlift asks for 135

The floor for a lift pulled from the floor is 135 lb, the bar with two full-size plates, because that sets the bar at the right height. A lifter who cannot pull 135 for the bottom of the range is asked for it anyway and falls short for the first workouts. Coaches solve the height without the weight: the bar goes on blocks, stacked plates or a low rack, so it starts where a full plate would put it, and the lifter moves to full plates once they can [[6]](#sources).

### One old best keeps a lift stalled

A stall is a run of 3 sessions with no e1RM above every session before it, back to the last break of more than 4 weeks. One noisy session, or the strength an injury of 3 weeks took, sets a best the lift cannot reach for months, so the reason says "No e1RM gain in 30 sessions" about a lift that is climbing again. Effort ratings carry errors of 2 reps or more [[4]](#sources), and each one moves the e1RM by several percent, so a best kept forever is mostly the luckiest rating. Strength is largely kept through a few weeks off and comes back quickly [[7]](#sources), so the sessions after a break are a comeback to measure on their own, not a stall against the peak before it.

### Coarse kit turns a small drop into half the load

Drops are a share of the load rounded down: 5% after a stall, 4% a point of effort, 15% inside a session. On 10 lb dumbbells with 5 lb steps, every one of them rounds to 5 lb. The lifter then earns the 10 back, misses, and drops again. Adding reps at the same load grows muscle as well as adding load does [[8]](#sources), so the honest move at a big step is to hold and build reps.

## Goals

1. Every lift trained at 1–20 reps with ratings leaves "Finding its weight" once it has 10 rated sessions. Measured by the simulation's "never calibrates" check.
2. No first suggestion for a floor pull is heavier than the lifter can lift for the bottom of the range. Measured by the simulation's "first guess" check.
3. No stall reason counts sessions from before the lift's last break of more than 2 weeks. Measured by the simulation's "stall count" check, which must never fail.
4. No drop rounds to a big kit step. Measured by shared fixtures in TypeScript and Swift.

## Proposal

1. **Calibration reads 1–20 reps and every rating.** A working set of 1 to 20 reps qualifies. Its noise is the RFC 0023 noise, doubled from 11 reps and tripled past 15. A set rated RPE 6 or lower reads as 4 reps left, the least the rating means, with the doubled noise of an unrated set. Unrated sets already read as taken to failure, the least they can mean, so both open-ended cases lean light, which errs toward a lighter suggestion.
2. **Floor pulls under plate height go on blocks.** Plate height is the bar and two of the largest full-size plates up to 45 lb: 135 lb, or 60 kg with 20 kg plates. The first guess for a floor pull with nothing behind it stays plate height, but the load it asks for may go down to the empty bar. A working load under plate height warms up like any barbell lift, and the lift's Why this weight (in its ⋯ menu) says to set the bar on blocks or stacked plates so it starts at mid-shin. At or above plate height nothing changes.
3. **A stall is measured against recent sessions.** Each run of 3 sessions is compared with the best of the 6 sessions before it, and only sessions since the last break of more than 2 weeks count. A flat plateau still chains stalls; an old peak or an injury does not.
4. **Big kit steps hold.** A drop that rounds down past 20% of the load and past twice its share holds the load instead. This covers the stall drop, drops after repeated misses, drops for effort, a lighter set inside a session, the first load back after weeks away and the lighter-day offer. More help on an assisted lift and deload weeks are unchanged.

Each rule lives in TypeScript and Swift and is held together by the shared fixtures, as RFC 0023 requires. The simulation checks in Goals keep them from regressing.

## Research

### Sources

1. [RFC 0023, Training methodology, calibration and warm-ups](0023-training-methodology.md). The rules amended here and their sources.
2. [Schoenfeld et al. 2017, Low- vs high-load training](https://pubmed.ncbi.nlm.nih.gov/28834797/). Peer-reviewed meta-analysis; abstract read.
3. [Reynolds et al. 2006, Prediction of 1RM](https://www.unm.edu/~rrobergs/478RMStrengthPrediction.pdf) and [Marzagao et al. 2026, e1RM equations on 303,494 sets (arXiv)](https://arxiv.org/pdf/2603.17495). Peer-reviewed and industry preprint.
4. [Zourdos et al. 2019, Proximity to failure and total repetitions influence RIR accuracy](https://read.qxmd.com/read/30747900/proximity-to-failure-and-total-repetitions-performed-in-a-set-influences-accuracy-of-intraset-repetitions-in-reserve-based-rating-of-perceived-exertion) and [Halperin et al. 2022, Accuracy of reps-in-reserve predictions](https://sportrxiv.org/index.php/server/preprint/view/67). Peer-reviewed (abstract read) and preprint meta-analysis.
5. [Hickmott et al. 2022, Autoregulation](https://pmc.ncbi.nlm.nih.gov/articles/PMC8762534). Peer-reviewed review.
6. [StrengthLog, Beginner deadlift program](https://www.strengthlog.com/beginner-deadlift-program/). Industry guide.
7. [Detraining review summarising Bosquet 2013](https://www.strongerbyscience.com/detraining/). Secondary; the meta-analysis itself was not read.
8. [Plotkin et al. 2022, Load vs repetition progression](https://pmc.ncbi.nlm.nih.gov/articles/PMC9528903). Peer-reviewed trial.

### What we learned

1. Muscle grows across a wide rep range when sets end near failure, so sets above 12 reps are ordinary training, not outliers [[2]](#sources).
2. 1RM equations drift above about 10 reps [[3]](#sources), and effort ratings are less accurate further from failure and in longer sets: about 2 reps off at RPE 9, 3.7 at RPE 7 and 5 at RPE 5 in one squat study [[4]](#sources). Both argue for wider noise, not for discarding the set.
3. Raising the bar on blocks or stacked plates gives a lifter the floor pull's starting height at a lighter load, until full-size plates fit [[6]](#sources).
4. Strength is largely kept through a few weeks away and returns quickly [[7]](#sources), so what a returning lift needs measured is its climb back, not its distance from an old peak.
5. Adding reps grows muscle as well as adding load [[8]](#sources), so holding a load and building reps is a sound answer when the next load down is too far.
6. **Where this RFC goes further than its sources:** the 20-rep cap, the noise multipliers, the 6-session window, the 2-week break and the 20% rounding limit are engineering choices, like RFC 0023's [[1]](#sources)[[5]](#sources).

## Alternatives considered

**Keep the 12-rep cap.** It keeps the estimate on the sets the equations fit best [[3]](#sources). It loses because high-rep lifts never leave "Finding its weight", so their loads keep moving mid-workout for the whole year.

**Count RPE 6 sets only when they raise the estimate.** Reading them as a lower bound is more faithful to "4 or more left". It loses because an estimate that starts above them never moves, and the lift stays unsure for the same lifters this RFC is for.

**Swap the deadlift for a lighter hinge until 135 fits.** A dumbbell Romanian deadlift needs no height. It loses because it changes the lifter's program and splits the lift's history across two exercises; blocks keep both.

**Reset stall counting at every deload.** Counting per block matches "a second stall in the block". It loses because a lift trained 1–2 times a week has about 7 sessions a block, too few for the second stall to ever drop the load.

**Drop anyway at a big step.** It loses because the lifter misses at the heavier dumbbell, earns it back and drops again, which reads as the app not knowing the lift.

## Tradeoffs and risks

- **Leaner estimates for loose raters.** RPE 6 and unrated sets read light, so a lifter who rates every set 6 gets a slightly low e1RM. Progression still adds load at the top of the range, so the cost is a slower first block, never a load that is too heavy.
- **Holding at a big step can stall a small lift.** A lifter who keeps missing on 10 lb dumbbells holds there; the stall rule then offers a swap, such as a cable variation with finer steps.
- **Blocks need setup.** Why this weight explains it, but a lifter who skips it pulls a light bar from too low. The line shows only while the load is under plate height.
- **Revisit** if Topset's own logs show estimates from 13–20 rep sets or RPE 6 sets drifting more than a load step from later near-failure sets.
