// Challenges between friends. The challenge row belongs to
// whoever started it; each member owns their own membership, frozen weekly
// plans and stored results, so a result outlives the challenge and every
// other member's account (challengeResults.ts; plays in a game are in
// challengePlays.ts). Row-level security with no policies keeps all of
// it out of Supabase's data API.
import {
  boolean,
  date,
  doublePrecision,
  foreignKey,
  index,
  integer,
  primaryKey,
  text,
  uniqueIndex,
} from "drizzle-orm/pg-core";
import type { BingoSquare } from "@topset/schema/challengeGames.ts";
import type { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** A challenge, owned by the lifter who started it. */
export const challenges = topset
  .table(
    "challenges",
    {
      id: text("id").$type<ChallengeID>().notNull(),
      ...rowColumns(),
      kind: text("kind", {
        enum: [
          "week",
          "duel",
          "league",
          "goal",
          "miles",
          "miles_goal",
          "miles_race",
          "both",
          "minutes",
          "ball",
          "bingo",
          "sun",
          "relay",
          "match",
          "push_ups",
          "most_reps",
          "deck",
          "hang",
          "fastest_mile",
          "first_miles",
        ],
      }).notNull(),
      exerciseId: text("exercise_id"),
      startsOn: date("starts_on", { mode: "string" }).notNull(),
      endsOn: date("ends_on", { mode: "string" }).notNull(),
      /** How the start was picked, which says where a late one moves to when it begins. */
      starts: text("starts", { enum: ["this_week", "now", "monday", "dates"] }).notNull(),
      invitedUntil: instant("invited_until").notNull(),
      /** When everyone had answered or the invite ran out, which begins it; null while it waits, and always for leagues and goals. */
      begunAt: instant("begun_at"),
      /** Its days never move: it was picked to count from a day already gone. */
      daysFixed: boolean("days_fixed").notNull().default(false),
      rematchOf: text("rematch_of").$type<ChallengeID>(),
      /** Ended with no result, for illness or injury, by this member. */
      pausedBy: text("paused_by").$type<AthleteID>(),
      /** The distance of a miles goal or of first to a distance, in metres. */
      goalM: doublePrecision("goal_m"),
      /** Push-ups to get to, or the cards in the deck. */
      target: integer("target"),
      /** The weight most reps are done at. */
      loadLb: doublePrecision("load_lb"),
      /** A miles duel scored as a percent of each runner's usual week. */
      even: boolean("even").notNull().default(false),
      /** A miles duel where each runner starts ahead by how much less they usually cover. */
      headStart: boolean("head_start").notNull().default(false),
      /** A week, duel, miles duel, cardio minutes or a game started with more than one friend. */
      several: boolean("several").notNull().default(false),
      /** What it is played for, in the starter's words: "Coffee". */
      playingFor: text("playing_for"),
      /** Bingo's nine squares. */
      card: text("card").array().$type<BingoSquare[]>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.id),
    ],
  )
  .enableRLS();

/** athlete_id's place in challenge_id, the starter included. */
export const challengeMembers = topset
  .table(
    "challenge_members",
    {
      ...rowColumns(),
      challengeId: text("challenge_id").$type<ChallengeID>().notNull(),
      state: text("state", { enum: ["invited", "joined", "declined", "left"] }).notNull(),
      leftOn: date("left_on", { mode: "string" }),
      /** When they said yes, which sets the order they play in; null on rows from before games. */
      joinedAt: instant("joined_at"),
      /** The usual week before the start, in metres, for an evened miles duel, a head start or a relay; null with no runs then. */
      usualM: doublePrecision("usual_m"),
      /** A duel's start: best est. max in the 12 weeks before, the level then and months the lift was logged. */
      startLb: doublePrecision("start_lb"),
      level: text("level", { enum: ["beginner", "novice", "intermediate", "advanced", "elite"] }),
      monthsLogged: integer("months_logged"),
      /** This member used their one pause. */
      paused: boolean("paused").notNull().default(false),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.challengeId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.challengeId),
    ],
  )
  .enableRLS();

/** athlete_id's planned days for one week of challenge_id, frozen when that week starts. */
export const challengePlans = topset
  .table(
    "challenge_plans",
    {
      ...rowColumns(),
      challengeId: text("challenge_id").$type<ChallengeID>().notNull(),
      weekOf: date("week_of", { mode: "string" }).notNull(),
      planned: integer("planned").notNull(),
      /** Working sets planned; null in weeks frozen before races counted sets. */
      plannedSets: integer("planned_sets"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.challengeId, table.weekOf] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
