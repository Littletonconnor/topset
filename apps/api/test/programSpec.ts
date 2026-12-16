// A small sound program for tests that validate or propose one.
export const PROGRAM_SPEC = {
  name: "Full Body 3x",
  goal: "strength",
  weeks: 6,
  days: [
    {
      name: "Day A",
      weekday: "mon",
      prescriptions: [
        { exercise_id: "back-squat", sets: 3, reps: { min: 5, max: 5 }, target: { kind: "load", load_lb: 275 } },
        { exercise_id: "barbell-bench-press", sets: 3, reps: { min: 5, max: 5 }, target: { kind: "rpe" } },
      ],
    },
  ],
};

/**
 * A four-day upper/lower week that reaches every group's weekly range, for
 * tests that propose a new hypertrophy program.
 */
export const UPPER_LOWER_DAYS = [
  {
    name: "Upper A",
    weekday: "mon",
    prescriptions: [
      { exercise_id: "barbell-bench-press", sets: 4, reps: { min: 6, max: 10 }, target: { kind: "rpe" } },
      { exercise_id: "chest-supported-dumbbell-row", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "seated-dumbbell-shoulder-press", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "hammer-curl", sets: 2, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "triceps-rope-pushdown", sets: 2, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "face-pull", sets: 3, reps: { min: 12, max: 20 }, target: { kind: "rpe" } },
    ],
  },
  {
    name: "Lower A",
    weekday: "tue",
    prescriptions: [
      { exercise_id: "back-squat", sets: 3, reps: { min: 6, max: 10 }, target: { kind: "rpe" } },
      { exercise_id: "romanian-deadlift", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "leg-extension", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "seated-leg-curl", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "seated-calf-raise", sets: 4, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
    ],
  },
  {
    name: "Upper B",
    weekday: "thu",
    prescriptions: [
      { exercise_id: "dumbbell-bench-press", sets: 4, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "cable-fly", sets: 3, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
      { exercise_id: "lat-pulldown", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "dumbbell-lateral-raise", sets: 3, reps: { min: 12, max: 15 }, target: { kind: "rpe" } },
      { exercise_id: "seated-cable-row", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "dumbbell-curl", sets: 2, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
    ],
  },
  {
    name: "Lower B",
    weekday: "fri",
    prescriptions: [
      { exercise_id: "deadlift", sets: 3, reps: { min: 5, max: 8 }, target: { kind: "rpe" } },
      { exercise_id: "leg-press", sets: 3, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
      { exercise_id: "bulgarian-split-squat", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "seated-leg-curl", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
      { exercise_id: "standing-calf-raise", sets: 3, reps: { min: 10, max: 15 }, target: { kind: "rpe" } },
    ],
  },
];
