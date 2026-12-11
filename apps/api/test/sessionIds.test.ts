// A session sent with exercise or set ids that another session already has is
// refused with 409, so the phone can tell a bad upload from a server fault.
import { SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const headers = { authorization: `Bearer ${devToken(athlete.id)}`, "content-type": "application/json" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const call = async (method: string, path: string, body?: unknown) =>
  fetch(`${served.url}${path}`, { method, headers, ...(body === undefined ? {} : { body: JSON.stringify(body) }) });

async function seeded(): Promise<Session> {
  const response = await call("GET", "/v1/sessions?from=2026-12-01&to=2026-12-31");
  const [first] = z.object({ sessions: z.array(Session) }).parse(await response.json()).sessions;
  if (first === undefined) {
    throw new Error("week3 seeds sessions");
  }
  return first;
}

describe("ids a session reuses", () => {
  it("answers 409, not 500, when a new session reuses another session's exercise and set ids", async () => {
    const original = await seeded();
    const copy = { ...original, id: newId("ses", SessionID) };
    const response = await call("PUT", `/v1/sessions/${copy.id}`, copy);
    expect(response.status).toBe(409);
    expect(await response.json()).toMatchObject({ error: "not_allowed" });
  });

  it("answers 409 when one session repeats a set id", async () => {
    const original = await seeded();
    const [exercise] = original.exercises;
    const [set] = exercise?.sets ?? [];
    if (exercise === undefined || set === undefined) {
      throw new Error("week3 seeds sets");
    }
    const setId = newId("set", SetID);
    const repeated = {
      ...exercise,
      id: newId("sex", SessionExerciseID),
      sets: [
        { ...set, id: setId },
        { ...set, id: setId, position: 2 },
      ],
    };
    const copy = { ...original, id: newId("ses", SessionID), exercises: [repeated] };
    expect((await call("PUT", `/v1/sessions/${copy.id}`, copy)).status).toBe(409);
  });

  it("still lets a session be sent again under its own ids", async () => {
    const original = await seeded();
    expect((await call("PUT", `/v1/sessions/${original.id}`, original)).status).toBe(204);
  });
});
