// Ready-made programs: written lift by lift for each number of training days, with a reason on every lift.
import { z } from "zod";

const Lift = z.strictObject({
  /** A catalog exercise id. */
  exercise: z.string().min(1),
  sets: z.int().min(2).max(5),
  reps: z.strictObject({ min: z.int().min(1), max: z.int().max(30) }).refine((reps) => reps.min < reps.max),
  /** Seconds between sets. */
  rest: z.int().min(60).max(240),
});

const Day = z.strictObject({ name: z.string().min(1).max(24), lifts: z.array(Lift).min(3).max(8) });

/** A reason in the lifter's words. */
const Reason = z.strictObject({ title: z.string().min(1).max(40), text: z.string().min(1).max(100) });

const Version = z.strictObject({
  days: z.array(Day).min(2).max(6),
  /** What this many days leaves for later, when a muscle has no lift of its own. */
  later: Reason.optional(),
});

const Program = z.strictObject({
  id: z.string().regex(/^[a-z]+(?:-[a-z]+)*$/),
  name: z.string().min(1).max(28),
  goal: z.enum(["strength", "muscle", "general"]),
  summary: z.string().min(1).max(140),
  /** Why it is built this way, shown before the lifter starts it. */
  reasons: z.array(Reason).length(2),
  /** One for each number of days it is written for, fewest first. */
  versions: z.array(Version).min(1),
});

/** packages/catalog/programs.json. */
export const ReadyPrograms = z.strictObject({
  programs: z.array(Program),
  /** By exercise id: why a program has it, and what to do instead, best first. */
  lifts: z.record(z.string(), z.strictObject({ why: z.string().min(1).max(100), swaps: z.array(z.string()) })),
});
