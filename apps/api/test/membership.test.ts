// A subscription through its life, from the phone and from Apple, in any
// order: the free week, paying, a failed payment, a refund, the end. One
// lifter never sees or changes another's.
import { afterAll, beforeEach, describe, expect, it } from "vitest";
import { subscriptions } from "../src/db/subscriptions.ts";
import type { Notice } from "../src/services/appStore.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { userCaller } from "../src/services/caller.ts";
import { userIdForAthlete } from "../src/services/auth.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { isFailure } from "../src/services/failures.ts";
import { applyAppleNotice, getMembership, readProof, saveMembership } from "../src/services/membership.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { notification, renewal, testAppStore, transaction } from "./appleSigned.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));
const databases: TestDatabase[] = [];
let database: TestDatabase;

const NONE = { state: "none", plan: null, until: null, renews: false };
const day = (days: number): Date => new Date(database.deps.now().getTime() + days * 86_400_000);
const on = (days: number): Deps => ({ ...database.deps, now: () => day(days) });
const PAID = { offerType: undefined, offerDiscountType: undefined };

const week = (facts = {}) => transaction({ signed: day(0), expires: day(7) }, facts);
async function send(caller: Caller, signed: string, renewed: string | null = null) {
  const read = await readProof(testAppStore, { transaction: signed, renewal: renewed });
  return isFailure(read) ? read : saveMembership(database.deps, caller, read);
}

/** What Apple sends, stored. */
async function hear(kind: string, signedTransactionInfo: string, signedRenewalInfo?: string): Promise<boolean> {
  const notice: Notice | null = await testAppStore.notice(
    notification(kind, { signedTransactionInfo, signedRenewalInfo }),
  );
  if (notice === null) {
    throw new Error("the test App Store reads its own messages");
  }
  return applyAppleNotice(database.deps, notice);
}

beforeEach(async () => {
  database = await createTestDatabase();
  databases.push(database);
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => {
  await Promise.all(databases.map(async (each) => each.drop()));
});

describe("a subscription's life", () => {
  it("starts free, turns into paying when Apple renews it, and ends when it doesn't", async () => {
    expect(await getMembership(database.deps, ana)).toEqual(NONE);
    expect(await send(ana, week(), renewal(day(0)))).toEqual({
      state: "free",
      plan: "yearly",
      until: day(7).toISOString(),
      renews: true,
    });
    expect(await hear("DID_RENEW", transaction({ signed: day(7), expires: day(372) }, PAID))).toBe(true);
    expect(await getMembership(on(8), ana)).toMatchObject({ state: "paying", until: day(372).toISOString() });
    expect(await getMembership(on(373), ana)).toMatchObject({ state: "ended", renews: false });
  });

  it("keeps access after a failed payment until Apple's grace is over", async () => {
    await send(ana, week(), renewal(day(0)));
    await hear("DID_FAIL_TO_RENEW", week(), renewal(day(7), { gracePeriodExpiresDate: day(23).getTime() }));
    expect(await getMembership(on(10), ana)).toMatchObject({ state: "payment_failed", until: day(23).toISOString() });
    expect(await getMembership(on(24), ana)).toMatchObject({ state: "ended", until: day(7).toISOString() });
  });

  it("ends at once when Apple refunds it", async () => {
    await send(ana, transaction({ signed: day(0), expires: day(365) }, PAID));
    const refunded = { ...PAID, revocationDate: day(3).getTime() };
    await hear("REFUND", transaction({ signed: day(3), expires: day(365) }, refunded));
    expect(await getMembership(on(4), ana)).toMatchObject({ state: "ended", until: day(3).toISOString() });
  });

  it("keeps the newest facts when older ones arrive late", async () => {
    await send(ana, week(), renewal(day(0)));
    await hear("DID_RENEW", transaction({ signed: day(7), expires: day(372) }, PAID), renewal(day(7)));
    await send(ana, week(), renewal(day(1), { autoRenewStatus: 0 }));
    expect(await getMembership(on(8), ana)).toMatchObject({ state: "paying", renews: true });
  });

  it("gives the one that runs when an older one ended", async () => {
    await send(ana, transaction({ signed: day(-40), expires: day(-10) }, { originalTransactionId: "1" }));
    expect(await getMembership(database.deps, ana)).toMatchObject({ state: "ended" });
    await send(ana, week());
    expect(await getMembership(database.deps, ana)).toMatchObject({ state: "free" });
  });
});

describe("what is refused", () => {
  it("stores nothing Apple didn't sign for Topset, nor a renewal of something else", async () => {
    expect(isFailure(await send(ana, week({ bundleId: "com.other" })))).toBe(true);
    expect(isFailure(await send(ana, week(), renewal(day(0), { originalTransactionId: "9" })))).toBe(true);
    expect(await database.deps.db.select().from(subscriptions)).toEqual([]);
  });
});

describe("whose it is", () => {
  it("is never another lifter's to read or change", async () => {
    await send(ana, week());
    expect(await getMembership(database.deps, ben)).toEqual(NONE);
    await send(ben, week({ originalTransactionId: "2000000000000002" }), null);
    expect(await getMembership(database.deps, ana)).toMatchObject({ state: "free" });
  });

  it("moves with the Apple Account that pays, and never opens two accounts", async () => {
    await send(ana, week());
    await send(ben, week());
    expect(await getMembership(database.deps, ben)).toMatchObject({ state: "free" });
    expect(await getMembership(database.deps, ana)).toEqual(NONE);
  });

  it("is found from the account the app named when Apple speaks first", async () => {
    expect(await hear("SUBSCRIBED", week({ appAccountToken: userIdForAthlete(ana.athleteId) }))).toBe(true);
    expect(await getMembership(database.deps, ana)).toMatchObject({ state: "free" });
  });

  it("is nobody's when no account is named, or the account was deleted", async () => {
    expect(await hear("SUBSCRIBED", week())).toBe(false);
    await send(ana, week());
    await deleteAccount(database.deps, ana);
    expect(await hear("DID_RENEW", week({ appAccountToken: userIdForAthlete(ana.athleteId) }))).toBe(false);
    expect(await database.deps.db.select().from(subscriptions)).toEqual([]);
  });
});
