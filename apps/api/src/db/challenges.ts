// Challenges between friends. The challenge row belongs to
// whoever started it; each member owns their own membership, frozen weekly
// plans and stored results, so a result outlives the challenge and every
// other member's account. Row-level security with no policies keeps all of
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
        enum: ["week", "duel", "league", "goal", "miles", "miles_goal", "miles_race", "both", "minutes"],
      }).notNull(),
      exerciseId: text("exercise_id"),
      startsOn: date("starts_on", { mode: "string" }).notNull(),
      endsOn: date("ends_on", { mode: "string" }).notNull(),
      /** How the start was picked, so accepting can move a waiting one; "dates" never move. */
      starts: text("starts", { enum: ["this_week", "now", "monday", "dates"] }).notNull(),
      invitedUntil: instant("invited_until").notNull(),
      rematchOf: text("rematch_of").$type<ChallengeID>(),
      /** Ended with no result, for illness or injury, by this member. */
      pausedBy: text("paused_by").$type<AthleteID>(),
      /** A miles goal's distance, in metres. */
      goalM: doublePrecision("goal_m"),
      /** A miles duel scored as a percent of each runner's usual week. */
      even: boolean("even").notNull().default(false),
      /** A week, duel, miles duel or cardio minutes started with more than one friend. */
      several: boolean("several").notNull().default(false),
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
      /** A miles duel's usual week before the start, in metres, when evened; null with no runs then. */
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

/** athlete_id's result in one finished period of challenge_id, stored once. */
export const challengeResults = topset
  .table(
    "challenge_results",
    {
      ...rowColumns(),
      challengeId: text("challenge_id").$type<ChallengeID>().notNull(),
      kind: text("kind", {
        enum: [
          "week",
          "duel",
          "league_week",
          "season",
          "goal",
          "miles",
          "miles_goal",
          "miles_week",
          "miles_race",
          "both",
          "minutes",
        ],
      }).notNull(),
      exerciseId: text("exercise_id"),
      fromDate: date("from_date", { mode: "string" }).notNull(),
      toDate: date("to_date", { mode: "string" }).notNull(),
      score: doublePrecision("score").notNull(),
      gainPct: doublePrecision("gain_pct"),
      /** Metres run, for a miles duel or a miles goal. */
      metres: doublePrecision("metres"),
      /** Days trained and planned in the period, and which days, for the result's replay; null for a season or the miles kinds. */
      trained: integer("trained"),
      planned: integer("planned"),
      days: date("days", { mode: "string" }).array(),
      /** Working sets done, never past the plan, and planned, for a week between two. */
      sets: integer("sets"),
      plannedSets: integer("planned_sets"),
      outcome: text("outcome", { enum: ["won", "lost", "tied"] }).notNull(),
      /** A rematch against the member who won the first one. */
      rematch: boolean("rematch").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.challengeId, table.kind, table.fromDate] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.challengeId),
    ],
  )
  .enableRLS();
