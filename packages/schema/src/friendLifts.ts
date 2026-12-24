// A friend's history on one lift, for switching between your lift and theirs
// in History. Percent for everyone; weights only from friends who share them.
import { z } from "zod";
import { FriendTopSet, LiftLevelName } from "./friends.ts";
import { AthleteID } from "./ids.ts";
import { Lb, LocalDate } from "./primitives.ts";

/** One day a friend trained the lift. */
export const FriendLiftDay = z.object({
  local_date: LocalDate,
  /** Percent their est. max stood above the first day here, to a tenth; null when no set that day gives one. */
  gain_pct: z.number().nullable(),
  /** The day's est. max and heaviest set, only when the friend shares weights. */
  e1rm_lb: Lb.nullable(),
  top_set: FriendTopSet.nullable(),
});

export const FriendLiftHistory = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  /** Whether the figures below carry their weights. */
  weights: z.boolean(),
  level: LiftLevelName.nullable(),
  /** Percent the est. max rose in 12 weeks; null with no set 12 weeks ago. */
  gain_pct: z.number().nullable(),
  /** Times they trained it in the last 4 weeks. */
  times: z.number().int().min(0),
  /** The last 6 months, oldest first. */
  days: z.array(FriendLiftDay),
});

/** Every friend who trains the lift and shares both days and strength, whoever trained it last first. */
export const FriendLifts = z.object({ exercise_id: z.string(), friends: z.array(FriendLiftHistory) });

export type FriendLiftDay = z.infer<typeof FriendLiftDay>;
export type FriendLiftHistory = z.infer<typeof FriendLiftHistory>;
export type FriendLifts = z.infer<typeof FriendLifts>;
