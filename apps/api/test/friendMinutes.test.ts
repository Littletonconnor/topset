// All cardio between two friends: a week of minutes that every kind of cardio
// adds to and lifting never does, won by whoever has the most, and kept from
// an app that is too old to read it.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, CatalogExerciseID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const AFTER_WEEK = "2026-12-22T12:00:00Z";

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

/** Ana and Ben, friends, with a week of all cardio on between them. */
async function racing(): Promise<{ ana: Caller; ben: Caller }> {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(today(), ben);
  const added = await acceptFriendInvite(today(), ana, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  const spec: ChallengeSpec = {
    id: newId("chl", ChallengeID),
    kind: "minutes",
    friend_ids: [ben.athleteId],
    exercise_id: null,
    weeks: null,
    starts: "this_week",
    starts_on: null,
    ends_on: null,
    rematch_of: null,
    goal_m: null,
    target: null,
    load_lb: null,
    even: false,
    head_start: false,
    playing_for: null,
  };
  expect(await startChallenge(today(), ana, spec)).toBeNull();
  expect(await acceptChallenge(today(), ben, spec.id)).toBeNull();
  return { ana, ben };
}

/** Cardio of one kind for `seconds`, with no distance, as the phone saves a class. */
async function cardioOn(of: Caller, localDate: string, piece: { exercise: string; seconds: number }) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const cardio = {
    ...set,
    id: newId("set", SetID),
    position: 1,
    type: "working" as const,
    load_lb: null,
    reps: null,
    rpe: null,
    duration_s: piece.seconds,
    distance_m: null,
    planned: null,
  };
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises: [
      {
        ...first,
        id: newId("sex", SessionExerciseID),
        exercise_id: CatalogExerciseID.parse(piece.exercise),
        sets: [cardio],
      },
    ],
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp({ ...database.deps, now: () => new Date(AFTER_WEEK) });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("a week of all cardio", () => {
  it("adds up every kind, leaves lifting out and goes to the most minutes", async () => {
    const { ana, ben } = await racing();
    await cardioOn(ana, "2026-12-15", { exercise: "spin-bike", seconds: 45 * 60 });
    await cardioOn(ana, "2026-12-16", { exercise: "swimming", seconds: 20 * 60 + 10 });
    await cardioOn(ben, "2026-12-16", { exercise: "outdoor-run", seconds: 50 * 60 });

    const running = await getChallenges(at("2026-12-18T12:00:00Z"), ana);
    expect(running.running.map((c) => [c.kind, c.starts_on, c.ends_on])).toEqual([
      ["minutes", "2026-12-14", "2026-12-20"],
    ]);
    expect(running.running[0]?.members.map((m) => [m.display_name, m.score, m.metres, m.planned])).toEqual([
      ["Ana", 65, null, null],
      ["Ben", 50, null, null],
    ]);

    const done = await getChallenges(at(AFTER_WEEK), ana);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["minutes", "won", ["cardio_won"]]]);
  });

  it("ties two who read the same whole minutes", async () => {
    const { ana, ben } = await racing();
    await cardioOn(ana, "2026-12-15", { exercise: "rowing-machine", seconds: 30 * 60 + 5 });
    await cardioOn(ben, "2026-12-16", { exercise: "stair-climber", seconds: 30 * 60 });
    const done = await getChallenges(at(AFTER_WEEK), ana);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["minutes", "tied", []]]);
  });

  it("is left out for an app from before it, on the list and on a friend's page", async () => {
    const { ana, ben } = await racing();
    await cardioOn(ana, "2026-12-15", { exercise: "spin-bike", seconds: 1800 });
    const read = async (path: string, knows: string | null) => {
      const headers = new Headers({ authorization: `Bearer ${devToken(ben.athleteId)}` });
      if (knows !== null) {
        headers.set("X-Topset-Knows", knows);
      }
      const answer = await fetch(`${served.url}/v1/friends/${path}`, { headers });
      expect(answer.status).toBe(200);
      return answer.text();
    };
    expect(await read("challenges", "minutes")).toContain('"kind":"minutes"');
    expect(await read("challenges", null)).not.toContain("minutes");
    expect(await read(ana.athleteId, "minutes")).toContain("cardio_won");
    expect(await read(ana.athleteId, null)).not.toContain("cardio_won");
  });
});
