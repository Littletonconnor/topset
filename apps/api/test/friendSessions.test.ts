// Friends' workouts kept in memory: read from the database once, and again the
// moment one is saved, deleted or moved, so nobody ever sees an old one.
import type { AthleteID } from "@topset/schema/ids.ts";
import { eq, sql } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { sessions } from "../src/db/sessions.ts";
import { addedToEvent, inRequest } from "../src/requestEvent.ts";
import type { Caller } from "../src/services/caller.ts";
import { dropOldest, keptSessions } from "../src/services/friendSessions.ts";
import { deleteSession } from "../src/services/logSession.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { logSet, threeFriends } from "./playedGame.ts";

const WINDOW = { from: "2026-06-15", to: "2026-12-17" };
let database: TestDatabase;
let ana: Caller;
let ben: Caller;
let cy: Caller;
let friendIds: AthleteID[];

beforeAll(async () => {
  database = await createTestDatabase();
  const friends = await threeFriends(database);
  ({ ana, ben, cy } = friends);
  friendIds = [ben.athleteId, cy.athleteId];
});

afterAll(async () => {
  await database.drop();
});

/** Ben's workouts as Ana's phone asks for them, and how many lifters' sets were read to answer. */
async function read(who: Caller = ana) {
  return inRequest("test", async () => {
    const kept = await keptSessions(database.deps, who, { ...WINDOW, friendIds });
    return { bens: kept.get(ben.athleteId) ?? [], lifters: addedToEvent().lifters_read };
  });
}

describe("friends' workouts", () => {
  it("are read once, whoever asks", async () => {
    // A new workout each, so nothing another test read still counts.
    await Promise.all([ana, ben, cy].map(async (who) => logSet(database, who, { exercise: "push-up", reps: 10 })));
    expect((await read()).lifters).toBe(3);
    expect((await read()).lifters).toBe(0);
    expect((await read(ben)).lifters).toBe(0);
  });

  it("are read once by requests that arrive together", async () => {
    await logSet(database, ben, { exercise: "push-up", reps: 20 });
    const all = await Promise.all([read(), read(), read()]);
    expect(new Set(all.map(({ bens }) => bens)).size).toBe(1);
  });

  it("are read again for the one lifter whose workout was saved, changed or deleted", async () => {
    const before = (await read()).bens.length;
    await logSet(database, ben, { exercise: "push-up", reps: 30 });
    const saved = await read();
    expect(saved).toMatchObject({ lifters: 1 });
    expect(saved.bens).toHaveLength(before + 1);

    const last = saved.bens.at(-1);
    const [row] = await database.deps.db
      .update(sessions)
      .set({ bodyweightLb: 181, rev: sql`${sessions.rev} + 1` })
      .where(eq(sessions.id, sql`${last?.id}`))
      .returning({ id: sessions.id });
    const changed = await read();
    expect(changed.lifters).toBe(1);
    expect(changed.bens.at(-1)?.bodyweight_lb).toBe(181);

    if (row === undefined) {
      throw new Error("the workout just read is stored");
    }
    await deleteSession(database.deps, ben, row.id);
    expect((await read()).bens).toHaveLength(before);
  });

  it("never include a lifter nobody asked for", async () => {
    const kept = await keptSessions(database.deps, ana, { ...WINDOW, friendIds: [] });
    expect([...kept.keys()]).toEqual([ana.athleteId]);
  });

  it("make room by dropping whoever was read longest ago, however many lifters that is", () => {
    const kept = new Map([ana, ben, cy].map((who, at) => [who.athleteId, { sets: [10, 200, 300][at] ?? 0 }]));
    dropOldest(kept, 510);
    expect(kept.size).toBe(3);
    dropOldest(kept, 500);
    expect([...kept.keys()]).toEqual([ben.athleteId, cy.athleteId]);
    dropOldest(kept, 100);
    expect(kept.size).toBe(0);
  });
});
