// A game between three friends for the tests to play: Ana starts it, Ben then
// Cy join, and each can log a workout or read where it stands at any moment.
import type { Challenge, ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID, ExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { expect } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { SEED_NOW } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { PLAIN_CHALLENGE } from "./plainChallenge.ts";

/** Halfway through the game, and once it is over. */
export const WEDNESDAY = "2026-12-16T20:00:00Z";
export const AFTER = "2026-12-23T12:00:00Z";

type Database = Pick<TestDatabase, "deps">;

export const at = ({ deps }: Database, iso: string): Deps => ({ ...deps, now: () => new Date(iso) });
const START = SEED_NOW.toISOString();

async function lifter(database: Database, name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

/** Ana, Ben and Cy, both friends of Ana's. */
export async function threeFriends(database: Database) {
  const [ana, ben, cy] = await Promise.all(["Ana Hart", "Ben Oak", "Cy Moss"].map(async (n) => lifter(database, n)));
  if (ana === undefined || ben === undefined || cy === undefined) {
    throw new Error("Three were asked for");
  }
  const { code } = await getFriendLink(at(database, START), ana);
  await acceptFriendInvite(at(database, START), ben, code);
  await acceptFriendInvite(at(database, START), cy, code);
  return { ana, ben, cy };
}

/** A game with both friends from Tuesday 15 December to Monday 21. */
export const gameSpec = (kind: ChallengeSpec["kind"], friends: readonly Caller[]): ChallengeSpec => ({
  ...PLAIN_CHALLENGE,
  id: newId("chl", ChallengeID),
  kind,
  friend_ids: friends.map((friend) => friend.athleteId),
  exercise_id: null,
  weeks: null,
  starts: "dates",
  starts_on: "2026-12-15",
  ends_on: "2026-12-21",
});

/** One everyone has joined. */
export async function game(database: Database, kind: ChallengeSpec["kind"], over: Partial<ChallengeSpec> = {}) {
  const { ana, ben, cy } = await threeFriends(database);
  const spec = { ...gameSpec(kind, [ben, cy]), ...over };
  expect(await startChallenge(at(database, START), ana, spec)).toBeNull();
  expect(await acceptChallenge(at(database, "2026-12-15T13:00:00Z"), ben, spec.id)).toBeNull();
  expect(await acceptChallenge(at(database, "2026-12-15T14:00:00Z"), cy, spec.id)).toBeNull();
  return { ana, ben, cy, id: spec.id };
}

/** One of their seeded workouts again, an hour long. */
export async function lift(database: Database, who: Caller, iso: string): Promise<void> {
  const [first] = await listSessions(at(database, START), who, { from: "2026-12-01", to: "2026-12-31" });
  if (first === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const ended = new Date(Date.parse(iso) + 3_600_000).toISOString();
  const times = { local_date: iso.slice(0, 10), started_at: iso, ended_at: ended, paused_s: 0 };
  const session = { ...structuredClone(first), id: newId("ses", SessionID), ...times };
  for (const exercise of session.exercises) {
    exercise.id = newId("sex", SessionExerciseID);
    for (const set of exercise.sets) {
      set.id = newId("set", SetID);
    }
  }
  expect(await saveSession(at(database, ended), who, session)).toBeNull();
}

/** A workout on Wednesday 16 December of one exercise with one set. */
export async function logSet(
  database: Database,
  who: Caller,
  logged: { exercise: string; load_lb?: number; reps?: number; distance_m?: number; duration_s?: number },
): Promise<void> {
  const { exercise, ...set } = logged;
  const [first] = await listSessions(at(database, "2026-12-15T12:00:00Z"), who, {
    from: "2026-12-01",
    to: "2026-12-31",
  });
  const [entry] = first?.exercises ?? [];
  const [blankSet] = entry?.sets ?? [];
  if (first === undefined || entry === undefined || blankSet === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const times = {
    local_date: "2026-12-16",
    started_at: "2026-12-16T15:00:00.000Z",
    ended_at: "2026-12-16T16:00:00.000Z",
  };
  const blank = { load_lb: null, reps: null, rpe: null, distance_m: null, duration_s: null };
  const session = {
    ...structuredClone(first),
    ...times,
    id: newId("ses", SessionID),
    paused_s: 0,
    exercises: [
      {
        ...structuredClone(entry),
        id: newId("sex", SessionExerciseID),
        exercise_id: ExerciseID.parse(exercise),
        sets: [{ ...structuredClone(blankSet), type: "working" as const, id: newId("set", SetID), ...blank, ...set }],
      },
    ],
  };
  expect(await saveSession(at(database, times.ended_at), who, session)).toBeNull();
}

/** How it looks to someone at a moment. */
export async function seen(database: Database, iso: string, by: { who: Caller; id: ChallengeID }): Promise<Challenge> {
  const found = (await getChallenges(at(database, iso), by.who)).running.find((c) => c.id === by.id);
  if (found === undefined) {
    throw new Error("The game should be running");
  }
  return found;
}

/** Its last day and who won it, once it is over. */
export async function result(database: Database, by: { who: Caller; id: ChallengeID }) {
  const found = (await getChallenges(at(database, AFTER), by.who)).past.find((c) => c.challenge_id === by.id);
  const won = found?.members.flatMap((m) => (m.outcome === "won" ? [m.display_name] : []));
  return { to: found?.to ?? null, won: won?.toSorted() ?? null };
}
