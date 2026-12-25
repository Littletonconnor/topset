// Ready-made programs: written lift by lift for each number of training days, with a reason on every lift.
import { z } from "zod";

const Lift = z
  .strictObject({
    /** A catalog exercise id. */
    exercise: z.string().min(1),
    sets: z.int().min(2).max(5),
    reps: z.strictObject({ min: z.int().min(1), max: z.int().max(30) }),
    /** Seconds between sets, only where short rests keep a workout to 30 minutes; elsewhere the lifter's setting. */
    rest: z.int().min(60).max(240).optional(),
    /** Of the lifter's max, in the heaviest week; left out for a lift done by reps and effort. */
    percent: z.int().min(60).max(95).optional(),
  })
  // A percent names one weight for one number of reps; every other lift has a range to climb.
  .refine(({ reps, percent }) => (percent === undefined ? reps.min < reps.max : reps.min === reps.max));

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
  /** General trains every muscle on fewer sets, for a short week or short workouts. */
  goal: z.enum(["strength", "muscle", "general"]),
  /** Where the library lists it. */
  shelf: z.enum(["all_over", "stronger", "one_area", "sport", "short", "at_home"]),
  /** The exercise whose drawing stands for it. */
  picture: z.string().min(1),
  summary: z.string().min(1).max(140),
  /** The equipment it is written for, by equipment id. Its lifts need nothing else. */
  kit: z.array(z.string()).min(1).optional(),
  /** The days it has to fall on, whatever days the lifter trains. */
  weekdays: z.array(z.enum(["mon", "tue", "wed", "thu", "fri", "sat", "sun"])).optional(),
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
