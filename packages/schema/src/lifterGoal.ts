// LifterGoal: a target the lifter sets for themselves, such as a 315 lb
// deadlift or a bodyweight, drawn by Home's Goal widget. The lifter creates it
// in the app, or by tapping Track this goal on a Milestone insight; an AI
// never writes one. Topset marks it reached from the log.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ExerciseID, LifterGoalID } from "./ids.ts";
import { Instant, Lb, LocalDate } from "./primitives.ts";

/** An estimated max on one lift. */
export const E1rmGoal = z.object({ kind: z.literal("e1rm"), exercise_id: ExerciseID, load_lb: Lb });
export const BodyweightGoal = z.object({ kind: z.literal("bodyweight"), load_lb: Lb });
export const GoalTarget = z.discriminatedUnion("kind", [E1rmGoal, BodyweightGoal]);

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

export type GoalTarget = z.infer<typeof GoalTarget>;
export type LifterGoal = z.infer<typeof LifterGoal>;
export type LifterGoalSpec = z.infer<typeof LifterGoalSpec>;
