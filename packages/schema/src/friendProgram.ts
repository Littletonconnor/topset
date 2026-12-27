// The same program run with a friend: what a program's link shows before
// anyone starts, and the week each friend on the program is in. Everyone has
// their own copy, so nobody's weights travel with the link. MCP never reads this.
import { z } from "zod";
import { CustomExerciseSpec } from "./exercise.ts";
import { FriendLift } from "./friends.ts";
import { AthleteID, ProgramID, SessionID } from "./ids.ts";
import { DayKey, LocalDate, Weekday } from "./primitives.ts";
import { Program, ProgramVersion } from "./program.ts";

/** The most people who can run one program together, the one who sent the link included. */
export const PROGRAM_PEOPLE_MAX = 4;

/** What a program's link opens: the whole program as anyone can start it, with no weights or notes in it. */
export const SharedProgram = z.object({
  /** Who sent the link. */
  athlete_id: AthleteID,
  display_name: z.string(),
  /** The reader's own copy, once they started from this link or are the one who sent it. */
  own_program_id: ProgramID.nullable(),
  /** Four people already run it. */
  full: z.boolean(),
  name: Program.shape.name,
  goal: Program.shape.goal,
  weeks: ProgramVersion.shape.weeks,
  deload: ProgramVersion.shape.deload,
  ramp: ProgramVersion.shape.ramp,
  schedule: ProgramVersion.shape.schedule,
  progression: ProgramVersion.shape.progression,
  days: ProgramVersion.shape.days,
  /** Exercises the sender made that its days name, for the phone to add before it starts. */
  exercises: z.array(CustomExerciseSpec),
});

/** The reader's own copy of a program they started from a link. */
export const ProgramJoin = z.object({ program_id: ProgramID });

/** One of the program's workouts done this week. */
export const PartnerWorkout = z.object({
  session_id: SessionID,
  day_key: DayKey,
  local_date: LocalDate,
  /** In the order done; empty while they keep their strength private, and no sets while their weights are yet to show. */
  lifts: z.array(FriendLift),
});

/** A friend on the same program, in their own week of it. */
export const ProgramPartner = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  /** The week they are in; null before their first day and after their last. */
  week: z.number().int().min(1).nullable(),
  weeks: z.number().int().min(1),
  /** Their first day, while it is still ahead. */
  starts_on: LocalDate.nullable(),
  /** Their own week as they run it. */
  days: z.array(z.object({ day_key: DayKey, name: z.string(), weekday: Weekday.nullable() })),
  /** Whether they share the days they train. When false, `done` is empty and says nothing. */
  shares_days: z.boolean(),
  /** The program's workouts done this week, in the order done. */
  done: z.array(PartnerWorkout),
});

/** The reader's running program and the friends on it with them. */
export const ProgramTogether = z.object({ program_id: ProgramID, partners: z.array(ProgramPartner).min(1) });

export type SharedProgram = z.infer<typeof SharedProgram>;
export type PartnerWorkout = z.infer<typeof PartnerWorkout>;
export type ProgramPartner = z.infer<typeof ProgramPartner>;
export type ProgramTogether = z.infer<typeof ProgramTogether>;
