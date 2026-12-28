// Whether the lifter is on their free week, paying, or neither. Apple sells
// the subscription and signs every fact about it; the phone and Apple each
// send those signed facts, and the server answers with one plain state.
import { z } from "zod";
import { Instant } from "./primitives.ts";

export const MembershipPlan = z.enum(["yearly", "monthly"]);

/**
 * none: never subscribed. free: in a free period, the first week or a code's.
 * paying: a paid period. payment_failed: Apple couldn't charge them, and they
 * keep training until `until`. ended: the last period is over or was refunded.
 */
export const MembershipState = z.enum(["none", "free", "paying", "payment_failed", "ended"]);

/** GET /v1/membership */
export const Membership = z.object({
  state: MembershipState,
  plan: MembershipPlan.nullable(),
  /** When this period ends, or ended. */
  until: Instant.nullable(),
  /** Whether Apple charges for the next period when this one ends. */
  renews: z.boolean(),
});

/** A JSON Web Signature from Apple. Theirs run to a few thousand characters. */
const AppleSigned = z
  .string()
  .max(40_000)
  .regex(/^[\w-]+\.[\w-]+\.[\w-]*$/, "Expected a JSON Web Signature");

/** PUT /v1/membership: the subscription as StoreKit gave it to the phone, both parts still signed by Apple. */
export const MembershipProof = z.object({ transaction: AppleSigned, renewal: AppleSigned.nullable() });

/** POST /apple/notifications: what Apple sends when a subscription renews, fails, is refunded or ends. */
export const AppleNotification = z.object({ signedPayload: AppleSigned });

/** The schemas above that openapi.json names, for contract.ts. */
export const MEMBERSHIP_SCHEMAS = { Membership, MembershipPlan, MembershipState, MembershipProof };

export type Membership = z.infer<typeof Membership>;
export type MembershipPlan = z.infer<typeof MembershipPlan>;
export type MembershipProof = z.infer<typeof MembershipProof>;
