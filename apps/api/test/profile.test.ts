// The profile routes: what the phone sends about the lifter, their settings,
// gyms and AI connections, and what an AI then reads.
import { Athlete, Gym, Settings } from "@topset/schema/athlete.ts";
import type { AthleteProfile, GymSpec, SettingsSpec } from "@topset/schema/athlete.ts";
import { AiConnection } from "@topset/schema/audit.ts";
import { ExerciseID, GymID, SettingsID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { devToken } from "../src/services/auth.ts";
import { saveAthlete } from "../src/services/athletes.ts";
import { userCaller } from "../src/services/caller.ts";
import { connectionCaller } from "../src/services/connections.ts";
import { newId } from "../src/services/ids.ts";
import { getSetup } from "../src/services/setup.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const lifter = userCaller(athlete.id);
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

const profile: AthleteProfile = {
  display_name: "Sam",
  tz: "America/Chicago",
  experience: "advanced",
  goal: "strength",
  goal_note: "Squat 405",
  schedule: { days: ["mon", "tue", "thu", "fri"], session_minutes: 75 },
  constraints: [{ area: "left knee", note: "No deep lunges", since: null }],
  exercise_notes: [{ exercise_id: ExerciseID.parse("leg-press"), note: "Seat 4, feet high." }],
  bodyweight_lb: 190,
  birth_year: 1994,
  sex: null,
};

function gym(name: string, isDefault: boolean): GymSpec {
  return {
    id: newId("gym", GymID),
    name,
    is_default: isDefault,
    bar_lb: 45,
    plates_lb: [45, 25, 10, 5, 2.5],
    dumbbells: { min_lb: 5, max_lb: 80, step_lb: 5 },
    machine_step_lb: 10,
    equipment: ["barbell", "bench", "squat_rack", "dumbbell"],
  };
}

const settingsSpec: SettingsSpec = {
  id: newId("stg", SettingsID),
  rest_compound_s: 180,
  rest_accessory_s: 75,
  rest_autostart: true,
  rpe_prompt: "every",
  default_progression: { kind: "fixed" },
  steps_lb: { barbell: 10, dumbbell: 5, machine: 5, cable: 5 },
  suggest_warmups: true,
  show_last_time: true,
  keep_awake: false,
  appearance: "dark",
  units: "lb",
  haptics: "minimal",
  sounds: false,
  notify: {
    rest_done: true,
    ai_drafts: true,
    reminder: false,
    reminder_time: null,
    still_running: true,
    new_bests: true,
    weekly_summary: false,
    challenge_results: true,
  },
  live_activity: true,
};

describe("the lifter's profile", () => {
  it("replaces the profile, keeps notes an old phone leaves out, and an AI reads the week", async () => {
    expect((await call("PUT", "/v1/me", profile)).status).toBe(204);
    const read = Athlete.parse(await (await call("GET", "/v1/me")).json());
    expect(read).toMatchObject({ id: athlete.id, ...profile });
    expect(read.rev).toBeGreaterThan(0);
    expect((await call("PUT", "/v1/me", { ...profile, exercise_notes: undefined })).status).toBe(204);
    expect(Athlete.parse(await (await call("GET", "/v1/me")).json()).exercise_notes).toEqual(profile.exercise_notes);
    const twice = { ...profile, exercise_notes: Array(2).fill(profile.exercise_notes?.[0]) };
    expect((await call("PUT", "/v1/me", twice)).status).toBe(400);
  });

  it("refuses a partial profile", async () => {
    expect((await call("PUT", "/v1/me", { display_name: "Sam" })).status).toBe(400);
  });
});

describe("settings", () => {
  it("answers 404 before the phone sends any", async () => {
    const newcomer = seededAthleteId(2);
    await saveAthlete(database.deps, userCaller(newcomer), { ...profile, display_name: "Ana" });
    const empty = await fetch(`${served.url}/v1/settings`, {
      headers: { authorization: `Bearer ${devToken(newcomer)}` },
    });
    expect(empty.status).toBe(404);
  });

  it("keeps one row however many ids the phone sends, and the AI's setup follows it", async () => {
    const before = Settings.parse(await (await call("GET", "/v1/settings")).json());
    expect((await call("PUT", "/v1/settings", settingsSpec)).status).toBe(204);
    const reinstalled = { ...settingsSpec, id: newId("stg", SettingsID), rest_compound_s: 200, units: "kg" as const };
    expect((await call("PUT", "/v1/settings", reinstalled)).status).toBe(204);
    const read = Settings.parse(await (await call("GET", "/v1/settings")).json());
    expect(read).toMatchObject({ id: before.id, rest_compound_s: 200, units: "kg", sounds: false });
    const setup = await getSetup(database.deps, lifter);
    expect(setup.defaulted).not.toContain("settings");
    expect(setup.settings.default_progression).toEqual({ kind: "fixed" });
  });
});

describe("gyms", () => {
  it("lets one gym be the default at a time, and an AI loads for the default", async () => {
    const home = gym("Garage", true);
    const away = gym("Hotel gym", false);
    expect((await call("PUT", `/v1/gyms/${home.id}`, home)).status).toBe(204);
    expect((await call("PUT", `/v1/gyms/${away.id}`, away)).status).toBe(204);
    expect((await getSetup(database.deps, lifter)).gym.name).toBe("Garage");

    expect((await call("PUT", `/v1/gyms/${away.id}`, { ...away, is_default: true })).status).toBe(204);
    const { gyms } = z.object({ gyms: z.array(Gym) }).parse(await (await call("GET", "/v1/gyms")).json());
    expect(gyms.filter((entry) => entry.is_default).map((entry) => entry.name)).toEqual(["Hotel gym"]);
    expect(gyms[0]?.name).toBe("Hotel gym");
    expect((await getSetup(database.deps, lifter)).gym.name).toBe("Hotel gym");
  });

  it("refuses a gym whose id differs from the path", async () => {
    const spec = gym("Elsewhere", false);
    expect((await call("PUT", `/v1/gyms/${newId("gym", GymID)}`, spec)).status).toBe(400);
  });

  it("deletes a gym, and answers 404 for one it doesn't have", async () => {
    const spec = gym("Old gym", false);
    await call("PUT", `/v1/gyms/${spec.id}`, spec);
    expect((await call("DELETE", `/v1/gyms/${spec.id}`)).status).toBe(204);
    expect((await call("DELETE", `/v1/gyms/${spec.id}`)).status).toBe(404);
  });
});

describe("AI connections", () => {
  const Listed = z.object({ connections: z.array(AiConnection) });

  it("lists live connections and sets their switches", async () => {
    const claude = await connectAi(database.deps, athlete.id);
    const id = claude.connection?.connectionId ?? "";
    const { connections } = Listed.parse(await (await call("GET", "/v1/connections")).json());
    expect(connections.map((entry) => entry.id)).toContain(id);

    const preferences = { auto_accept: "session_adjustments", save_reports: false, shares_health: false };
    const updated = AiConnection.parse(
      await (await call("PUT", `/v1/connections/${id}/preferences`, preferences)).json(),
    );
    expect(updated).toMatchObject(preferences);
    const after = await connectionCaller(database.deps, lifter, updated.id);
    expect(after?.connection?.autoAccept).toBe("session_adjustments");
    expect(after?.connection?.scopes).not.toContain("health:read");
  });

  it("disconnects with DELETE, after which the AI is refused and no longer listed", async () => {
    const chatgpt = await connectAi(database.deps, athlete.id, { name: "ChatGPT" });
    const id = chatgpt.connection?.connectionId ?? "";
    expect((await call("DELETE", `/v1/connections/${id}`)).status).toBe(204);
    expect(await connectionCaller(database.deps, lifter, chatgpt.connection?.connectionId ?? never())).toBeNull();
    const { connections } = Listed.parse(await (await call("GET", "/v1/connections")).json());
    expect(connections.map((entry) => entry.id)).not.toContain(id);
    expect((await call("DELETE", `/v1/connections/${id}`)).status).toBe(404);
    const preferences = { auto_accept: "off", save_reports: true, shares_health: true };
    expect((await call("PUT", `/v1/connections/${id}/preferences`, preferences)).status).toBe(404);
  });
});

function never(): never {
  throw new Error("connectAi always makes a connection");
}
