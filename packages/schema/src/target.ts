// What a prescription aims for: a load, a share of e1RM, an RPE, bodyweight, a time, a distance or assistance.
import { z } from "zod";
import { Lb } from "./primitives.ts";

export const TargetLoad = z.object({ kind: z.literal("load"), load_lb: Lb });
/** A percent of the lifter's max for the lift: `max_lb`, held until it steps up; null = worked out from their own sets. */
export const TargetPctE1rm = z.object({
  kind: z.literal("pct_e1rm"),
  pct: z
    .number()
    .min(40)
    .max(100)
    .describe(
      "Percent of max_lb. In a program with ramp: true, write the heaviest week, the last before a deload: each week before it runs 5 points lighter with 1 rep more, and the deload week 20 points lighter. Without ramp it is the same every week.",
    ),
  max_lb: Lb.nullable()
    .default(null)
    .describe(
      "The most the lifter could lift once on a normal day (a training max works the same). It holds until the lifter accepts a step: after each deload, or every 4 weeks, the app offers one step (max_lb up 10 for squats and deadlifts, 5 for other lifts) when every rep was made. Null: the app sets it from their best recent set.",
    ),
});
/** Pick a load that lands the prescribed RPE. */
export const TargetRpe = z.object({ kind: z.literal("rpe") });
export const TargetBodyweight = z.object({ kind: z.literal("bodyweight"), added_lb: Lb.nullable().default(null) });
/** A hold or a timed piece: `seconds` to `max_seconds` (null = exactly `seconds`); `load_lb` for a weighted hold. */
export const TargetTime = z.object({
  kind: z.literal("time"),
  seconds: z.number().int().min(5),
  max_seconds: z.number().int().min(5).nullable().default(null),
  load_lb: Lb.nullable().default(null),
});
/** A carry or a cardio piece, in metres: `meters` to `max_meters`; `load_lb` for a carry; `seconds` as a goal time. */
export const TargetDistance = z.object({
  kind: z.literal("distance"),
  meters: z.number().positive(),
  max_meters: z.number().positive().nullable().default(null),
  load_lb: Lb.nullable().default(null),
  seconds: z.number().int().min(1).nullable().default(null),
});
/** An assisted lift: the help the machine gives. Less help is progress. */
export const TargetAssisted = z.object({ kind: z.literal("assisted"), assist_lb: Lb });
export const Target = z.discriminatedUnion("kind", [
  TargetLoad,
  TargetPctE1rm,
  TargetRpe,
  TargetBodyweight,
  TargetTime,
  TargetDistance,
  TargetAssisted,
]);

export type Target = z.infer<typeof Target>;
