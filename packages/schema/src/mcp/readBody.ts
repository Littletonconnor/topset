// get_body: the lifter's body weight, body fat and measurements over time.
import { z } from "zod";
import { BodyMetricType } from "../body.ts";
import { LocalDate, WeightUnit } from "../primitives.ts";
import { readEnvelope } from "./envelope.ts";

export const GetBodyInput = z.strictObject({
  weeks: z
    .number()
    .int()
    .min(1)
    .max(104)
    .default(12)
    .describe("How many calendar weeks of history, this week included."),
});

/** One logged value. `value` is in the unit the type's name ends with: lb, in or pct. */
const BodyEntry = z.object({
  date: LocalDate,
  value: z.number(),
  /** "182.4 lb", "85.2 cm", "16 %": in the lifter's unit. */
  display: z.string(),
  source: z.enum(["topset", "apple_health"]),
});

const BodyWeek = z.object({
  /** Monday. */
  week_of: LocalDate,
  /** The week's average, in the type's unit. */
  average: z.number(),
  display: z.string(),
  entries: z.number().int().min(1),
});

const BodySeries = z.object({
  type: BodyMetricType,
  /** "Waist". */
  name: z.string(),
  latest: BodyEntry,
  /** The last 7 days' average, in the type's unit; for weight it is the number the app shows. */
  average_7d: z.number(),
  average_7d_display: z.string(),
  /** The 7-day average now against 4 weeks ago, in the type's unit. Null under 4 weeks of entries. */
  change_4w: z.number().nullable(),
  /** "down 1.6 lb in 4 weeks". Direction only: whether that is good depends on the lifter's goal. */
  change_display: z.string().nullable(),
  weeks: z.array(BodyWeek),
  /** Every entry in the window, newest first. */
  entries: z.array(BodyEntry),
});

export const GetBodyOutput = z.object({
  ...readEnvelope,
  units: z.object({
    weight: WeightUnit,
    length: z.enum(["in", "cm"]).describe("Inches or centimetres, following the lifter's weight unit."),
  }),
  /** Body weight first, then body fat, then each measurement the lifter has logged. Empty when nothing is logged. */
  series: z.array(BodySeries),
});
