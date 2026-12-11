// Value types every entity shares. Pounds only: every load field ends in _lb,
// and there is no unit field to misread.
import { z } from "zod";

/** Pounds, to the quarter pound so 1.25 lb plates fit. */
export const Lb = z.number().min(0).max(2000).multipleOf(0.25);

/** A signed change in pounds, such as an e1RM delta. */
export const LbDelta = z.number().multipleOf(0.25);

/** The values true RPE can take: 6, then half steps from 7 to 10. */
export const RPE_VALUES = [6, 7, 7.5, 8, 8.5, 9, 9.5, 10] as const;

/** True RPE. RIR = 10 − RPE. null at the use site means not logged. */
export const Rpe = z.union(
  RPE_VALUES.map((value) => z.literal(value)),
  { error: "RPE is 6, or 7 to 10 in half steps" },
);

/** A local calendar date, "2026-12-02". */
export const LocalDate = z.iso.date();

/** A range of local dates, both ends included: ?from=2026-12-01&to=2026-12-31. */
export const DateWindow = z.object({ from: LocalDate, to: LocalDate });

/** A UTC instant, "2026-12-02T23:10:04Z". */
export const Instant = z.iso.datetime();

/** A wall-clock time, "07:30". */
export const LocalTime = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);

/** An IANA time zone, "America/Chicago". */
export const TimeZone = z.string().min(1).max(64);

/** Weeks start Monday in the athlete's time zone. */
export const Weekday = z.enum(["mon", "tue", "wed", "thu", "fri", "sat", "sun"]);

export const Goal = z.enum(["strength", "muscle", "general"]);

/** An inclusive range, such as reps 6–8 or RPE 7–8. */
export const Range = z
  .object({ min: z.number(), max: z.number() })
  .refine((range) => range.min <= range.max, { message: "min must not exceed max" });

/** Stable across program versions: "push-a". Diffs and AI edits use it. */
export const DayKey = z.string().regex(/^[a-z0-9-]{1,24}$/);

/** Stable across program versions: "push-a.2". A swap keeps the slot. */
export const SlotKey = z.string().regex(/^[a-z0-9-]{1,24}\.[0-9]{1,2}$/);

/**
 * House-voice text an AI writes into the app, shown on the lifter's phone.
 * The server also lints it (no kg, no hype words, RPE 6–10 only).
 */
export const Reason = z.string().min(8).max(140);

export const NoteBody = z.string().min(1).max(1000);

/** Any string up to 64 characters, unique per connection. */
export const IdempotencyKey = z.string().min(1).max(64);

export type Lb = z.infer<typeof Lb>;
export type Rpe = z.infer<typeof Rpe>;
export type LocalDate = z.infer<typeof LocalDate>;
export type Instant = z.infer<typeof Instant>;
export type Weekday = z.infer<typeof Weekday>;
export type Goal = z.infer<typeof Goal>;
export type Range = z.infer<typeof Range>;
export type DayKey = z.infer<typeof DayKey>;
export type SlotKey = z.infer<typeof SlotKey>;
