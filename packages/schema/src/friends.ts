// Friends: what one lifter reads about the lifters they added,
// filtered by each friend's sharing switches. Friendship is mutual, and made
// through a friend link or by saying yes to a friend of a friend who asked.
// Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, FriendReportID, SessionID } from "./ids.ts";
import { PhotoVersion } from "./friendPhotos.ts";
import { Instant, Lb, LocalDate, Rpe } from "./primitives.ts";

/** A lifter can have at most this many friends. */
export const FRIENDS_MAX = 100;

/** People a lifter can ask to be friends in 24 hours: plenty for one gym's crowd, too few to spam with. */
export const FRIEND_ASKS_A_DAY = 20;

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
 * What every friend may see, for all friends at once. The app has a switch for days and strength.
 * Weights go with strength: they are off only for someone who had them off while there was a switch,
 * until the app has told them friends will see them. Workouts go with days and strength. Someone who turned it off in an older app stays hidden until
 * they turn Strength on again, because showing what they hid is theirs to choose.
 */
export const FriendSharing = z.object({
  days: z.boolean(),
  workouts: z.boolean(),
  strength: z.boolean(),
  weights: z.boolean(),
  /**
   * Friends of friends may see this lifter's name and photo in a friend's list, and ask to add them.
   * Missing until the app has told the lifter so, and nobody sees them there before that. A phone that
   * leaves it out changes nothing.
   */
  friends_of_friends: z.boolean().optional(),
});

/** Everything starts on: adding a friend shares it all, and the app says so before the tap. */
export const DEFAULT_SHARING: z.infer<typeof FriendSharing> = {
  days: true,
  workouts: true,
  strength: true,
  weights: true,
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
  /** They became friends by opening a link the reader sent, so the reader's app can say they joined. */
  joined_you: z.boolean().default(false),
  /** They became friends by saying yes when the reader asked, so the reader's app can say so. */
  said_yes: z.boolean().default(false),
  /** null when this friend doesn't share days trained. */
  week: FriendWeek.nullable(),
  /** Every lift they trained in the last 12 weeks, so a friend's page knows which it can open; empty unless they share days and strength. */
  lifts: z.array(z.string()).default([]),
  /** Each day they lifted in the last 13 weeks, this one included, oldest first; empty unless they share days. */
  days: z.array(LocalDate).default([]),
  /** Metres they walk and run in a usual week, the average of the last 4; 5 km with none, and null unless they share days. */
  usual_week_m: z.number().nullable().default(null),
});

export const StrengthRow = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  me: z.boolean(),
  /** null without sex, body weight or a qualifying set: "No level yet". */
  level: LiftLevelName.nullable(),
  /** Percent the est. max rose in the last 12 weeks, to a tenth; null with no set 12 weeks ago. */
  gain_pct: z.number().nullable(),
  /** The same in pounds, only for the reader and friends who share weights; null on a lift that counts body weight. */
  gain_lb: z.number().nullable().default(null),
});

export const StrengthBoard = z.object({ exercise_id: z.string(), rows: z.array(StrengthRow) });

/** Someone in a friend's list of friends: a name and a photo, never their training. */
export const FriendOfFriend = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  /** `asked` once the reader asked to add them, whatever they answered. */
  standing: z.enum(["me", "friend", "asked", "stranger"]),
  /** The version of the photo they show, for the app to read; null when they show none. */
  photo: PhotoVersion.nullable(),
  /** The reader's other friends who know them too, A to Z. */
  mutual: z.array(z.string()),
});

/** Who sent a workout link, for "Ask Sam to be friends?": as little as the link's page shows. */
export const WorkoutSender = z.object({
  first_name: z.string(),
  standing: FriendOfFriend.shape.standing,
});

/** Someone who asked to be the reader's friend, waiting for an answer. */
export const FriendAsk = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  asked_at: Instant,
  /** The friends they share, A to Z. */
  mutual: z.array(z.string()),
});

/** Someone the reader blocked, for Settings to take it back. */
export const BlockedLifter = z.object({ athlete_id: AthleteID, display_name: z.string() });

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

export const FriendReportSpec = z.object({
  id: FriendReportID,
  reason: z.enum(["name", "photo", "pretending", "spam", "other"]),
});

export type FriendTopSet = z.infer<typeof FriendTopSet>;
export type FriendLink = z.infer<typeof FriendLink>;
export type WorkoutSender = z.infer<typeof WorkoutSender>;
export type FriendInvite = z.infer<typeof FriendInvite>;
export type FriendSharing = z.infer<typeof FriendSharing>;
export type FriendWeek = z.infer<typeof FriendWeek>;
export type LiftLevelName = z.infer<typeof LiftLevelName>;
export type StrengthBoard = z.infer<typeof StrengthBoard>;
export type FriendLift = z.infer<typeof FriendLift>;
export type FriendWorkout = z.infer<typeof FriendWorkout>;
export type Friend = z.infer<typeof Friend>;
export type FriendOfFriend = z.infer<typeof FriendOfFriend>;
export type BlockedLifter = z.infer<typeof BlockedLifter>;
export type FriendAsk = z.infer<typeof FriendAsk>;
export type StrengthRow = z.infer<typeof StrengthRow>;
export type WeekTogether = z.infer<typeof WeekTogether>;
export type FriendReportSpec = z.infer<typeof FriendReportSpec>;
