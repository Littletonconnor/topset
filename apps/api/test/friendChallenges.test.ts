// Challenges: a week between two friends runs once both say yes, is stored
// once it is due with who won, earns the winner a trophy and moves the record
// on each friend's page, and its loser can ask for a rematch; a pause ends it with no result; two people run one
// of each kind at a time; a duel needs a lift both train hard.
import { Challenges } from "@topset/schema/challenges.ts";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge, declineChallenge, pauseChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { PLAIN_CHALLENGE } from "./plainChallenge.ts";

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function friends(): Promise<{ ana: Caller; ben: Caller }> {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(today(), ben);
  const added = await acceptFriendInvite(today(), ana, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return { ana, ben };
}

const spec = (over: Partial<ChallengeSpec> & Pick<ChallengeSpec, "friend_ids">): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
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
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises,
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a week between two friends", () => {
  it("waits for a yes, runs, and is stored once due with the winner's trophy and the record", async () => {
    const { ana, ben } = await friends();
    const week = spec({ friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, week)).toBeNull();
    expect(await startChallenge(today(), ana, week)).toBeNull();
    const waiting = Challenges.parse(await getChallenges(today(), ben));
    expect(waiting.invites.map((c) => [c.id, c.state])).toEqual([[week.id, "invited"]]);

    expect(await acceptChallenge(today(), ben, week.id)).toBeNull();
    const running = await getChallenges(today(), ana);
    expect(running.running.map((c) => [c.kind, c.starts_on, c.ends_on])).toEqual([
      ["week", "2026-12-15", "2026-12-20"],
    ]);
    expect(running.running[0]?.members.map((m) => m.display_name).toSorted()).toEqual(["Ana", "Ben"]);

    await trainOn(ana, "2026-12-16");
    const live = await getChallenges(at("2026-12-17T12:00:00Z"), ana);
    const mine = live.running[0]?.members.find((m) => m.me);
    expect([mine?.trained, (mine?.planned ?? 0) > 0]).toEqual([1, true]);
    expect(mine?.days).toEqual(["2026-12-16"]);
    const done = await getChallenges(at("2026-12-22T12:00:00Z"), ana);
    expect(done.running).toEqual([]);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["week", "won", ["week_won"]]]);
    expect(done.past[0]?.members.map((m) => [m.display_name, m.outcome, m.trained, m.days])).toEqual([
      ["Ana", "won", 1, ["2026-12-16"]],
      ["Ben", "lost", 0, []],
    ]);
    expect(done.trophies).toEqual([{ kind: "week_won", count: 1 }]);

    const fromBen = await friendPage(at("2026-12-22T12:00:00Z"), ben, ana.athleteId);
    expect(isFailure(fromBen) ? null : [fromBen.record, fromBen.trophies]).toEqual([
      { won: 0, lost: 1, tied: 0 },
      [{ kind: "week_won", count: 1 }],
    ]);
    const rematch = spec({ friend_ids: [ana.athleteId], rematch_of: week.id });
    expect(await startChallenge(at("2026-12-22T12:00:00Z"), ben, rematch)).toBeNull();
  });

  it("a second week can't start while one runs, and a pause ends it with no result", async () => {
    const { ana, ben } = await friends();
    const first = spec({ friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, first)).toBeNull();
    const second = await startChallenge(today(), ben, spec({ friend_ids: [ana.athleteId] }));
    expect(second?.error.code).toBe("not_allowed");

    expect(await acceptChallenge(today(), ben, first.id)).toBeNull();
    expect(await pauseChallenge(today(), ben, first.id)).toBeNull();
    expect((await pauseChallenge(today(), ana, first.id))?.error.code).toBe("not_allowed");
    const after = await getChallenges(at("2026-12-22T12:00:00Z"), ana);
    expect([after.running, after.past]).toEqual([[], []]);
  });
});

describe("invites", () => {
  it("an invite that ran out no longer blocks a new one", async () => {
    const { ana, ben } = await friends();
    expect(await startChallenge(today(), ana, spec({ friend_ids: [ben.athleteId] }))).toBeNull();
    const later = at("2026-12-19T12:00:00Z");
    expect(await startChallenge(later, ben, spec({ friend_ids: [ana.athleteId] }))).toBeNull();
  });

  it("a declined invite is gone for the one who declined", async () => {
    const { ana, ben } = await friends();
    const week = spec({ friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, week)).toBeNull();
    expect(await declineChallenge(today(), ben, week.id)).toBeNull();
    expect((await getChallenges(today(), ben)).invites).toEqual([]);
  });
});

describe("starting", () => {
  it("refuses a stranger, the wrong number of friends, a friend named twice, a duel on a lift without weight and a made-up rematch", async () => {
    const { ana, ben } = await friends();
    const stranger = await lifter("Cy");
    expect((await startChallenge(today(), ana, spec({ friend_ids: [stranger.athleteId] })))?.error.code).toBe(
      "not_found",
    );
    const two = spec({ kind: "both", friend_ids: [ben.athleteId, stranger.athleteId] });
    expect((await startChallenge(today(), ana, two))?.error.code).toBe("invalid_input");
    const twice = spec({ kind: "goal", friend_ids: [ben.athleteId, ben.athleteId] });
    expect((await startChallenge(today(), ana, twice))?.error.code).toBe("invalid_input");
    const pullUps = spec({ kind: "duel", friend_ids: [ben.athleteId], exercise_id: "pull-up", weeks: 4 });
    expect((await startChallenge(today(), ana, pullUps))?.error.code).toBe("not_allowed");
    const fakeRematch = spec({ friend_ids: [ben.athleteId], rematch_of: newId("chl", ChallengeID) });
    expect((await startChallenge(today(), ana, fakeRematch))?.error.code).toBe("invalid_input");
  });

  it("a duel on a lift neither trains is refused before the friend is asked", async () => {
    const { ana, ben } = await friends();
    const duel = spec({ kind: "duel", friend_ids: [ben.athleteId], exercise_id: "dumbbell-curl", weeks: 4 });
    expect((await startChallenge(today(), ana, duel))?.error.code).toBe("not_allowed");
    expect((await getChallenges(today(), ben)).invites).toEqual([]);
  });

  it("a fourth league can't be joined", async () => {
    const { ana, ben } = await friends();
    const cy = await lifter("Cy");
    const { code } = await getFriendLink(today(), cy);
    const added = await Promise.all([ana, ben].map(async (who) => acceptFriendInvite(today(), who, code)));
    expect(added.some(isFailure)).toBe(false);
    const leagues = [1, 2, 3].map(() => spec({ kind: "league", friend_ids: [ana.athleteId, cy.athleteId] }));
    const joined = await Promise.all(
      leagues.map(async (league) => [
        await startChallenge(today(), ben, league),
        await acceptChallenge(today(), ana, league.id),
      ]),
    );
    expect(joined.flat()).toEqual([null, null, null, null, null, null]);
    const fourth = spec({ kind: "league", friend_ids: [ana.athleteId, ben.athleteId] });
    expect(await startChallenge(today(), cy, fourth)).toBeNull();
    const refusal = await acceptChallenge(today(), ana, fourth.id);
    expect(refusal?.error.code).toBe("not_allowed");
    expect(refusal?.error.message).toBe("You're in 3 races already.");
  });
});
