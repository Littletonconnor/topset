// Ran with a friend: the runner names friends on a run; a yes links the
// friend's own run that started within 30 minutes, or adds one to their log
// with the same distance and time; the link shows on both runs and counts on
// the friend page; either can remove it; only friends can be named.
import { AthleteID, CatalogExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { RanWithID, SessionID as SessionIDType } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { askRanWith, getRunsTogether, removeRanWith, runNearby } from "../src/services/ranWith.ts";
import { answerRanWith } from "../src/services/ranWithAnswer.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const later = (): Deps => at("2026-12-17T12:00:00Z");

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function befriend(one: Caller, other: Caller) {
  const { code } = await getFriendLink(today(), other);
  const added = await acceptFriendInvite(today(), one, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
}

/** An outdoor run of `metres` on 16 Dec, started at `startedAt`. */
async function runAt(of: Caller, startedAt: string, metres: number): Promise<SessionIDType> {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const exercise = {
    ...first,
    id: newId("sex", SessionExerciseID),
    exercise_id: CatalogExerciseID.parse("outdoor-run"),
  };
  const run = { ...set, id: newId("set", SetID), position: 1, type: "working" as const, load_lb: null, reps: null };
  const id = newId("ses", SessionID);
  const refused = await saveSession(today(), of, {
    ...session,
    id,
    local_date: "2026-12-16",
    started_at: startedAt,
    ended_at: startedAt,
    exercises: [{ ...exercise, sets: [{ ...run, rpe: null, duration_s: 1800, distance_m: metres, planned: null }] }],
  });
  expect(refused).toBeNull();
  return id;
}

function askOf(together: { asks: readonly { id: RanWithID }[] }): RanWithID {
  const [ask] = together.asks;
  if (ask === undefined) {
    throw new Error("expected an ask");
  }
  return ask.id;
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("ran with a friend", () => {
  it("links the friend's run that started within 30 minutes once they say yes", async () => {
    const [ana, ben] = [await lifter("Ana Ruiz"), await lifter("Ben Cole")];
    await befriend(ana, ben);
    const mine = await runAt(ana, "2026-12-16T07:00:00Z", 5000);
    const theirs = await runAt(ben, "2026-12-16T07:10:00Z", 5100);
    expect(await runNearby(later(), ana, mine)).toEqual([ben.athleteId]);

    expect(await askRanWith(later(), ana, { sessionId: mine, friendIds: [ben.athleteId] })).toBeNull();
    expect(await askRanWith(later(), ana, { sessionId: mine, friendIds: [ben.athleteId] })).toBeNull();
    const asked = await getRunsTogether(later(), ben);
    expect(asked.asks.map((a) => [a.from_name, a.metres, a.seconds, a.match])).toEqual([
      ["Ana Ruiz", 5000, 1800, theirs],
    ]);
    expect((await getRunsTogether(later(), ana)).links.map((l) => [l.display_name, l.state])).toEqual([
      ["Ben Cole", "asked"],
    ]);

    expect(await answerRanWith(later(), ben, { id: askOf(asked), yes: true })).toBeNull();
    expect((await getRunsTogether(later(), ben)).links.map((l) => [l.session_id, l.display_name, l.state])).toEqual([
      [theirs, "Ana Ruiz", "together"],
    ]);
    const page = await friendPage(later(), ana, ben.athleteId);
    expect(isFailure(page) ? null : page.runs_together).toEqual({ runs: 1, metres: 5000 });
  });

  it("adds the run to a friend who logged none, and either can remove the link", async () => {
    const [ana, cam, dee] = [await lifter("Ana Ruiz"), await lifter("Cam Lee"), await lifter("Dee")];
    await befriend(ana, cam);
    const mine = await runAt(ana, "2026-12-16T07:00:00Z", 5000);
    const stranger = await askRanWith(later(), ana, { sessionId: mine, friendIds: [dee.athleteId] });
    expect(stranger?.error.code).toBe("not_found");
    expect(await askRanWith(later(), ana, { sessionId: mine, friendIds: [cam.athleteId] })).toBeNull();
    const asked = await getRunsTogether(later(), cam);
    expect(asked.asks.map((a) => a.match)).toEqual([null]);
    expect(await answerRanWith(later(), cam, { id: askOf(asked), yes: true })).toBeNull();

    const camRuns = await listSessions(later(), cam, { from: "2026-12-16", to: "2026-12-16" });
    const added = camRuns.flatMap((s) => s.exercises.filter((e) => e.exercise_id === "outdoor-run"));
    expect(added.flatMap((e) => e.sets.map((set) => [set.distance_m, set.duration_s]))).toEqual([[5000, 1800]]);
    expect(added.map((e) => e.run)).toEqual([null]);

    const [link] = (await getRunsTogether(later(), cam)).links;
    expect(link?.state).toBe("together");
    await removeRanWith(later(), cam, askOf({ asks: link === undefined ? [] : [link] }));
    expect((await getRunsTogether(later(), ana)).links).toEqual([]);
  });
});
