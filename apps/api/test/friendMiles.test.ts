// Runs between friends: a weekly miles duel goes to whoever ran farther, or
// with "Even it out" to whoever ran more of their own usual week, earning the
// Miles won trophy and moving the record; a monthly miles goal is reached once
// the group's distance meets it, and Topset suggests one when none is given.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, CatalogExerciseID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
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

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const AFTER_WEEK = "2026-12-22T12:00:00Z";
const AFTER_MONTH = "2027-01-02T12:00:00Z";
const MILE = 1609.344;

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

const spec = (over: Partial<ChallengeSpec> & Pick<ChallengeSpec, "friend_ids" | "kind">): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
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
  ...over,
});

/** An outdoor run of `metres` on `localDate`, logged like the phone's Log a run. */
async function runOn(of: Caller, localDate: string, metres: number) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises: [
      {
        ...first,
        id: newId("sex", SessionExerciseID),
        exercise_id: CatalogExerciseID.parse("outdoor-run"),
        sets: [
          {
            ...set,
            id: newId("set", SetID),
            position: 1,
            type: "working",
            load_lb: null,
            reps: null,
            rpe: null,
            duration_s: Math.round(metres / 3),
            distance_m: metres,
            planned: null,
          },
        ],
      },
    ],
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a weekly miles duel", () => {
  it("goes to whoever ran farther, with the Miles won trophy and the record", async () => {
    const { ana, ben } = await friends();
    const duel = spec({ kind: "miles", friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, duel)).toBeNull();
    expect(await acceptChallenge(today(), ben, duel.id)).toBeNull();
    await runOn(ana, "2026-12-16", 8000);
    await runOn(ben, "2026-12-17", 5000);

    const running = await getChallenges(at("2026-12-18T12:00:00Z"), ana);
    expect(running.running.map((c) => [c.kind, c.ends_on, c.even])).toEqual([["miles", "2026-12-20", false]]);
    expect(running.running[0]?.members.map((m) => [m.display_name, m.metres])).toEqual([
      ["Ana", 8000],
      ["Ben", 5000],
    ]);

    const done = await getChallenges(at(AFTER_WEEK), ana);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["miles", "won", ["miles_won"]]]);
    const fromBen = await friendPage(at(AFTER_WEEK), ben, ana.athleteId);
    expect(isFailure(fromBen) ? null : [fromBen.record, fromBen.trophies]).toEqual([
      { won: 0, lost: 1, tied: 0 },
      [{ kind: "miles_won", count: 1 }],
    ]);
  });

  it("evened out, goes to whoever ran more of their own usual week", async () => {
    const { ana, ben } = await friends();
    // Ben usually runs 10 km a week; Ana has no runs, so she's evened against 5 km.
    await Promise.all(["2026-11-20", "2026-11-27", "2026-12-04", "2026-12-11"].map((day) => runOn(ben, day, 10_000)));
    const duel = spec({ kind: "miles", friend_ids: [ben.athleteId], even: true });
    expect(await startChallenge(today(), ana, duel)).toBeNull();
    expect(await acceptChallenge(today(), ben, duel.id)).toBeNull();
    await runOn(ana, "2026-12-16", 3000);
    await runOn(ben, "2026-12-17", 5000);

    const done = await getChallenges(at(AFTER_WEEK), ana);
    expect(done.past.map((r) => [r.kind, r.outcome])).toEqual([["miles", "won"]]);
    expect(done.past[0]?.members.map((m) => [m.display_name, m.metres, m.gain_pct])).toEqual([
      ["Ana", 3000, 60],
      ["Ben", 5000, 50],
    ]);
  });
});

describe("a monthly miles goal", () => {
  it("is reached once the group's distance meets it, and missed short of it", async () => {
    const { ana, ben } = await friends();
    const reached = spec({ kind: "miles_goal", friend_ids: [ben.athleteId], goal_m: 10_000 });
    expect(await startChallenge(today(), ana, reached)).toBeNull();
    expect(await acceptChallenge(today(), ben, reached.id)).toBeNull();
    await runOn(ana, "2026-12-16", 6000);
    await runOn(ben, "2026-12-28", 5000);

    const running = await getChallenges(today(), ben);
    expect(running.running.map((c) => [c.kind, c.ends_on, c.goal_m])).toEqual([["miles_goal", "2026-12-31", 10_000]]);

    const done = await getChallenges(at(AFTER_MONTH), ben);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([
      ["miles_goal", "won", ["miles_goal_reached"]],
    ]);
    // No ranking: the reader first, then by name, though Ana ran farther.
    expect(done.past[0]?.members.map((m) => [m.display_name, m.metres])).toEqual([
      ["Ben", 5000],
      ["Ana", 6000],
    ]);
  });

  it("is missed when the group runs short", async () => {
    const { ana, ben } = await friends();
    const missed = spec({ kind: "miles_goal", friend_ids: [ben.athleteId], goal_m: 50_000 });
    expect(await startChallenge(today(), ana, missed)).toBeNull();
    expect(await acceptChallenge(today(), ben, missed.id)).toBeNull();
    await runOn(ana, "2026-12-16", 6000);

    const done = await getChallenges(at(AFTER_MONTH), ana);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["miles_goal", "lost", []]]);
  });

  it("suggests 20 miles a member when nobody ran last month", async () => {
    const { ana, ben } = await friends();
    const suggested = spec({ kind: "miles_goal", friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, suggested)).toBeNull();
    const invited = await getChallenges(today(), ben);
    expect(invited.invites.map((c) => c.goal_m)).toEqual([40 * MILE]);
  });
});
