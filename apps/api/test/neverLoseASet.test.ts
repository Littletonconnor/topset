// What the phone's outbox relies on to never lose or double a logged set: a
// session sent again replaces itself, a workout in progress is kept and listed
// so a new phone can bring it back, and nothing a lifter can type on the phone
// keeps a workout from saving.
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

const Page = z.object({ sessions: z.array(Session) });

async function listed(): Promise<Session[]> {
  const response = await call("GET", "/v1/sessions?from=2026-12-01&to=2026-12-31");
  return Page.parse(await response.json()).sessions;
}

async function stored(id: SessionID): Promise<Session | null> {
  const response = await call("GET", `/v1/sessions/${id}`);
  return response.status === 404 ? null : Session.parse(await response.json());
}

/** A new workout shaped like a seeded one, under fresh ids, as the phone makes them. */
async function newWorkout(sets: number): Promise<Session> {
  const [template] = await listed();
  const [exercise] = template?.exercises ?? [];
  const [set] = exercise?.sets ?? [];
  if (template === undefined || exercise === undefined || set === undefined) {
    throw new Error("week3 seeds sessions with sets");
  }
  const loggedSets = Array.from({ length: sets }, (_, index) => ({
    ...set,
    id: newId("set", SetID),
    position: index + 1,
  }));
  return {
    ...template,
    id: newId("ses", SessionID),
    local_date: "2026-12-16",
    status: "in_progress",
    ended_at: null,
    exercises: [{ ...exercise, id: newId("sex", SessionExerciseID), sets: loggedSets }],
  };
}

const setCount = (session: Session | null) =>
  session?.exercises.reduce((total, exercise) => total + exercise.sets.length, 0) ?? 0;

describe("never losing a logged set", () => {
  it("stores each set once when the phone sends the same workout again after a timeout", async () => {
    const workout = await newWorkout(3);
    expect((await call("PUT", `/v1/sessions/${workout.id}`, workout)).status).toBe(204);
    expect((await call("PUT", `/v1/sessions/${workout.id}`, workout)).status).toBe(204);
    expect(setCount(await stored(workout.id))).toBe(3);
  });

  it("lists a workout still in progress, so a phone signing in can bring it back", async () => {
    const workout = await newWorkout(2);
    await call("PUT", `/v1/sessions/${workout.id}`, workout);
    const found = (await listed()).find((session) => session.id === workout.id);
    expect(found?.status).toBe("in_progress");
    expect(setCount(found ?? null)).toBe(2);
  });

  it("keeps every set as a workout grows set by set and then finishes", async () => {
    const workout = await newWorkout(5);
    const [exercise] = workout.exercises;
    if (exercise === undefined) {
      throw new Error("newWorkout makes one exercise");
    }
    // One upload per logged set, in order, as the phone sends them.
    const statuses = await [1, 2, 3, 4, 5].reduce<Promise<number[]>>(async (sent, logged) => {
      const earlier = await sent;
      const sofar = { ...workout, exercises: [{ ...exercise, sets: exercise.sets.slice(0, logged) }] };
      return [...earlier, (await call("PUT", `/v1/sessions/${workout.id}`, sofar)).status];
    }, Promise.resolve([]));
    expect(statuses).toEqual([204, 204, 204, 204, 204]);
    const finished = { ...workout, status: "completed" as const, ended_at: "2026-12-16T19:00:00Z" };
    expect((await call("PUT", `/v1/sessions/${workout.id}`, finished)).status).toBe(204);
    const saved = await stored(workout.id);
    expect(saved?.status).toBe("completed");
    expect(setCount(saved)).toBe(5);
  });
});

describe("workouts the phone can make", () => {
  it("keeps two workouts logged the same day on two phones", async () => {
    const first = await newWorkout(2);
    const second = await newWorkout(3);
    await call("PUT", `/v1/sessions/${first.id}`, first);
    await call("PUT", `/v1/sessions/${second.id}`, second);
    expect(setCount(await stored(first.id))).toBe(2);
    expect(setCount(await stored(second.id))).toBe(3);
  });

  it("saves a long workout with a long note on a lift, as the phone allows", async () => {
    const workout = await newWorkout(40);
    const [exercise] = workout.exercises;
    if (exercise === undefined) {
      throw new Error("newWorkout makes one exercise");
    }
    const long = { ...workout, exercises: [{ ...exercise, note: "Kept the bar path tight. ".repeat(40) }] };
    expect((await call("PUT", `/v1/sessions/${long.id}`, long)).status).toBe(204);
    expect(setCount(await stored(long.id))).toBe(40);
  });

  it("stops listing a deleted workout, and brings it back if the phone sends it again", async () => {
    const workout = await newWorkout(2);
    await call("PUT", `/v1/sessions/${workout.id}`, workout);
    expect((await call("DELETE", `/v1/sessions/${workout.id}`)).status).toBe(204);
    expect((await listed()).some((session) => session.id === workout.id)).toBe(false);
    expect((await call("PUT", `/v1/sessions/${workout.id}`, workout)).status).toBe(204);
    expect(setCount(await stored(workout.id))).toBe(2);
  });
});

const save = async (workout: Session, base: string) =>
  call("PUT", `/v1/sessions/${workout.id}?base_rev=${base}`, workout);

/** The workout with only its first `count` sets. */
const cut = (workout: Session, count: number): Session => ({
  ...workout,
  exercises: workout.exercises.map((entry) => ({ ...entry, sets: entry.sets.slice(0, count) })),
});

describe("two phones changing one workout", () => {
  const Rev = z.object({ rev: z.number() });

  /** A stored workout of `sets` sets and the revision it is stored under. */
  async function storedWorkout(sets: number): Promise<{ workout: Session; rev: number }> {
    const workout = await newWorkout(sets);
    const { rev } = Rev.parse(await (await save(workout, "none")).json());
    return { workout, rev };
  }

  it("refuses a save made on an older copy, and keeps every set already stored", async () => {
    const { workout, rev } = await storedWorkout(3);
    const first = await save(workout, String(rev));
    expect(first.status).toBe(200);
    const second = await save(cut(workout, 1), String(rev));
    expect(second.status).toBe(412);
    expect(await second.json()).toMatchObject({ error: "stale_base" });
    expect(setCount(await stored(workout.id))).toBe(3);
    // Read again, it saves on the revision the read named.
    const now = await stored(workout.id);
    expect((await save(cut(workout, 2), String(now?.rev))).status).toBe(200);
    expect(setCount(await stored(workout.id))).toBe(2);
  });

  it("lets only one of two saves sent at once on the same copy through", async () => {
    const { workout, rev } = await storedWorkout(3);
    const answers = await Promise.all([save(workout, String(rev)), save(cut(workout, 2), String(rev))]);
    expect(answers.map((answer) => answer.status).toSorted((one, other) => one - other)).toEqual([200, 412]);
  });

  it("refuses a first save of a workout that is already stored", async () => {
    const { workout } = await storedWorkout(2);
    expect((await save(cut(workout, 1), "none")).status).toBe(412);
    expect((await save(cut(workout, 1), "any")).status).toBe(200);
  });

  it("brings back a workout the other phone deleted, whatever copy it was changed on", async () => {
    const { workout, rev } = await storedWorkout(2);
    await call("DELETE", `/v1/sessions/${workout.id}`);
    expect((await save(workout, String(rev))).status).toBe(200);
    expect(setCount(await stored(workout.id))).toBe(2);
  });

  it("answers 400 for a base that is no revision", async () => {
    const { workout } = await storedWorkout(1);
    expect((await save(workout, "latest")).status).toBe(400);
  });
});
