// Friends: what one lifter reads about the lifters they added,
// filtered by each friend's sharing switches. Friendship is mutual and made
// only through a friend link. Nothing here reaches MCP.
import { z } from "zod";
import { HeadToHead, TrophyCount } from "./challengeParts.ts";
import { AthleteID, FriendReportID, SessionID } from "./ids.ts";
import { Instant, Lb, LocalDate, Rpe } from "./primitives.ts";

/** A lifter can have at most this many friends. */
export const FRIENDS_MAX = 100;

/** The link a lifter sends: mcp.gettopset.app/f/<code>. */
export const FriendCode = z.string().regex(/^[A-Za-z0-9]{10}$/, "Expected a 10-character friend code");

export const FriendLink = z.object({ code: FriendCode, url: z.url() });

/** What "Add Sam as a friend?" shows before the tap. */
export const FriendInvite = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  /** Already friends: the sheet says so and offers Open. */
  already_friends: z.boolean(),
});

/**
 * What every friend may see, for all friends at once. The app has a switch for each but workouts,
 * which goes with days and strength. Someone who turned it off in an older app stays hidden until
 * they turn Strength on again, because showing what they hid is theirs to choose.
 */
export const FriendSharing = z.object({
  days: z.boolean(),
  workouts: z.boolean(),
  strength: z.boolean(),
  weights: z.boolean(),
});

/** Weights start off; the rest start on. */
export const DEFAULT_SHARING: z.infer<typeof FriendSharing> = {
  days: true,
  workouts: true,
  strength: true,
  weights: false,
};

export const LiftLevelName = z.enum(["beginner", "novice", "intermediate", "advanced", "elite"]);

/** Days trained this week against days planned; planned is null with no program or week set. */
export const FriendWeek = z.object({
  trained: z.number().int().min(0).max(7),
  planned: z.number().int().min(1).max(7).nullable(),
});

export const FriendTopSet = z.object({ load_lb: Lb, reps: z.number().int(), rpe: Rpe.nullable() });

export const FriendLift = z.object({
  exercise_id: z.string(),
  /** The heaviest working set, only when the friend shares weights. */
  top_set: FriendTopSet.nullable(),
  /** The best est. max on this lift in the last 6 months. */
  new_best: z.boolean(),
});

/** Retired with cheers; kept because the app from before reads the list. */
export const Cheerer = z.object({ athlete_id: AthleteID, display_name: z.string() });

export const FriendWorkout = z.object({
  session_id: SessionID,
  athlete_id: AthleteID,
  display_name: z.string(),
  name: z.string(),
  local_date: LocalDate,
  minutes: z.number().int().nullable(),
  /** Metres covered, when the workout was only a run or a walk; null for one with a lift in it. */
  metres: z.number().nullable().default(null),
  lifts: z.array(FriendLift),
  /** Retired: always empty. The app from before won't read a workout without it. */
  cheered_by: z.array(Cheerer),
  /** Retired: always false. */
  cheered: z.boolean(),
});

export const Friend = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  friends_since: Instant.nullable(),
  /** null when this friend doesn't share days trained. */
  week: FriendWeek.nullable(),
  /** Every lift they trained in the last 12 weeks, so History knows whose it can show; empty unless they share days and strength. */
  lifts: z.array(z.string()).default([]),
  /** Each day they lifted in the last 13 weeks, this one included, oldest first; empty unless they share days. */
  days: z.array(LocalDate).default([]),
});

export const StrengthRow = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  /** null without sex, body weight or a qualifying set: "No level yet". */
  level: LiftLevelName.nullable(),
  /** Percent the est. max rose in the last 12 weeks, to a tenth; null with no set 12 weeks ago. */
  gain_pct: z.number().nullable(),
});

export const StrengthBoard = z.object({ exercise_id: z.string(), rows: z.array(StrengthRow) });

/** One finished lifting day on the week's shared bar. */
export const WeekPlate = z.object({
  athlete_id: AthleteID,
  local_date: LocalDate,
  /** A new best was set that day, and its lifter shares their strength. */
  new_best: z.boolean(),
});

/** How far one person has walked and run since Monday. */
export const WeekDistance = z.object({ athlete_id: AthleteID, metres: z.number() });

/**
 * The week the reader and their friends share: a bar with room for every
 * planned workout and a plate for each one done, and how far each has walked
 * and run. Someone who doesn't share their days is on neither.
 */
export const WeekTogether = z.object({
  /** The reader's Monday, so a phone that kept last week's copy knows it is over. Null with no friends. */
  from: LocalDate.nullable(),
  /** Everyone's planned workouts; someone with no plan adds only what they did. */
  planned: z.number().int().min(0),
  /** In the order they went on, never more per person than they planned. */
  plates: z.array(WeekPlate),
  /** Farthest first; people who haven't walked or run are left out. */
  distances: z.array(WeekDistance),
});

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
});

export const SharedLift = z.object({
  exercise_id: z.string(),
  mine: LiftLevelName.nullable(),
  theirs: LiftLevelName.nullable(),
  /** Percent each one's est. max rose in 12 weeks; null with no set 12 weeks ago. */
  my_gain_pct: z.number().nullable().default(null),
  their_gain_pct: z.number().nullable().default(null),
  /** Both train it often and hard enough to race on it. */
  can_race: z.boolean().default(false),
});

export const FriendPage = z.object({
  friend: Friend,
  /** Weeks and duels between the reader and this friend. */
  record: HeadToHead,
  /** This friend's trophy case. */
  trophies: z.array(TrophyCount),
  /** Days trained last calendar month; null when they don't share days. */
  last_month_days: z.number().int().nullable(),
  lifts: z.array(SharedLift),
  workouts: z.array(FriendWorkout),
  /** Runs the reader and this friend ran together this month, and their distance; null before any. */
  runs_together: z
    .object({ runs: z.number().int().min(1), metres: z.number() })
    .nullable()
    .default(null),
});

export const FriendReportSpec = z.object({
  id: FriendReportID,
  reason: z.enum(["name", "photo", "pretending", "spam", "other"]),
});

export type FriendTopSet = z.infer<typeof FriendTopSet>;
export type FriendLink = z.infer<typeof FriendLink>;
export type FriendInvite = z.infer<typeof FriendInvite>;
export type FriendSharing = z.infer<typeof FriendSharing>;
export type FriendWeek = z.infer<typeof FriendWeek>;
export type LiftLevelName = z.infer<typeof LiftLevelName>;
export type StrengthBoard = z.infer<typeof StrengthBoard>;
export type FriendWorkout = z.infer<typeof FriendWorkout>;
export type Friend = z.infer<typeof Friend>;
export type StrengthRow = z.infer<typeof StrengthRow>;
export type WeekTogether = z.infer<typeof WeekTogether>;
export type FriendsTab = z.infer<typeof FriendsTab>;
export type FriendPage = z.infer<typeof FriendPage>;
export type FriendReportSpec = z.infer<typeof FriendReportSpec>;
