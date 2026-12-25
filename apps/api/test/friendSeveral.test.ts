// A challenge with several friends: it starts with the first yes and the rest
// join while the invite is open, goes on without whoever leaves, is won by
// everyone level at the top, and stays off an app too old to show it.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import {
  acceptChallenge,
  declineChallenge,
  leaveChallenge,
  pauseChallenge,
} from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { PLAIN_CHALLENGE } from "./plainChallenge.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const LATER = "2026-12-17T12:00:00Z";
const AFTER_INVITES = "2026-12-19T12:00:00Z";
const AFTER_WEEK = "2026-12-22T12:00:00Z";

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

/** Ana with three friends who don't know each other. */
async function group() {
  const ana = await lifter("Ana Hart");
  const [ben, cy, dee] = [await lifter("Ben Oak"), await lifter("Cy Moss"), await lifter("Dee Lund")];
  const { code } = await getFriendLink(today(), ana);
  const added = await Promise.all([ben, cy, dee].map(async (who) => acceptFriendInvite(today(), who, code)));
  expect(added.some(isFailure)).toBe(false);
  return { ana, ben, cy, dee };
}

const spec = (friends: readonly Caller[], over: Partial<ChallengeSpec> = {}): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
  friend_ids: friends.map((friend) => friend.athleteId),
  exercise_id: null,
  weeks: null,
  starts: "now",
  ...PLAIN_CHALLENGE,
  ...over,
});

/** One of the lifter's seeded workouts again, on another day. */
async function trainOn(of: Caller, localDate: string) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  if (session === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const exercises = session.exercises.map((exercise) => ({
    ...exercise,
    id: newId("sex", SessionExerciseID),
    sets: exercise.sets.map((set) => ({ ...set, id: newId("set", SetID) })),
  }));
  const again = { ...session, id: newId("ses", SessionID), local_date: localDate, exercises };
  expect(await saveSession(today(), of, again)).toBeNull();
}

const names = (members: readonly { display_name: string; state: string }[] | undefined) =>
  (members ?? []).map((m) => `${m.display_name} ${m.state}`).toSorted();

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp({ ...database.deps, now: () => new Date(LATER) });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("a week with several friends", () => {
  it("starts with the first yes, takes the rest while it is open, and hides a no", async () => {
    const { ana, ben, cy, dee } = await group();
    const week = spec([ben, cy, dee]);
    expect(await startChallenge(today(), ana, week)).toBeNull();
    expect((await getChallenges(today(), ana)).invites.map((c) => c.several)).toEqual([true]);

    expect(await acceptChallenge(at("2026-12-16T12:00:00Z"), ben, week.id)).toBeNull();
    const [week1] = (await getChallenges(at("2026-12-16T12:00:00Z"), ana)).running;
    expect([week1?.starts_on, week1?.ends_on, week1?.can_pause]).toEqual(["2026-12-16", "2026-12-20", false]);

    expect(await declineChallenge(at(LATER), dee, week.id)).toBeNull();
    const asked = (await getChallenges(at(LATER), cy)).invites[0];
    // Friends of a friend by first name and initial.
    expect(names(asked?.members)).toEqual(["Ana Hart joined", "Ben O. joined", "Cy Moss invited", "Dee L. invited"]);
    expect(await acceptChallenge(at(LATER), cy, week.id)).toBeNull();
    const joined = (await getChallenges(at(LATER), ana)).running[0];
    expect(joined?.starts_on).toBe("2026-12-16");
    expect(names(joined?.members)).toEqual(["Ana Hart joined", "Ben Oak joined", "Cy Moss joined", "Dee Lund invited"]);

    const settled = (await getChallenges(at(AFTER_INVITES), ana)).running[0];
    expect(names(settled?.members)).toEqual(["Ana Hart joined", "Ben Oak joined", "Cy Moss joined"]);
  });

  it("goes to the side that pulled harder, counts for nobody's record, and can go again", async () => {
    const { ana, ben, cy } = await group();
    const week = spec([ben, cy]);
    expect(await startChallenge(today(), ana, week)).toBeNull();
    expect(await acceptChallenge(today(), ben, week.id)).toBeNull();
    expect(await acceptChallenge(today(), cy, week.id)).toBeNull();
    await trainOn(cy, "2026-12-16");
    const done = (await getChallenges(at(AFTER_WEEK), ana)).past;
    expect(done.map((r) => [r.kind, r.several, r.outcome])).toEqual([["week", true, "won"]]);
    const sides = done[0]?.members.map((m) => `${m.display_name} ${m.side} ${m.outcome}`);
    expect(sides).toEqual(["Cy Moss 0 won", "Ana Hart 0 won", "Ben Oak 1 lost"]);
    const page = await friendPage(at(AFTER_WEEK), ana, cy.athleteId);
    expect(isFailure(page) ? null : page.record).toEqual({ won: 0, lost: 0, tied: 0 });
    expect(await startChallenge(at(AFTER_WEEK), ana, spec([cy, ben], { rematch_of: week.id }))).toBeNull();
  });
});

