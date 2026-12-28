// LifterGoal: a target the lifter sets for themselves, such as a 315 lb
// deadlift or a bodyweight, drawn by Home's Goal widget, or a set to hit on a
// main lift by a block's end, read by each weekly check-in. The lifter creates it
// in the app, or by tapping Track this goal on a Milestone insight; an AI
// never writes one. Topset marks it reached from the log.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ExerciseID, LifterGoalID, ProgramID } from "./ids.ts";
import { Instant, Lb, LocalDate } from "./primitives.ts";

/** An estimated max on one lift. */
export const E1rmGoal = z.object({ kind: z.literal("e1rm"), exercise_id: ExerciseID, load_lb: Lb });
export const BodyweightGoal = z.object({ kind: z.literal("bodyweight"), load_lb: Lb });
/**
 * A set to hit on one lift by the end of a program's block, such as 260 × 5,
 * its reps all out. Topset suggests it from the lift's pace; `by` is the
 * block's last day.
 */
export const LiftSetGoal = z.object({
  kind: z.literal("lift_set"),
  exercise_id: ExerciseID,
  load_lb: Lb,
  reps: z.number().int().min(1).max(30),
  program_id: ProgramID,
});
export const GoalTarget = z.discriminatedUnion("kind", [E1rmGoal, BodyweightGoal, LiftSetGoal]);
/** A goal an AI's milestone can offer to track: never a block's goal, which belongs to its program. */
export const TrackableGoal = z.discriminatedUnion("kind", [E1rmGoal, BodyweightGoal]);

export const LifterGoal = z.object({
  id: LifterGoalID,
  ...rowMeta,
  target: GoalTarget,
  /** The lifter's own date, or null for "no date". */
  by: LocalDate.nullable(),
  status: z.enum(["active", "reached", "removed"]),
  /** When Topset saw the log reach the target. */
  reached_at: Instant.nullable(),
});

/** A goal as the phone sends it: its own id, so a retry stores it once. */
export const LifterGoalSpec = LifterGoal.pick({ id: true, target: true, by: true, status: true, reached_at: true });

export const LifterGoalList = z.object({ goals: z.array(LifterGoal) });

/** Goals as an AI reads them, with the ones the lifter removed left out. */
export const GoalLines = z
  .array(
    z.object({
      id: LifterGoalID,
      target: GoalTarget,
      by: LocalDate.nullable(),
      status: z.enum(["active", "reached"]),
      display: z.string(),
    }),
  )
  .describe("What the lifter is aiming for, such as Back Squat 260 × 5. Say how close each lift is.");

export type GoalTarget = z.infer<typeof GoalTarget>;
export type LifterGoal = z.infer<typeof LifterGoal>;
export type LifterGoalSpec = z.infer<typeof LifterGoalSpec>;
