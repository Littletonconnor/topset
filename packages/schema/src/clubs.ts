// Running clubs (RFC 0030, part 10): a named group of up to 30 people with a
// monthly miles goal, run together and never ranked. Members who aren't
// friends read by first name and initial. Distances are the server's; the
// phone shows them. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, ClubID } from "./ids.ts";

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

/** This month's goal, set by the club's maker. */
export const ClubGoal = z.object({
  goal_m: z.number().positive().max(10_000_000),
});

export const ClubMember = z.object({
  athlete_id: AthleteID,
  /** Full name for a friend or you; first name and initial otherwise. */
  display_name: z.string(),
  me: z.boolean(),
  /** A friend of the reader, so the phone offers Add friend only to the rest. */
  friend: z.boolean(),
  state: z.enum(["invited", "joined"]),
  /** Metres run this month while a member. */
  metres: z.number(),
});

/** One finished month: its goal and the club's distance. */
export const ClubMonth = z.object({
  month: Month,
  goal_m: z.number(),
  metres: z.number(),
  reached: z.boolean(),
});

export const Club = z.object({
  id: ClubID,
  name: z.string(),
  /** Invited, waiting on the reader's answer; or a member. */
  state: z.enum(["invited", "joined"]),
  /** Who invited the reader, while invited. */
  invited_by: z.string().nullable(),
  /** The reader may change this month's goal: the maker, or the longest member once the maker leaves. */
  can_edit_goal: z.boolean(),
  month: Month,
  goal_m: z.number(),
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
export type ClubMember = z.infer<typeof ClubMember>;
export type ClubMonth = z.infer<typeof ClubMonth>;
export type Club = z.infer<typeof Club>;
export type Clubs = z.infer<typeof Clubs>;
