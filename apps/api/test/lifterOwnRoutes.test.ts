// What a lifter adds that Topset doesn't list, through the phone's routes: a
// workout with their own exercise is measured by how that exercise is tracked,
// and their gym keeps equipment in their own words.
import { randomUUID } from "node:crypto";
import type { GymSpec } from "@topset/schema/athlete.ts";
import { Gym } from "@topset/schema/athlete.ts";
import { ExerciseID, GymID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
import { z } from "zod";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { getSetup } from "../src/services/setup.ts";
import type { Logger } from "../src/log.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { customExercise } from "./programUploads.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { ISSUER, fakeIssuer } from "./supabaseIssuer.ts";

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

it("a timed exercise of the lifter's own keeps its seconds as time", async () => {
  const hold = { ...customExercise("Garage Beam Hold"), tracking: "time" as const };
  expect((await call("PUT", `/v1/exercises/${hold.id}`, hold)).status).toBe(204);
  const listed = await call("GET", "/v1/sessions?from=2026-12-01&to=2026-12-31");
  const [first] = z.object({ sessions: z.array(Session) }).parse(await listed.json()).sessions;
  const exercise = first?.exercises[0];
  const set = exercise?.sets[0];
  if (first === undefined || exercise === undefined || set === undefined) {
    throw new Error("week3 seeds sessions with sets");
  }
  const id = newId("ses", SessionID);
  // An app build from before timed sets kept the seconds in reps.
  const timed = { ...set, id: newId("set", SetID), load_lb: null, reps: 45, rpe: null, planned: null };
  const session = {
    ...first,
    id,
    exercises: [{ ...exercise, id: newId("sex", SessionExerciseID), exercise_id: hold.id, sets: [timed] }],
  };
  expect((await call("PUT", `/v1/sessions/${id}`, session)).ok).toBe(true);
  const saved = Session.parse(await (await call("GET", `/v1/sessions/${id}`)).json());
  expect(saved.exercises[0]?.sets[0]).toMatchObject({ duration_s: 45, reps: null });
});

const barn = (): GymSpec => ({
  id: newId("gym", GymID),
  name: "Barn",
  is_default: true,
  bar_lb: 45,
  plates_lb: [45, 25],
  dumbbells: { min_lb: 5, max_lb: 50, step_lb: 5 },
  machine_step_lb: 5,
  equipment: ["barbell"],
});

it("a gym that arrives before its lifter's profile is asked for again, without an error report", async () => {
  // A real sign-in: the dev token only knows lifters who have a profile.
  const issuer = await fakeIssuer();
  const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
  const lines: { level: string; msg: string }[] = [];
  const logger: Logger = {
    log: (level, msg) => {
      lines.push({ level, msg });
    },
  };
  const live = await serveApp(database.deps, logger, { signIn: { mode: "supabase", verify } });
  const token = await issuer.sign({ sub: randomUUID() });
  const spec = barn();
  const reply = await fetch(`${live.url}/v1/gyms/${spec.id}`, {
    method: "PUT",
    headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
    body: JSON.stringify(spec),
  });
  await live.close();
  expect(reply.status).toBe(503);
  expect(await reply.json()).toMatchObject({ error: "profile_missing" });
  expect(lines).toContainEqual({ level: "warn", msg: "write before profile" });
  expect(lines.filter(({ level }) => level === "error")).toEqual([]);
});

it("a gym keeps the lifter's own equipment when an old phone leaves it out, and an AI reads it", async () => {
  const spec = barn();
  const named = { ...spec, own_equipment: ["Tractor pull rig"] };
  expect((await call("PUT", `/v1/gyms/${spec.id}`, named)).status).toBe(204);
  expect((await call("PUT", `/v1/gyms/${spec.id}`, spec)).status).toBe(204);
  const { gyms } = z.object({ gyms: z.array(Gym) }).parse(await (await call("GET", "/v1/gyms")).json());
  expect(gyms[0]).toMatchObject({ name: "Barn", own_equipment: ["Tractor pull rig"] });
  expect((await getSetup(database.deps, userCaller(athlete.id))).gym.own_equipment).toEqual(["Tractor pull rig"]);
});

it("a gym keeps the exercises the lifter took out when an old phone leaves them out", async () => {
  const spec = barn();
  const removed = [ExerciseID.parse("smith-machine-squat")];
  expect((await call("PUT", `/v1/gyms/${spec.id}`, { ...spec, removed_exercises: removed })).status).toBe(204);
  expect((await call("PUT", `/v1/gyms/${spec.id}`, spec)).status).toBe(204);
  const { gyms } = z.object({ gyms: z.array(Gym) }).parse(await (await call("GET", "/v1/gyms")).json());
  expect(gyms[0]).toMatchObject({ removed_exercises: removed });
  expect((await getSetup(database.deps, userCaller(athlete.id))).gym.removed_exercises).toEqual(removed);
});
