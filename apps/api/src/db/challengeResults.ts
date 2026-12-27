// What each finished challenge leaves its members: a row each, stored once.
import { boolean, date, doublePrecision, foreignKey, index, integer, primaryKey, text } from "drizzle-orm/pg-core";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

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
      /** The side of the rope, for a week with several friends. */
      side: integer("side"),
      /** Metres a miles duel with a head start began them with. */
      headStartM: doublePrecision("head_start_m"),
      /** Bingo's squares ticked, and the first three in a row. */
      squares: integer("squares").array(),
      line: integer("line").array(),
      /** A relay's leg, in metres. */
      legM: doublePrecision("leg_m"),
      /** Letters taken in Match me. */
      letters: integer("letters"),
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
