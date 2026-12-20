// Running clubs (RFC 0030, part 10): a named group of up to 30 people with a
// monthly miles goal, run together and never ranked. Members who aren't
// friends read by first name and initial. Distances are the server's; the
// phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ClubID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";

/** "2026-12". */
export const Month = z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/u, "Expected a month such as 2026-12");

/** A new club. The phone makes the id, so sending it again changes nothing. */
export const ClubSpec = z.object({
  id: ClubID,
  name: z.string().trim().min(1).max(40),
  /** Friends to invite; the maker joins at once. */
  friend_ids: z.array(AthleteID).max(29),
});

/** More of the caller's own friends, invited by any member. */
export const ClubInvite = z.object({
  friend_ids: z.array(AthleteID).min(1).max(29),
});

/** A new name, from the one who runs the club. */
export const ClubRename = z.object({
  name: z.string().trim().min(1).max(40),
});

/** This month's goal, set by the club's maker. */
export const ClubGoal = z.object({
  goal_m: z.number().positive().max(10_000_000),
});

/** One day a member ran this month: distance and moving time. Never heart rate, splits or route. */
export const ClubRunDay = z.object({
  local_date: LocalDate,
  metres: z.number(),
  seconds: z.number().nullable(),
});

export const ClubMember = z.object({
  athlete_id: AthleteID,
  /** Full name for a friend or you; first name and initial otherwise. */
  display_name: z.string(),
  me: z.boolean(),
  /** A friend of the reader, so the phone offers Add friend only to the rest. */
  friend: z.boolean(),
  /** In, waiting on an invite, or said Not now to it. */
  state: z.enum(["invited", "joined", "declined"]),
  /** Who sent the invite and their local day, while invited or declined. */
  invited_by: z.string().nullable(),
  invited_on: LocalDate.nullable(),
  /** Declined once: the club may ask one more time. */
  can_invite_again: z.boolean(),
  /** Metres run this month while a member. */
  metres: z.number(),
  /** Days with a run this month while a member, oldest first. */
  runs: z.array(ClubRunDay),
  /** What they usually run in a month (average of their last 3 months with runs), for members in the club. */
  usual_m: z.number().nullable(),
});

/** Goals to pick from, from what everyone in the club usually runs. */
export const ClubGoalChoices = z.object({
  /** Everyone in the club's usual months added up; 0 when nobody has run. */
  usual_m: z.number(),
  easy_m: z.number(),
  challenging_m: z.number(),
  stretch_m: z.number(),
});

/** One finished month: its goal and the club's distance. */
export const ClubMonth = z.object({
  month: Month,
  goal_m: z.number(),
  metres: z.number(),
  /** What the reader ran toward it. */
  mine_m: z.number(),
  reached: z.boolean(),
});

export const Club = z.object({
  id: ClubID,
  name: z.string(),
  /** Invited, waiting on the reader's answer; or a member. */
  state: z.enum(["invited", "joined"]),
  /** Who invited the reader, while invited. */
  invited_by: z.string().nullable(),
  /** Who made the club. */
  maker: z.string(),
  /** The reader may rename it: the maker, or the earliest member once the maker leaves. */
  can_rename: z.boolean(),
  /** The reader made it and is still in it, so may delete it. */
  can_delete: z.boolean(),
  /** Two whole months went by with no runs: the club closes at the end of this day unless someone runs. */
  closes_on: LocalDate.nullable(),
  /** While invited: the last day to answer. */
  invite_ends_on: LocalDate.nullable(),
  /** The reader may change this month's goal: the maker, or the longest member once the maker leaves. */
  can_edit_goal: z.boolean(),
  month: Month,
  goal_m: z.number(),
  goal_choices: ClubGoalChoices,
  /** Everyone's metres this month, those who left included. */
  metres: z.number(),
  /** You first, then by name. Never ranked. */
  members: z.array(ClubMember),
  /** Finished months, newest first, up to 12. */
  months: z.array(ClubMonth),
});

/** GET /v1/friends/clubs: invites first, then clubs the reader is in. */
export const Clubs = z.object({
  clubs: z.array(Club),
});

export type ClubSpec = z.infer<typeof ClubSpec>;
export type ClubInvite = z.infer<typeof ClubInvite>;
export type ClubGoal = z.infer<typeof ClubGoal>;
export type ClubRename = z.infer<typeof ClubRename>;
export type ClubRunDay = z.infer<typeof ClubRunDay>;
export type ClubGoalChoices = z.infer<typeof ClubGoalChoices>;
export type ClubMember = z.infer<typeof ClubMember>;
export type ClubMonth = z.infer<typeof ClubMonth>;
export type Club = z.infer<typeof Club>;
export type Clubs = z.infer<typeof Clubs>;
