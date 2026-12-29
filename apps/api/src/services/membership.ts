// The lifter's subscription, as Apple tells it. The phone sends what StoreKit
// gave it, and Apple sends each renewal, failed payment, refund and end. Both
// arrive signed, in any order, so the newest signed fact wins.
import { and, desc, eq, isNull, lte, ne, or } from "drizzle-orm";
import type { Membership, MembershipProof } from "@topset/schema/membership.ts";
import { athletes } from "../db/athletes.ts";
import type { Database } from "../db/client.ts";
import { subscriptions } from "../db/subscriptions.ts";
import type { AppStore, Notice, Purchase, Renewal } from "./appStore.ts";
import { athleteIdForUser } from "./auth.ts";
import { SYSTEM_ACTOR } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { freeAccessOf } from "./freeAccess.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { instantOrNull, writeMeta } from "./rows.ts";

type Row = typeof subscriptions.$inferSelect;
type Transaction = Parameters<Parameters<Database["transaction"]>[0]>[0];

/** What Apple signed about one subscription. */
export interface Subscription {
  readonly purchase: Purchase;
  readonly renewal: Renewal | null;
}

const NEVER: Membership = { state: "none", plan: null, until: null, renews: false };

/** Where one subscription stands now. */
function standing(row: Row, now: Date): Membership {
  const { plan, renews } = row;
  if (row.revokedAt !== null) {
    return { state: "ended", plan, until: row.revokedAt.toISOString(), renews: false };
  }
  if (now < row.expiresAt) {
    return { state: row.free ? "free" : "paying", plan, until: row.expiresAt.toISOString(), renews };
  }
  if (row.graceUntil !== null && now < row.graceUntil) {
    return { state: "payment_failed", plan, until: row.graceUntil.toISOString(), renews };
  }
  return { state: "ended", plan, until: row.expiresAt.toISOString(), renews: false };
}

/** The caller's membership: a subscription that still runs, else free access, else the last to end. */
export async function getMembership(deps: Deps, caller: Caller): Promise<Membership> {
  const rows = await deps.db
    .select()
    .from(subscriptions)
    .where(eq(subscriptions.athleteId, caller.athleteId))
    .orderBy(desc(subscriptions.expiresAt));
  const standings = rows.map((row) => standing(row, deps.now()));
  const running = standings.find(({ state }) => state !== "ended");
  if (running !== undefined) {
    return running;
  }
  const free = await freeAccessOf(deps, caller);
  if (free === null) {
    return standings[0] ?? NEVER;
  }
  const { until } = free;
  const ended = until !== null && until <= deps.now();
  return ended && standings[0] !== undefined
    ? standings[0]
    : { state: ended ? "ended" : "free", plan: null, until: instantOrNull(until), renews: false };
}

/** Stores the purchase for the owner unless a newer one is there. */
async function storePurchase(tx: Transaction, meta: ReturnType<typeof writeMeta>, purchase: Purchase): Promise<void> {
  const { account: _, ...facts } = purchase;
  await tx
    .insert(subscriptions)
    .values({ ...meta, ...facts })
    .onConflictDoUpdate({
      target: [subscriptions.athleteId, subscriptions.originalId],
      set: { ...facts, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
      setWhere: lte(subscriptions.signedAt, purchase.signedAt),
    });
}

/** Adds the renewal to its subscription unless a newer one is there. */
async function storeRenewal(tx: Transaction, meta: ReturnType<typeof writeMeta>, renewal: Renewal): Promise<void> {
  await tx
    .update(subscriptions)
    .set({
      renews: renewal.renews,
      graceUntil: renewal.graceUntil,
      renewalSignedAt: renewal.signedAt,
      updatedAt: meta.updatedAt,
      updatedBy: meta.updatedBy,
    })
    .where(
      and(
        eq(subscriptions.athleteId, meta.athleteId),
        eq(subscriptions.originalId, renewal.originalId),
        or(isNull(subscriptions.renewalSignedAt), lte(subscriptions.renewalSignedAt, renewal.signedAt)),
      ),
    );
}

/** What a phone's proof says, once Apple's signatures hold and both parts are about one subscription. */
export async function readProof(store: AppStore, proof: MembershipProof): Promise<Subscription | Failure> {
  const purchase = await store.purchase(proof.transaction);
  const renewal = proof.renewal === null ? null : await store.renewal(proof.renewal);
  if (purchase === null || (proof.renewal !== null && renewal?.originalId !== purchase.originalId)) {
    return failure("invalid_input", {
      message: "That isn't a Topset subscription from the App Store.",
      fix: "Send the subscription as StoreKit gave it.",
    });
  }
  return { purchase, renewal };
}

/**
 * Stores the subscription on the caller's phone. A subscription belongs to the
 * Apple Account that pays, so when it was another lifter's here, as after
 * starting again with a new account, it moves to this one: one subscription
 * never opens two accounts.
 */
export async function saveMembership(
  deps: Deps,
  caller: Caller,
  { purchase, renewal }: Subscription,
): Promise<Membership> {
  const meta = writeMeta(caller, deps.now());
  await deps.db.transaction(async (tx) => {
    await tx
      .update(subscriptions)
      .set({ athleteId: caller.athleteId })
      .where(and(eq(subscriptions.originalId, purchase.originalId), ne(subscriptions.athleteId, caller.athleteId)));
    await storePurchase(tx, meta, purchase);
    if (renewal !== null) {
      await storeRenewal(tx, meta, renewal);
    }
  });
  return getMembership(deps, caller);
}

/** Whose subscription it is: the lifter who holds it, else the account the app named to Apple, while it exists. */
async function ownerOf(tx: Transaction, purchase: Purchase) {
  const [held] = await tx
    .select({ athleteId: subscriptions.athleteId })
    .from(subscriptions)
    .where(eq(subscriptions.originalId, purchase.originalId));
  if (held !== undefined || purchase.account === null) {
    return held?.athleteId;
  }
  const [named] = await tx
    .select({ athleteId: athletes.id })
    .from(athletes)
    .where(eq(athletes.id, athleteIdForUser(purchase.account)));
  return named?.athleteId;
}

/**
 * Stores what Apple sent about one subscription. False when it is nobody's
 * here: a deleted account's, or one whose phone hasn't sent it yet and will.
 */
export async function applyAppleNotice(deps: Deps, { purchase, renewal }: Notice): Promise<boolean> {
  if (purchase === null) {
    return false;
  }
  return deps.db.transaction(async (tx) => {
    const athleteId = await ownerOf(tx, purchase);
    if (athleteId === undefined) {
      return false;
    }
    const meta = writeMeta({ athleteId, actor: SYSTEM_ACTOR, connection: null }, deps.now());
    await storePurchase(tx, meta, purchase);
    if (renewal !== null) {
      await storeRenewal(tx, meta, renewal);
    }
    return true;
  });
}
