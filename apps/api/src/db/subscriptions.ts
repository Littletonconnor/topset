// What Apple says about each lifter's subscription, newest facts only. Apple
// signs the purchase and its renewal separately, so each has its own time.
// Row-level security with no policies keeps it out of Supabase's data API.
import { boolean, foreignKey, integer, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";
import type { MembershipPlan } from "@topset/schema/membership.ts";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";

export const subscriptions = topset
  .table(
    "subscriptions",
    {
      ...rowColumns(),
      /** Apple's id for the subscription, the same through every renewal. */
      originalId: text("original_id").notNull(),
      /** Production, or Sandbox for TestFlight and App Review, where nobody is charged. */
      environment: text("environment").notNull(),
      plan: text("plan").$type<MembershipPlan>().notNull(),
      expiresAt: instant("expires_at").notNull(),
      /** The period costs nothing: the first week, or a code's free months. */
      free: boolean("free").notNull(),
      /** Apple's kind of offer: 1 the first week, 3 a code. Null at the full price. */
      offerType: integer("offer_type"),
      /** The offer's name in App Store Connect, which tells one creator's deal from another's. */
      offerId: text("offer_id"),
      /** When Apple refunded it. */
      revokedAt: instant("revoked_at"),
      signedAt: instant("signed_at").notNull(),
      renews: boolean("renews").notNull().default(true),
      /** How long they keep access after a failed payment. */
      graceUntil: instant("grace_until"),
      renewalSignedAt: instant("renewal_signed_at"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.originalId] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      // One subscription belongs to one lifter at a time.
      uniqueIndex().on(table.originalId),
    ],
  )
  .enableRLS();
