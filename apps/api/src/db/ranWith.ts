// Ran with a friend (RFC 0030, part 10). The ask belongs to the runner who
// named the friend; the friend's answer and the run it links are kept on the
// same row, so removing it removes it from both runs. Row-level security
// with no policies keeps it out of Supabase's data API.
import { foreignKey, index, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import type { AthleteID, RanWithID, SessionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** athlete_id ran session_id with friend_id, if the friend says yes. */
export const ranWith = topset
  .table(
    "ran_with",
    {
      id: text("id").$type<RanWithID>().notNull(),
      ...rowColumns(),
      sessionId: text("session_id").$type<SessionID>().notNull(),
      friendId: text("friend_id").$type<AthleteID>().notNull(),
      state: text("state", { enum: ["asked", "yes", "no"] }).notNull(),
      /** The friend's run a yes linked, or the one it added. */
      friendSessionId: text("friend_session_id").$type<SessionID>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.id),
      uniqueIndex().on(table.athleteId, table.sessionId, table.friendId),
      index().on(table.friendId),
    ],
  )
  .enableRLS();
