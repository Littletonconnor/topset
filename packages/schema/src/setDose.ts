// A lift whose sets go at different weights in one workout, as 5/3/1 does:
// each set's reps and its weight, as a percent of the max or in pounds.
import { z } from "zod";
import { Lb, Range } from "./primitives.ts";

/** One working set: its reps, and pct or load_lb to match the prescription's target. */
export const SetDose = z.object({
  reps: Range,
  pct: z.number().min(40).max(100).optional().describe("Percent of max, with a pct_e1rm target."),
  load_lb: Lb.optional().describe("The weight, with a load target."),
});

/** Every working set in order, or null when all of them are the same. */
export const BySet = z
  .array(SetDose)
  .min(2)
  .max(10)
  .nullable()
  .describe(
    'For a lift whose working sets differ in weight or reps, such as 5/3/1: every working set in order, all on one prescription, such as [{"reps":{"min":5,"max":5},"pct":65},{"reps":{"min":5,"max":5},"pct":75},{"reps":{"min":5,"max":5},"pct":85}]. Give each set pct with a pct_e1rm target, or load_lb with a load target, and keep scheme straight. sets, reps and the target\'s own number then follow the heaviest set, whatever you send there; amrap_last is the last set. Leave warm-ups out. When the lifter gets stronger every set goes up together.',
  );

export type SetDose = z.infer<typeof SetDose>;
