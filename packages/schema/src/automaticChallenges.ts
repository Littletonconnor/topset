// The challenges that start themselves every week or every month. Someone who
// turns one on is in it with every friend who has the same one on, so there is
// nothing to send or answer. Each lifter is ranked among their own friends. A
// weekly one gives one trophy a month, to whoever won the most of its weeks; a
// monthly one gives its trophy to whoever won the month.
import { z } from "zod";
import { AthleteID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";

/** Sets of your plan, distance and all cardio every week; the fastest mile and new bests every month. */
export const AutomaticKind = z.enum(["plan", "miles", "minutes", "fastest_mile", "new_bests"]);

export const AutomaticStanding = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  /** 1 for the best, shared by those level; null for someone who hasn't trained in it, who is left out. */
  place: z.number().int().min(1).nullable(),
  /** Working sets done, never past the plan; metres; whole minutes; seconds; or new bests. Null with nothing yet. */
  score: z.number().min(0).nullable(),
  /** Working sets planned, for finish your plan; null for the rest. */
  planned: z.number().int().min(0).nullable(),
  /** Weeks won so far in the month the week began in; 0 for a monthly one. */
  weeks_won: z.number().int().min(0),
});

/** One week or month of it, the best first. */
export const AutomaticPeriod = z.object({
  from: LocalDate,
  to: LocalDate,
  standings: z.array(AutomaticStanding),
});

export const AutomaticChallenge = z.object({
  kind: AutomaticKind,
  every: z.enum(["week", "month"]),
  on: z.boolean(),
  /** The lifter has turned it on or off before, or said no to a friend's; a friend's is asked about once. */
  answered: z.boolean(),
  /** The first day that counts for the lifter: a Monday or the 1st. Null while it is off. */
  starts_on: LocalDate.nullable(),
  /** The friends who have it on, the first to first. */
  friends: z.array(AthleteID),
  /** The one running now; null while it is off or yet to start. */
  now: AutomaticPeriod.nullable(),
  /** The one before, once it has a result: two or more trained, and everyone's last day is over. */
  last: AutomaticPeriod.nullable(),
});

/** A month the lifter won, stored once and never changed. */
export const AutomaticWin = z.object({
  kind: AutomaticKind,
  /** The 1st of the month. */
  month: LocalDate,
  /** Weeks won of the weeks with a result; null for a monthly one. */
  weeks_won: z.number().int().min(1).nullable(),
  weeks: z.number().int().min(1).nullable(),
  /** The seconds or the new bests that won it; null for a weekly one. */
  score: z.number().nullable(),
});

export const AutomaticChallenges = z.object({
  /** All five, always in the same order. */
  challenges: z.array(AutomaticChallenge),
  /** Newest first. */
  wins: z.array(AutomaticWin),
});

export const AutomaticSwitch = z.object({ on: z.boolean() });

export type AutomaticKind = z.infer<typeof AutomaticKind>;
export type AutomaticStanding = z.infer<typeof AutomaticStanding>;
export type AutomaticPeriod = z.infer<typeof AutomaticPeriod>;
export type AutomaticChallenge = z.infer<typeof AutomaticChallenge>;
export type AutomaticWin = z.infer<typeof AutomaticWin>;
export type AutomaticChallenges = z.infer<typeof AutomaticChallenges>;
export type AutomaticSwitch = z.infer<typeof AutomaticSwitch>;
