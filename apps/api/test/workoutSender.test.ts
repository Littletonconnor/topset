// A shared workout's reader asks its sender to be friends: the link names them
// by first name only, never makes a friend by itself, and a block hides it.
import { WorkoutSender } from "@topset/schema/workoutSender.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Caller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { blockFriend } from "../src/services/friendBlocking.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { acceptAsk, askFriend } from "../src/services/friendRequests.ts";
import { isFailure } from "../src/services/failures.ts";
import { putWorkoutLink } from "../src/services/workoutLinks.ts";
import { askWorkoutSender, getWorkoutSender } from "../src/services/workoutSender.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { asksOf, befriend, codeOf, lifter } from "./friendCircle.ts";
import { lowerDay } from "./sharedLinkSpecs.ts";

let database: TestDatabase;
const deps = () => database.deps;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

/** Sam Lee's workout, sent under `code`, and Ana, who has never met Sam. */
async function sent(code: string): Promise<{ sam: Caller; ana: Caller }> {
  const [sam, ana] = [await lifter(deps(), "sam Lee"), await lifter(deps(), "Ana")];
  expect(await putWorkoutLink(deps(), sam, { code, spec: lowerDay() })).toBeNull();
  return { sam, ana };
}

const standing = async (reader: Caller, code: string) => {
  const sender = await getWorkoutSender(deps(), reader, code);
  return isFailure(sender) ? sender.error.code : WorkoutSender.parse(sender).standing;
};

describe("a shared workout's sender", () => {
  it("is asked, and nothing is shared before their yes", async () => {
    const { sam, ana } = await sent("SENT000001");
    expect(await getWorkoutSender(deps(), ana, "sent00000l")).toEqual({ first_name: "Sam", standing: "stranger" });
    expect(await askWorkoutSender(deps(), ana, "SENT000001")).toBeNull();
    expect(await askWorkoutSender(deps(), ana, "SENT000001")).toBeNull();
    expect(await standing(ana, "SENT000001")).toBe("asked");
    expect(await asksOf(deps(), sam)).toMatchObject([{ athlete_id: ana.athleteId, mutual: [] }]);
    expect(isFailure(await friendPage(deps(), ana, sam.athleteId))).toBe(true);
    expect(await acceptAsk(deps(), sam, ana.athleteId)).toBeNull();
    expect(await standing(ana, "SENT000001")).toBe("friend");
  });

  it("who already asked the reader is told yes", async () => {
    const { sam, ana } = await sent("SENT000002");
    await putWorkoutLink(deps(), ana, { code: "SENT000003", spec: lowerDay() });
    await askWorkoutSender(deps(), sam, "SENT000003");
    expect(await askWorkoutSender(deps(), ana, "SENT000002")).toBeNull();
    expect(await standing(ana, "SENT000002")).toBe("friend");
  });

  it("can't be asked by themselves, nor found by someone they blocked", async () => {
    const { sam, ana } = await sent("SENT000004");
    expect(await standing(sam, "SENT000004")).toBe("me");
    expect(codeOf(await askWorkoutSender(deps(), sam, "SENT000004"))).toBe("not_allowed");
    await befriend(deps(), sam, ana);
    await blockFriend(deps(), sam, ana.athleteId);
    expect(await standing(ana, "SENT000004")).toBe("not_found");
    expect(codeOf(await askWorkoutSender(deps(), ana, "SENT000004"))).toBe("not_found");
  });

  it("is gone with their account, and an id alone still asks nobody", async () => {
    const { sam, ana } = await sent("SENT000005");
    expect(codeOf(await askFriend(deps(), ana, sam.athleteId))).toBe("not_found");
    await deleteAccount(deps(), sam);
    expect(await standing(ana, "SENT000005")).toBe("not_found");
  });
});
