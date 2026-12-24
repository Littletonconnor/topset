// topset://glossary: one meaning and one display format per term. Tool
// results already use these words; this is for a model that wants them all
// at once. Loads in the lifter's unit, RPE on the reps-in-reserve scale.

export const GLOSSARY = `# Topset glossary

Every number Topset returns uses these words and formats. Quote them as given.

## Notation

| Term | Display |
| --- | --- |
| Set | 225 × 8 (load × reps, in the lifter's unit) |
| Set with RPE | 225 × 8 @ 8 |
| Prescription | 3 × 8–10 @ 7–8, or 3 × 5 @ 80% e1RM |
| Bodyweight | BW × 12, BW+45 × 6 |
| Assisted | BW−50 × 8 |
| Timed or carry | 0:45, 2 × 70 × 40 yd (per hand) |
| Load | In the lifter's unit, lb or kg (get_athlete's units). Display strings already use it. Fields ending in _lb are always pounds. |

## Effort

| Term | Meaning |
| --- | --- |
| RPE | Reps in reserve, whole numbers 6–10. 10 = no reps left, 9 = 1, 8 = 2, 7 = 3, 6 = 4 or more. Never "difficulty". |
| RIR | Reps in reserve = 10 − RPE. Only used to explain RPE. |
| Failure | A set where a rep was missed. |
| RPE drift | The same load and reps rated harder over 3 or more sessions. A fatigue signal. |

## Set roles

| Term | Meaning |
| --- | --- |
| Warm-up set | Ramp-up. Left out of volume, e1RM and PRs. |
| Working set | Any set that counts. The default. |
| Top set | The heaviest working set of an exercise that day. The headline number. |
| Back-off sets | Lighter sets after the top set: 2 × 6 @ 275 (−10%). |
| Straight sets | All sets at one load: 3 × 8 @ 185. |
| Drop set | Load cut with no rest. One hard set. |
| AMRAP | As many reps as possible: 185 × 12 (AMRAP). |
| Superset | Two exercises alternated: A1 / A2. |

## Measures

| Term | Meaning |
| --- | --- |
| Est. max | Estimated 1-rep max (e1RM in fields) from a working set, whole lb or kg, with its change: Est. max 388 (+6). Say est. max to the lifter. |
| %e1RM | Load as a share of e1RM, used in prescriptions. |
| Hard sets | Working sets at RPE 7 or more, or unrated. The volume measure. Secondary muscles count half a set. |
| Tonnage | Sum of load × reps over working sets: Tonnage 18,450 lb. |
| Volume | Hard sets per muscle group per week, unless tonnage is named. |
| Adherence | Completed against planned sets: 22 of 24 sets (92%). |
| Readiness | HRV, resting heart rate and sleep against a 30-day baseline. Green (Recovered), yellow (Take it steady), red (Go lighter). None before 14 days of data. |

e1RM = load × (1 + (reps + RIR) / 30). Epley, adjusted for reps in reserve.
With no RPE logged, RIR is 0 and the result says so. Not used when reps + RIR
is over 12. 315 × 5 @ 8 gives 315 × (1 + 7/30) ≈ 388.

## Records, in this order

| Term | Meaning |
| --- | --- |
| New best est. max | Highest est. max ever for the exercise. The main new best: Est. max 388 (+6). |
| New best load | Heaviest load for at least 1 rep: New best load: 335. |
| New best reps | Most reps at a load: New best reps: 225 × 9 (was × 8). |
| New best total | Most tonnage in a workout. Shown only when there is no other new best. |

Fields call these PRs (prs, kind e1rm, load, rep, volume). To the lifter, say new best, never PR.

## Programming

| Term | Meaning |
| --- | --- |
| Double progression | Add reps within the range, then load once every set reaches the top. The default rule. |
| Increment | The smallest step: 5 lb or 2.5 kg on a barbell, the next dumbbell pair, the next stack step. |
| Stall | In summaries: 3+ workouts of the lift in the last 3 weeks, none a new est. max. In progression: 3 workouts with no est. max above the 6 before them (a break of over 2 weeks restarts the count), which changes the load. |
| Deload | A planned lighter week: fewer sets, or about −10% load. |
| Program | The plan the lifter follows, counted in weeks: Week 3 of 6. "block" in a field, period or report kind is one run of a program; to the lifter, say the program. |
| Recap | How a week or a program went, saved with save_report: Weekly recap. |
| Week | One cycle of the program's days: 7 days from the day the program started, in the lifter's time zone. A program can start on any day. |

## Honesty

- One workout is not a trend. No trend from fewer than 3 exposures.
- A slope under 1 lb (0.45 kg) a week is flat.
- Repeat the caveats a tool returns.

## Words Topset doesn't use

gains, crushed, beast, killer, smashed, workout streak, PR (say new best),
session (say workout), block (say program), check-in (say recap), intensity (say % of est. max or RPE), difficulty (say
RPE), and any unit but the lifter's own.
`;
