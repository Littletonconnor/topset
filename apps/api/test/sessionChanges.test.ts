// What a phone hears since it last asked: a workout an AI logged for months
// ago, one deleted elsewhere, and nothing it was already told. No lifter hears
// about another's.
import { eq } from "drizzle-orm";
import { SessionID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import type { SessionChanges } from "@topset/schema/sessionChanges.ts";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { sessions } from "../src/db/sessions.ts";
import type { Deps } from "../src/services/caller.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { deleteSession, saveSession } from "../src/services/logSession.ts";
import { CHANGES_PAGE, markerNow, sessionChanges } from "../src/services/sessionChanges.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));
/** How many workouts week3 seeds. */
const SEEDED = 9;
let database: TestDatabase;

const later = (minutes: number): Deps => ({
  ...database.deps,
  now: () => new Date(database.deps.now().getTime() + minutes * 60_000),
});

async function read(deps: Deps, since?: string): Promise<SessionChanges> {
  const changes = await sessionChanges(deps, ana, since);
  if (changes === null) {
    throw new Error("The server refused its own marker");
  }
  return changes;
}

const seeded = async () => listSessions(database.deps, ana, { from: "2026-01-01", to: "2026-12-31" });

/** Two of the seed's workouts, the newest first. */
async function newestTwo(): Promise<[Session, Session]> {
  const [first, second] = await seeded();
  if (first === undefined || second === undefined) {
    throw new Error("week3 seeds nine workouts");
  }
  return [first, second];
}

/** An empty workout under a new id, on a day of the test's choosing. */
async function log(deps: Deps, localDate: string): Promise<SessionID> {
  const [like] = await newestTwo();
  const id = newId("ses", SessionID);
  expect(await saveSession(deps, ana, { ...like, id, local_date: localDate, exercises: [] })).toBeNull();
  return id;
}

beforeEach(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
  // Seeded rows carry the machine's own clock; the suite's stands at the seed's today.
  await database.deps.db.update(sessions).set({ updatedAt: new Date(database.deps.now().getTime() - 86_400_000) });
});

afterEach(async () => database.drop());

describe("a phone that asked before", () => {
  it("hears a workout logged for months ago, and only once", async () => {
    const since = markerNow(database.deps);
    const id = await log(later(5), "2026-02-02");
    const changes = await read(later(10), since);
    expect(changes.sessions.map((session) => session.id)).toEqual([id]);
    expect(changes.deleted).toEqual([]);
    expect((await read(later(20), changes.marker)).sessions).toEqual([]);
  });

  it("hears which workouts were deleted or thrown away elsewhere", async () => {
    const [first, second] = await newestTwo();
    const since = markerNow(database.deps);
    await deleteSession(later(5), ana, first.id);
    await saveSession(later(6), ana, { ...second, status: "discarded" });
    const changes = await read(later(10), since);
    expect(changes).toMatchObject({ sessions: [], deleted: [first.id, second.id] });
  });

  it("hears again a save stamped just before its last read, in case it landed just after", async () => {
    const { marker } = await read(later(10));
    const [slow] = await newestTwo();
    await database.deps.db
      .update(sessions)
      .set({ updatedAt: new Date(later(10).now().getTime() - 5000) })
      .where(eq(sessions.id, slow.id));
    expect((await read(later(11), marker)).sessions.map((session) => session.id)).toEqual([slow.id]);
  });
});

describe("a phone that never asked", () => {
  it("reads every workout a page at a time, and nothing about the ones already deleted", async () => {
    const [gone] = await newestTwo();
    await deleteSession(database.deps, ana, gone.id);
    await Array.from({ length: CHANGES_PAGE }).reduce<Promise<unknown>>(
      async (before) => before.then(async () => log(database.deps, "2026-03-03")),
      Promise.resolve(),
    );
    const first = await read(later(10));
    expect(first).toMatchObject({ more: true, deleted: [] });
    expect(first.sessions).toHaveLength(CHANGES_PAGE);
    // Deleted between the two pages, so this one it does hear about.
    const last = first.sessions[0]?.id ?? newId("ses", SessionID);
    await deleteSession(later(11), ana, last);
    const second = await read(later(13), first.marker);
    expect(second).toMatchObject({ more: false, deleted: [last] });
    const ids = new Set([...first.sessions, ...second.sessions].map((session) => session.id));
    expect(ids.size).toBe(CHANGES_PAGE + SEEDED - 1);
  });

  it("never hears about another lifter's, and is refused a marker the server didn't make", async () => {
    const [like] = await newestTwo();
    const mine = new Set((await seeded()).map((session) => session.id));
    await saveSession(later(5), ben, { ...like, id: newId("ses", SessionID), exercises: [] });
    const all = await read(later(10));
    expect(all.sessions.every((session) => mine.has(session.id))).toBe(true);
    expect(await sessionChanges(database.deps, ana, "made-up")).toBeNull();
  });
});
