// The one request an open app makes each minute: every part as its own route
// sends it, nothing for a part that still reads the same, and never to an AI.
import { ExerciseID, LifterGoalID } from "@topset/schema/ids.ts";
import { Latest } from "@topset/schema/latest.ts";
import { LATEST_PARTS } from "@topset/schema/latestRoutes.ts";
import type { LatestPart } from "@topset/schema/latestRoutes.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import { putGoal } from "../src/services/homeLayout.ts";
import type { Caller } from "../src/services/caller.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { game } from "./playedGame.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const KNOWS = { "X-Topset-Knows": "minutes,several,games,feats" };
/** Each part's own route, asked as the app asked it before there was one for all of them. */
const OWN_ROUTES: Readonly<Record<LatestPart, string>> = {
  proposals: "/v1/proposals?status=all",
  connections: "/v1/connections",
  reports: "/v1/reports",
  goals: "/v1/goals",
  insights: "/v1/insights",
  friends: "/v1/friends",
  challenges: "/v1/friends/challenges",
  features: "/v1/features",
};
const GOAL = {
  id: LifterGoalID.parse("gol_01JQ0000000000000000000001"),
  target: { kind: "e1rm", exercise_id: ExerciseID.parse("deadlift"), load_lb: 315 },
  by: null,
  status: "active",
  reached_at: null,
} as const;
let database: TestDatabase;
let served: Served;
let ana: Caller;
let ben: Caller;

beforeAll(async () => {
  database = await createTestDatabase();
  ({ ana, ben } = await game(database, "ball"));
  await connectAi(database.deps, ana.athleteId);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const get = async (who: Caller, path: string, headers: Readonly<Record<string, string>> = KNOWS) =>
  fetch(`${served.url}${path}`, { headers: { authorization: `Bearer ${devToken(who.athleteId)}`, ...headers } });

const latest = async (who: Caller, held: Readonly<Record<string, string>> = {}) =>
  Latest.parse(await (await get(who, `/v1/latest?${new URLSearchParams(held).toString()}`)).json());

const tagsOf = (all: Latest) => Object.fromEntries(LATEST_PARTS.map((part) => [part, all[part].tag]));

describe("everything an open app keeps fresh", () => {
  it("is each part as its own route sends it", async () => {
    const all = await latest(ana);
    const own = await Promise.all(
      LATEST_PARTS.map(async (part): Promise<unknown> => (await get(ana, OWN_ROUTES[part])).json()),
    );
    expect(LATEST_PARTS.map((part) => all[part].value)).toEqual(own);
    expect(all.challenges.value?.running).toHaveLength(1);
  });

  it("leaves out what the phone already holds, and sends a part again once it changes", async () => {
    const first = await latest(ana);
    const second = await latest(ana, tagsOf(first));
    expect(tagsOf(second)).toEqual(tagsOf(first));
    expect(LATEST_PARTS.filter((part) => second[part].value !== null)).toEqual([]);

    await putGoal(database.deps, ana, GOAL);
    const third = await latest(ana, tagsOf(first));
    expect(LATEST_PARTS.filter((part) => third[part].value !== null)).toEqual(["goals"]);
  });

  it("never answers one lifter with another's", async () => {
    const held = tagsOf(await latest(ana));
    const bens = await latest(ben, held);
    expect(bens.friends.value?.people.find((person) => person.me)?.athlete_id).toBe(ben.athleteId);
    expect(bens.connections.value).toEqual({ connections: [] });
  });

  it("leaves challenges an older app can't read out of its answer", async () => {
    const all = Latest.parse(await (await get(ana, "/v1/latest", {})).json());
    expect(all.challenges.value?.running).toEqual([]);
  });

  it("refuses a tag the server never sent", async () => {
    expect((await get(ana, "/v1/latest?friends=yesterday")).status).toBe(400);
  });
});
