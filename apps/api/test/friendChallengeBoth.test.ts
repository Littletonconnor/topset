// A week together, from before 24 December 2026, is no longer played. One still
// in the database shows nowhere, can't be answered, and stops nothing else.
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
import { SYSTEM_ACTOR, userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { challengeMembers, challenges } from "../src/db/challenges.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

it("a week together left in the database shows nowhere and can't be answered", async () => {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(today(), ben);
  expect(isFailure(await acceptFriendInvite(today(), ana, code))).toBe(false);
  const id = newId("chl", ChallengeID);
  const row = { createdAt: SEED_NOW, updatedAt: SEED_NOW, createdBy: SYSTEM_ACTOR, updatedBy: SYSTEM_ACTOR };
  const span = { startsOn: "2026-12-01", endsOn: "2026-12-20" };
  await database.deps.db
    .insert(challenges)
    .values({ ...row, ...span, id, athleteId: ana.athleteId, kind: "both", starts: "now", invitedUntil: SEED_NOW });
  const member = { ...row, challengeId: id, state: "joined" as const };
  await database.deps.db.insert(challengeMembers).values([
    { ...member, athleteId: ana.athleteId },
    { ...member, athleteId: ben.athleteId },
  ]);
  const read = await getChallenges(today(), ana);
  expect([read.running, read.invites, read.past]).toEqual([[], [], []]);
  expect((await acceptChallenge(today(), ben, id))?.error.code).toBe("not_found");
  const page = await friendPage(today(), ben, ana.athleteId);
  expect(isFailure(page) ? null : page.record).toEqual({ won: 0, lost: 0, tied: 0 });
});