describe("who is in it", () => {
  it("goes on without whoever leaves, and ends when nobody is left", async () => {
    const { ana, ben, cy } = await group();
    const week = spec([ben, cy]);
    expect(await startChallenge(today(), ana, week)).toBeNull();
    expect(await acceptChallenge(today(), ben, week.id)).toBeNull();
    expect(await acceptChallenge(today(), cy, week.id)).toBeNull();
    expect((await pauseChallenge(today(), ana, week.id))?.error.code).toBe("not_allowed");
    expect(await leaveChallenge(today(), ana, week.id)).toBeNull();
    expect((await getChallenges(today(), ana)).running).toEqual([]);
    expect(names((await getChallenges(today(), ben)).running[0]?.members)).toEqual(["Ben Oak joined", "Cy M. joined"]);
    expect((await getChallenges(at(AFTER_WEEK), ben)).past[0]?.members.length).toBe(2);
    expect((await getChallenges(at(AFTER_WEEK), ana)).past).toEqual([]);

    const alone = spec([ben, cy]);
    expect(await startChallenge(today(), ana, alone)).toBeNull();
    expect(await leaveChallenge(today(), ana, alone.id)).toBeNull();
    expect((await getChallenges(today(), ben)).invites).toEqual([]);
  });

  it("runs beside one with a single friend, but not twice with the same people", async () => {
    const { ana, ben, cy } = await group();
    expect(await startChallenge(today(), ana, spec([ben, cy]))).toBeNull();
    expect(await startChallenge(today(), ana, spec([ben]))).toBeNull();
    expect((await startChallenge(today(), ana, spec([cy, ben])))?.error.code).toBe("not_allowed");
    expect((await startChallenge(today(), ana, spec([ben])))?.error.code).toBe("not_allowed");
  });

  it("is left out for an app from before it", async () => {
    const { ana, ben, cy } = await group();
    const week = spec([ben, cy]);
    expect(await startChallenge(today(), ana, week)).toBeNull();
    const read = async (knows: string) => {
      const headers = { authorization: `Bearer ${devToken(ben.athleteId)}`, "X-Topset-Knows": knows };
      const answer = await fetch(`${served.url}/v1/friends/challenges`, { headers });
      expect(answer.status).toBe(200);
      return answer.text();
    };
    expect(await read("minutes,several")).toContain(week.id);
    expect(await read("minutes")).not.toContain(week.id);
  });
});

describe("one lift with several friends", () => {
  it("fixes everyone's start, whenever they join, and needs a lift everyone trains", async () => {
    const { ana, ben, cy } = await group();
    const lift = { kind: "duel", weeks: 4 } as const;
    const untrained = await startChallenge(today(), ana, spec([ben, cy], { ...lift, exercise_id: "dumbbell-curl" }));
    expect(untrained?.error.message).toMatch(/^You all need 3 workouts/u);

    const page = await friendPage(today(), ana, ben.athleteId);
    const shared = isFailure(page) ? undefined : page.lifts.find((l) => l.can_race);
    const duel = spec([ben, cy], { ...lift, exercise_id: shared?.exercise_id ?? null });
    expect(await startChallenge(today(), ana, duel)).toBeNull();
    expect(await acceptChallenge(today(), ben, duel.id)).toBeNull();
    expect(await acceptChallenge(at(LATER), cy, duel.id)).toBeNull();
    const members = (await getChallenges(at(LATER), ana)).running[0]?.members ?? [];
    expect(members.map((m) => [m.state, m.gain_pct])).toEqual([
      ["joined", 0],
      ["joined", 0],
      ["joined", 0],
    ]);
    expect(new Set(members.map((m) => m.level)).size).toBe(1);
  });
});
