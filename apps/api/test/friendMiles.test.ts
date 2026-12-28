// Runs between friends: a weekly miles duel goes to whoever ran farther, or
// with "Even it out" to whoever ran more of their own usual week, earning the
// Miles won trophy and moving the record.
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

describe("a finished miles duel", () => {
  it("names the winner once Sunday is over, still counts a run that syncs that morning, then never changes", async () => {
    const { ana, ben } = await friends();
    const duel = spec({ kind: "miles", friend_ids: [ben.athleteId] });
    expect(await startChallenge(today(), ana, duel)).toBeNull();
    expect(await acceptChallenge(today(), ben, duel.id)).toBeNull();
    await runOn(ana, "2026-12-16", 8000);
    await runOn(ben, "2026-12-17", 5000);
    const winner = async (iso: string) => {
      const [result] = (await getChallenges(at(iso), ana)).past;
      return result?.members.filter((m) => m.outcome === "won").map((m) => [m.display_name, m.metres]);
    };
    expect(await winner("2026-12-21T05:00:00Z")).toBeUndefined();
    // Seven in the morning after, as they open the app.
    expect(await winner("2026-12-21T13:00:00Z")).toEqual([["Ana", 8000]]);
    await runOn(ben, "2026-12-20", 6000);
    expect(await winner("2026-12-21T14:00:00Z")).toEqual([["Ben", 11_000]]);
    // Synced in time, though nobody looked until the result was final.
    await runOn(ana, "2026-12-20", 5000);
    expect(await winner("2026-12-22T12:00:00Z")).toEqual([["Ana", 13_000]]);
    await runOn(ben, "2026-12-20", 9000);
    expect(await winner("2026-12-23T12:00:00Z")).toEqual([["Ana", 13_000]]);
  });
});
