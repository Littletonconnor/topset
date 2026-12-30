// A HIIT workout's rounds are kept with the account: its two rests, and moves
// done for time with a weight.
import { CatalogExerciseID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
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
const Page = z.object({ sessions: z.array(Session) });

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

/** A seeded workout made into one round of goblet squats, done for time. */
async function hiit(): Promise<Session> {
  const response = await fetch(`${served.url}/v1/sessions?from=2026-12-01&to=2026-12-31`, { headers });
  const [template] = Page.parse(await response.json()).sessions;
  const [exercise] = template?.exercises ?? [];
  const [set] = exercise?.sets ?? [];
  if (template === undefined || exercise === undefined || set === undefined) {
    throw new Error("week3 seeds sessions with sets");
  }
  const timed = { ...set, id: newId("set", SetID), load_lb: 35, reps: null, duration_s: 40, rpe: null };
  const squat = {
    ...exercise,
    id: newId("sex", SessionExerciseID),
    exercise_id: CatalogExerciseID.parse("goblet-squat"),
    circuit: { move_rest_s: 15, round_rest_s: 60 },
    sets: [timed],
  };
  return { ...template, id: newId("ses", SessionID), local_date: "2026-12-16", exercises: [squat] };
}

it("gives a HIIT workout back with its rests, and its moves with their weight and time", async () => {
  const workout = await hiit();
  const url = `${served.url}/v1/sessions/${workout.id}`;
  const sent = await fetch(url, { method: "PUT", headers, body: JSON.stringify(workout) });
  expect(sent.status).toBe(204);
  const [lift] = Session.parse(await (await fetch(url, { headers })).json()).exercises;
  expect(lift?.circuit).toEqual({ move_rest_s: 15, round_rest_s: 60 });
  expect(lift?.sets).toMatchObject([{ load_lb: 35, reps: null, duration_s: 40 }]);
});
