// The Friends tab: everyone's week, their latest workouts, the strength
// boards, and the friends who run the reader's program with them.
import { z } from "zod";
import { ProgramTogether } from "./friendProgram.ts";
import { FriendAsk } from "./findPeople.ts";
import { BlockedLifter, Friend, FriendWorkout, StrengthBoard, WeekTogether } from "./friends.ts";

export const FriendsTab = z.object({
  /** The reader first, then friends by share of plan. Empty when there are no friends. */
  people: z.array(Friend),
  latest: z.array(FriendWorkout),
  /** The reader's own last workouts, newest first. */
  mine: z.array(FriendWorkout).default([]),
  week: WeekTogether.default({ from: null, planned: 0, plates: [], distances: [] }),
  /** The lifts that have levels. */
  strength: z.array(StrengthBoard),
  /** Every other weighted lift a friend got stronger or weaker on in 12 weeks; no level on any row. */
  gains: z.array(StrengthBoard).default([]),
  /** The reader's running program and the friends on it with them; null with none. */
  together: ProgramTogether.nullable().default(null),
  /** Friends of friends who asked to add the reader, oldest first. There can be some with no friends yet. */
  asks: z.array(FriendAsk).default([]),
  /** Everyone the reader blocked, newest first, for Settings to take it back. */
  blocked: z.array(BlockedLifter).default([]),
});

/** GET /v1/friends/clubs: running clubs are gone, and an older app still reads its list, which stays empty. */
export const RetiredClubs = z.object({ clubs: z.array(z.string()).max(0) });

export type FriendsTab = z.infer<typeof FriendsTab>;
