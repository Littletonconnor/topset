// Shared setup for Home's end-to-end tests: two seeded lifters, a served app, and a clock that moves a second
// each time it is read, so "since you last asked" has an order.
import { afterAll, beforeAll, beforeEach } from "vitest";
import { InsightID } from "@topset/schema/ids.ts";
import { insights, suppressions } from "../src/db/home.ts";
import { devToken } from "../src/services/auth.ts";
import { writer } from "../src/services/caller.ts";
import type { Deps } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

export const sam = seededAthleteId(1);
export const ana = seededAthleteId(2);

export interface HomeWorld {
  database: TestDatabase;
  deps: Deps;
  served: Served;
}

let current: HomeWorld | undefined;

/** The suite's world, once beforeAll has built it. */
export function world(): HomeWorld {
  if (!current) {
    throw new Error("Home world used before beforeAll");
  }
  return current;
}

/** Registers the suite's hooks: seed, serve, and start each test with no live insights or suppressions. */
export function useHomeWorld(): void {
  let tick = 0;
  beforeAll(async () => {
    const database = await createTestDatabase();
    const deps = { ...database.deps, now: () => new Date(SEED_NOW.getTime() + (tick += 1000)) };
    await seedWeek3(database.deps, { id: sam, name: "Sam" });
    await seedWeek3(database.deps, { id: ana, name: "Ana" });
    current = { database, deps, served: await serveApp(deps) };
  });
  beforeEach(async () => {
    await world().database.deps.db.delete(suppressions);
    await world().database.deps.db.update(insights).set({ status: "resolved" });
  });
  afterAll(async () => {
    await world().served.close();
    await world().database.drop();
  });
}

/** A finding an AI posted before the tools for it went: old app builds still read and answer these. */
export async function finding(database: TestDatabase, athlete = sam): Promise<InsightID> {
  const connection = await connectAi(database.deps, athlete);
  const id = newId("ins", InsightID);
  await database.deps.db.insert(insights).values({
    id,
    ...writeMeta(connection, SEED_NOW),
    connectionId: writer(connection),
    author: "Claude",
    template: "trend",
    topic: { kind: "exercise", id: "back-squat" },
    lifecycle: { kind: "persistent" },
    headline: "Squat keeps climbing this block",
    figures: [],
    status: "active",
  });
  return id;
}

export async function as(athlete = sam, scopes?: Parameters<typeof connectAi>[2]) {
  return mcpAs(world().deps, await connectAi(world().deps, athlete, scopes));
}

export const url = (path: string) => `${world().served.url}${path}`;

export const lifter = (athlete = sam) => ({
  authorization: `Bearer ${devToken(athlete)}`,
  "content-type": "application/json",
});

/** The phone telling the server what the lifter did with an insight. */
export async function sendEvent(insightId: string, event: { kind: string; answer?: string }) {
  const body = { id: `${event.kind.slice(0, 3)}-${insightId}`, answer: null, at: "2026-12-15T19:00:00.000Z", ...event };
  return fetch(url(`/v1/insights/${insightId}/events`), {
    method: "POST",
    headers: lifter(),
    body: JSON.stringify(body),
  });
}
