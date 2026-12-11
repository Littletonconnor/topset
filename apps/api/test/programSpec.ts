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
