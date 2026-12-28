// A lift's own numbers in the weeks that differ from the one written: how a
// coach's program that changes week to week is stored.
import { z } from "zod";
import { Range } from "./primitives.ts";
import { BySet } from "./setDose.ts";

/** One week of one lift. A field left out runs as the prescription writes it. */
export const WeekDose = z.object({
  week: z.number().int().min(1).max(26),
  sets: z.number().int().min(1).max(10).optional(),
  reps: Range.optional(),
  rpe: Range.optional(),
  amrap_last: z.boolean().optional(),
  pct: z.number().min(40).max(100).optional().describe("Percent of max, for a pct_e1rm target only."),
  by_set: BySet.unwrap()
    .optional()
    .describe("Every working set of the week, for a lift whose sets differ. It takes the place of sets, reps and pct."),
});

/** The weeks a lift differs, or null when every week runs as written. */
export const ByWeek = z
  .array(WeekDose)
  .min(1)
  .max(26)
  .nullable()
  .describe(
    'For a lift whose sets, reps, RPE or percent the program writes week by week. The prescription itself is week 1; list here each later week that differs from it, with only the fields that differ, such as [{"week":2,"pct":75},{"week":3,"pct":80,"reps":{"min":3,"max":3}}]. Every week not listed runs as week 1, so repeat a change in each week it holds. A lift with by_set lists the week\'s own by_set; a week with sets, reps or pct and no by_set does every set the same. Topset\'s ramp leaves these lifts alone. Outside by_set there are no loads by week: the app works out the weight.',
  );

/** What a prescription holds when its sets, or its weeks, are not all the same. */
export const doseFields = { by_set: BySet, by_week: ByWeek };

/** The same fields, null when left out. */
export const doseDefaults = { by_set: BySet.default(null), by_week: ByWeek.default(null) };

export type WeekDose = z.infer<typeof WeekDose>;
