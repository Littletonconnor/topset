// A race counts each lifter against their own plan: the one frozen when it
// began, or the running program's once that asks for more.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, expect, it } from "vitest";
import { challengePlans } from "../src/db/challenges.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const deps = (): Deps => ({ ...database.deps, now: () => SEED_NOW });

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function friends(): Promise<{ ana: Caller; ben: Caller }> {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(deps(), ben);
  await acceptFriendInvite(deps(), ana, code);
  return { ana, ben };
}

const spec = (friend: Caller): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
  friend_ids: [friend.athleteId],
  exercise_id: null,
  weeks: null,
  starts: "now",
  starts_on: null,
  ends_on: null,
  rematch_of: null,
  goal_m: null,
  target: null,
  load_lb: null,
  even: false,
  head_start: false,
  playing_for: null,
});

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

it("counts a program that grew since the week's plan was frozen, never one that shrank", async () => {
  const { ana, ben } = await friends();
  const week = spec(ben);
  expect(await startChallenge(deps(), ana, week)).toBeNull();
  expect(await acceptChallenge(deps(), ben, week.id)).toBeNull();
  const plannedNow = async () =>
    (await getChallenges(deps(), ana)).running[0]?.members.find((m) => m.me)?.planned ?? null;
  const freeze = async (planned: number) =>
    database.deps.db
      .update(challengePlans)
      .set({ planned })
      .where(and(eq(challengePlans.challengeId, week.id), eq(challengePlans.athleteId, ana.athleteId)));

  const program = await plannedNow();
  await freeze(1);
  expect(await plannedNow()).toBe(program);
  await freeze(6);
  expect(await plannedNow()).toBe(6);
});

it("counts sets beside days while the week runs, and keeps them on its result", async () => {
  const { ana, ben } = await friends();
  const week = spec(ben);
  expect(await startChallenge(deps(), ana, week)).toBeNull();
  expect(await acceptChallenge(deps(), ben, week.id)).toBeNull();
  const [running] = (await getChallenges(deps(), ana)).running;
  const sets = running?.members.map((m) => m.planned_sets) ?? [];
  expect([running?.members.map((m) => m.sets), sets.every((n) => (n ?? 0) > 0)]).toEqual([[0, 0], true]);
  const later = { ...database.deps, now: () => new Date("2026-12-22T12:00:00Z") };
  const [result] = (await getChallenges(later, ana)).past;
  expect(result?.members.map((m) => m.planned_sets)).toEqual(sets);
});
