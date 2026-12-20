// Shared setup for the running club tests: a fresh database, lifters seeded three
// weeks in, friendships made through a friend link, and runs logged like the phone's Log a run.
import type { ClubSpec } from "@topset/schema/clubs.ts";
import { AthleteID, CatalogExerciseID, ClubID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, expect } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let current: TestDatabase | undefined;

/** Builds the suite's database before its tests and drops it after. Call once at a test file's top. */
export function useClubWorld(): void {
  beforeAll(async () => {
    current = await createTestDatabase();
  });
  afterAll(async () => {
    await current?.drop();
    current = undefined;
  });
}

function database(): TestDatabase {
  if (!current) {
    throw new Error("Club world used before beforeAll");
  }
  return current;
}

export const at = (iso: string): Deps => ({ ...database().deps, now: () => new Date(iso) });
export const today = (): Deps => at(SEED_NOW.toISOString());
export const LATER = "2026-12-19T12:00:00Z";
export const MILE = 1609.344;

export async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database().deps, { id, name });
  return userCaller(id);
}

export async function befriend(one: Caller, other: Caller): Promise<void> {
  const { code } = await getFriendLink(today(), other);
  const added = await acceptFriendInvite(today(), one, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
}

export const club = (friends: readonly Caller[]): ClubSpec => ({
  id: newId("clb", ClubID),
  name: "Dawn milers",
  friend_ids: friends.map((f) => f.athleteId),
});

/** An outdoor run of `metres` on `localDate`, logged like the phone's Log a run. */
export async function runOn(of: Caller, localDate: string, metres: number): Promise<void> {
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
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises: [{ ...exercise, sets: [{ ...run, rpe: null, duration_s: 1800, distance_m: metres, planned: null }] }],
  });
  expect(refused).toBeNull();
}
