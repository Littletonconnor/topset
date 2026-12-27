// The plays in a challenge: a ball thrown on, a set called in Match me and the
// answers to it, push-ups added, a hang or a deck timed. Each belongs to whoever
// made it and never changes; its maker can take back a go they entered by mistake.
import { doublePrecision, foreignKey, index, integer, primaryKey, text } from "drizzle-orm/pg-core";
import type { MatchMove } from "@topset/schema/challengeGames.ts";
import type { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** athlete_id's play in challenge_id. */
export const challengePlays = topset
  .table(
    "challenge_plays",
    {
      ...rowColumns(),
      challengeId: text("challenge_id").$type<ChallengeID>().notNull(),
      /** For push-ups, a hang or a deck, when they finished by their phone. */
      playedAt: instant("played_at").notNull(),
      kind: text("kind", { enum: ["throw", "call", "match", "letter", "add", "hang", "deck"] }).notNull(),
      /** Whom a ball was thrown to. */
      toId: text("to_id").$type<AthleteID>(),
      /** The set called, what was done in reps or seconds, and for a call the share of their best it was. */
      move: text("move").$type<MatchMove>(),
      amount: integer("amount"),
      share: doublePrecision("share"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.challengeId, table.playedAt] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.challengeId),
    ],
  )
  .enableRLS();
