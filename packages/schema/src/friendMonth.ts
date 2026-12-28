// Friends in the month: last calendar month for the reader
// and each friend, through each friend's sharing switches, with three awards.
// The reader's own month is built on the phone; this is the friends' part.
import { z } from "zod";
import { AthleteID, CatalogExerciseID } from "./ids.ts";

/** "2026-12". */
export const Month = z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/u, "Expected a month such as 2026-12");

/** Most of their plan done, most strength gained, most new bests. */
export const MonthAwardKind = z.enum(["consistent", "strength", "bests"]);

export const MonthPerson = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  /** Days trained in the month; null when they don't share days. */
  days: z.number().int().min(0).max(31).nullable(),
  /** Days their plan asked for in the month; null without a plan, or when they don't share days. */
  planned: z.number().int().min(1).max(31).nullable(),
  /** Mean percent their lifts' est. max moved on the 3 months before, to a tenth; null when not shared or nothing to compare. */
  strength_pct: z.number().nullable(),
  /** The lift whose est. max rose most on the 3 months before, and by how many pounds; null when they don't share weights or none rose. */
  top_lift: z.object({ exercise_id: CatalogExerciseID, gain_lb: z.number().positive() }).nullable().default(null),
  /** New bests set in the month; null when they don't share workouts. */
  new_bests: z.number().int().min(0).nullable(),
});

/** One award; a tie gives it to each lifter tied. */
export const MonthAward = z.object({ kind: MonthAwardKind, athlete_id: AthleteID });

export const FriendsMonth = z.object({
  month: Month,
  /** The reader first, then friends by name. Empty when there are no friends. */
  people: z.array(MonthPerson),
  awards: z.array(MonthAward),
});

export type MonthAwardKind = z.infer<typeof MonthAwardKind>;
export type MonthPerson = z.infer<typeof MonthPerson>;
export type MonthAward = z.infer<typeof MonthAward>;
export type FriendsMonth = z.infer<typeof FriendsMonth>;
