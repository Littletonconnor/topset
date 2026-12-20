// Running clubs (RFC 0030, part 10). The club row belongs to whoever made it;
// each member owns their own membership, and each month's goal belongs to
// the club's maker. A month's distance is summed from members' runs when
// read, so a run edited later still counts. Row-level security with no
// policies keeps all of it out of Supabase's data API.
import { date, doublePrecision, foreignKey, index, integer, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** A club, owned by the lifter who made it. */
export const clubs = topset
  .table(
    "clubs",
    {
      id: text("id").$type<ClubID>().notNull(),
      ...rowColumns(),
      name: text("name").notNull(),
      /** Set once three whole months pass with no runs: the club leaves every list. */
      closedOn: date("closed_on", { mode: "string" }),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.id),
    ],
  )
  .enableRLS();

/** athlete_id's place in club_id, the maker included. */
export const clubMembers = topset
  .table(
    "club_members",
    {
      ...rowColumns(),
      clubId: text("club_id").$type<ClubID>().notNull(),
      state: text("state", { enum: ["invited", "joined", "declined", "left"] }).notNull(),
      invitedBy: text("invited_by").$type<AthleteID>().notNull(),
      /** The inviter's local day of the latest invite; an invite left unanswered ends with the month after next. */
      invitedOn: date("invited_on", { mode: "string" }),
      /** Invites so far: after a Not now, the club may ask once more. */
      inviteCount: integer("invite_count").notNull().default(1),
      /** The member's local day of joining; their runs count from it. */
      joinedOn: date("joined_on", { mode: "string" }),
      /** The member's local day of leaving; their runs count up to it. */
      leftOn: date("left_on", { mode: "string" }),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.clubId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.clubId),
    ],
  )
  .enableRLS();

/** One month's goal for club_id, kept by the club's maker; made the first time the month is read. */
export const clubMonths = topset
  .table(
    "club_months",
    {
      ...rowColumns(),
      clubId: text("club_id").$type<ClubID>().notNull(),
      /** "2026-12". */
      month: text("month").notNull(),
      goalM: doublePrecision("goal_m").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.clubId, table.month] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.clubId, table.month),
    ],
  )
  .enableRLS();
