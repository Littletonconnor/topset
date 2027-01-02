// Friends: each lifter's friend link, friendships (one row each
// way, so every read is the owner's), asks to be friends, blocks, reports to the developer,
// the sharing switches, and the cheers older apps gave. Row-level security
// with no policies keeps all of it out of Supabase's data API.
import { boolean, foreignKey, index, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import type { AthleteID, FriendReportID, SessionID } from "@topset/schema/ids.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

/** One live link per lifter; replacing it changes the code. */
export const friendLinks = topset
  .table(
    "friend_links",
    {
      ...rowColumns(),
      code: text("code").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      uniqueIndex().on(table.code),
    ],
  )
  .enableRLS();

/** A friendship, stored once for each side; athlete_id sees friend_id. */
export const friendships = topset
  .table(
    "friendships",
    {
      ...rowColumns(),
      friendId: text("friend_id").$type<AthleteID>().notNull(),
      /** The friend opened athlete_id's link, so athlete_id is the one to tell. */
      joinedYou: boolean("joined_you").notNull().default(false),
      /** The friend said yes when athlete_id asked, so athlete_id is the one to tell. */
      saidYes: boolean("said_yes").notNull().default(false),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.friendId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      foreignKey({ columns: [table.friendId], foreignColumns: [athletes.id] }),
      index().on(table.friendId),
    ],
  )
  .enableRLS();

/** athlete_id asked asked_id to be friends. Gone once they are; kept after a no, so it isn't asked again. */
export const friendRequests = topset
  .table(
    "friend_requests",
    {
      ...rowColumns(),
      askedId: text("asked_id").$type<AthleteID>().notNull(),
      /** When asked_id said no; athlete_id is never told. */
      declinedAt: instant("declined_at"),
      /** athlete_id found asked_id in Find people, not through a friend or a link. */
      fromList: boolean("from_list").notNull().default(false),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.askedId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      foreignKey({ columns: [table.askedId], foreignColumns: [athletes.id] }),
      index().on(table.askedId),
    ],
  )
  .enableRLS();

/** athlete_id blocked blocked_id: neither can add the other again. */
export const friendBlocks = topset
  .table(
    "friend_blocks",
    {
      ...rowColumns(),
      blockedId: text("blocked_id").$type<AthleteID>().notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.blockedId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.blockedId),
    ],
  )
  .enableRLS();

/** A report for the developer, read like feedback. */
export const friendReports = topset
  .table(
    "friend_reports",
    {
      id: text("id").$type<FriendReportID>().notNull(),
      ...rowColumns(),
      reportedId: text("reported_id").$type<AthleteID>().notNull(),
      reason: text("reason", { enum: ["name", "photo", "pretending", "spam", "other"] }).notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.createdAt, table.id),
    ],
  )
  .enableRLS();

/** Retired: nothing writes or reads it. Old rows leave with the friendship or the account. */
export const cheers = topset
  .table(
    "cheers",
    {
      ...rowColumns(),
      ownerId: text("owner_id").$type<AthleteID>().notNull(),
      sessionId: text("session_id").$type<SessionID>().notNull(),
      cheeredAt: instant("cheered_at").notNull(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.ownerId, table.sessionId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      index().on(table.ownerId, table.sessionId),
    ],
  )
  .enableRLS();

/** What every friend sees of athlete_id; no row reads as the defaults. */
export const friendSharing = topset
  .table(
    "friend_sharing",
    {
      ...rowColumns(),
      days: boolean("days").notNull(),
      workouts: boolean("workouts").notNull(),
      strength: boolean("strength").notNull(),
      weights: boolean("weights").notNull(),
      /** Null until the app has told athlete_id that friends of friends can find them. */
      friendsOfFriends: boolean("friends_of_friends"),
      /** Null until the app has told athlete_id that everyone can find them by name. */
      listed: boolean("listed"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
    ],
  )
  .enableRLS();
