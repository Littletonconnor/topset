// Three programs as coaches write them, read into Topset the way a lifter's AI
// reads the pasted text or photo. Each keeps the words it came from.

const rpe = { kind: "rpe" };
const reps = (min: number, max = min) => ({ min, max });

/**
 * A pasted percent block:
 *
 *   4 WEEK SQUAT/BENCH, maxes 405 / 275
 *   Mon Squat 5x5 @70 / 5x4 @75 / 5x3 @80 / 3x5 @60
 *       Paused bench 4x4 @72.5 / 75 / 77.5 / 60
 *   Thu Bench 5x5 @70 / 5x4 @75 / 5x3+ @80 / 3x5 @60
 *       RDL 3x8 RPE 7, 7, 8, 6
 */
export const PERCENT_BLOCK = {
  name: "Squat and Bench, 4 Weeks",
  goal: "strength",
  weeks: 4,
  days: [
    {
      name: "Squat",
      weekday: "mon",
      prescriptions: [
        {
          exercise_id: "back-squat",
          sets: 5,
          reps: reps(5),
          target: { kind: "pct_e1rm", pct: 70, max_lb: 405 },
          by_week: [
            { week: 2, reps: reps(4), pct: 75 },
            { week: 3, reps: reps(3), pct: 80 },
            { week: 4, sets: 3, pct: 60 },
          ],
        },
        {
          exercise_id: "barbell-bench-press",
          sets: 4,
          reps: reps(4),
          target: { kind: "pct_e1rm", pct: 72.5, max_lb: 275 },
          note: "Pause each rep on the chest.",
          by_week: [
            { week: 2, pct: 75 },
            { week: 3, pct: 77.5 },
            { week: 4, pct: 60 },
          ],
        },
      ],
    },
    {
      name: "Bench",
      weekday: "thu",
      prescriptions: [
        {
          exercise_id: "barbell-bench-press",
          sets: 5,
          reps: reps(5),
          target: { kind: "pct_e1rm", pct: 70, max_lb: 275 },
          by_week: [
            { week: 2, reps: reps(4), pct: 75 },
            { week: 3, reps: reps(3), pct: 80, amrap_last: true },
            { week: 4, sets: 3, pct: 60 },
          ],
        },
        {
          exercise_id: "romanian-deadlift",
          sets: 3,
          reps: reps(8),
          target: rpe,
          rpe: reps(7),
          by_week: [
            { week: 3, rpe: reps(8) },
            { week: 4, rpe: reps(6) },
          ],
        },
      ],
    },
  ],
};

/**
 * A photo of a whiteboard, three days a week with little arm and calf work:
 *
 *   A: Bench 3x6-8 (2 RIR), Chest supp row 3x8-10 (1-2 RIR), Lat raises 2x15
 *   B: Hack squat 3x8-10 (2 RIR), Lying leg curl 3x10-12, 20 min bike
 */
export const WHITEBOARD_SPLIT = {
  name: "Coach Split",
  goal: "muscle",
  weeks: 6,
  schedule: "any_days",
  days: [
    {
      name: "A",
      weekday: null,
      prescriptions: [
        { exercise_id: "barbell-bench-press", sets: 3, reps: reps(6, 8), target: rpe, rpe: reps(8) },
        { exercise_id: "chest-supported-dumbbell-row", sets: 3, reps: reps(8, 10), target: rpe, rpe: reps(8, 9) },
        { exercise_id: "dumbbell-lateral-raise", sets: 2, reps: reps(15), target: rpe },
      ],
    },
    {
      name: "B",
      weekday: null,
      prescriptions: [
        { exercise_id: "hack-squat", sets: 3, reps: reps(8, 10), target: rpe, rpe: reps(8) },
        { exercise_id: "lying-leg-curl", sets: 3, reps: reps(10, 12), target: rpe },
      ],
    },
  ],
};

/** The lifts of a full coach's sheet, in the coach's own shorthand. */
export const SHEET_NAMES = [
  "Squat",
  "RDL",
  "DB RDL",
  "BSS",
  "Leg ext",
  "Seated leg curl",
  "Bench",
  "Incline DB press",
  "CGBP",
  "OHP",
  "Lat pulldown",
  "Chest supported row",
  "Pull ups",
  "Face pulls",
  "Hammer curls",
  "Skullcrushers",
  "Rope pushdown",
  "Standing calf raise",
];
