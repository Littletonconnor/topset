// The route sweep's cases for the profile routes: the lifter, settings, gyms
// and AI connections. Part of ROUTE_CASES in sweepRoutes.ts.
import { AthleteProfile, GymSpec, Settings, SettingsSpec } from "@topset/schema/athlete.ts";
import { AiConnection } from "@topset/schema/audit.ts";
import { AthleteID, GymID } from "@topset/schema/ids.ts";
import { ConnectionList, GymList, SavedReportList } from "@topset/schema/profileRoutes.ts";
import { getAthlete } from "../src/services/athletes.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { listGyms } from "../src/services/gyms.ts";
import { newId } from "../src/services/ids.ts";
import { getSettings } from "../src/services/settings.ts";
import { connectAi } from "./aiConnection.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

/** A fresh connection's id, for the routes that change or end one. */
async function connectionId(ctx: SweepContext): Promise<string> {
  const caller = await connectAi(ctx.deps, ctx.athleteId);
  if (caller.connection === null) {
    throw new Error("connectAi makes a connection");
  }
  return caller.connection.connectionId;
}

/** What the phone would send for one of the seeded rows: the row less the fields the server owns. */
async function seededSpecs(ctx: SweepContext) {
  const lifter = userCaller(ctx.athleteId);
  const [athlete, settings, [gym]] = await Promise.all([
    getAthlete(ctx.deps, lifter),
    getSettings(ctx.deps, lifter),
    listGyms(ctx.deps, lifter),
  ]);
  if (athlete === null || settings === null || gym === undefined) {
    throw new Error("week3 seeds an athlete, settings and a gym");
  }
  return { profile: AthleteProfile.parse(athlete), settings: SettingsSpec.parse(settings), gym: GymSpec.parse(gym) };
}

/** A delete of a whole week3 lifter, seeded fresh each call so the sweep's own lifter keeps their data. */
async function deleteOfFreshLifter(ctx: SweepContext, path: string): Promise<Request> {
  const id = newId("ath", AthleteID);
  await seedWeek3(ctx.deps, { id, name: "Deleted" });
  return new Request(`${ctx.url}${path}`, { method: "DELETE", headers: { authorization: `Bearer ${devToken(id)}` } });
}

const SWEPT_FEEDBACK = {
  id: "fbk_01JQ0000000000000000000001",
  body: "Sweep: the rest timer kept running.",
  app_version: "1.0 (1)",
  device: "iPhone17,1 · iOS 26.2",
  screen: "settings",
};

export const PROFILE_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "PUT /v1/me": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { profile } = await seededSpecs(ctx);
      const body = JSON.stringify({ ...profile, goal_note: "Swept." });
      return new Request(`${ctx.url}/v1/me`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "DELETE /v1/me": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => deleteOfFreshLifter(ctx, "/v1/me"),
  },
  "POST /v1/me/apple-revoke": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/me/apple-revoke`, {
        method: "POST",
        headers: json(ctx),
        body: JSON.stringify({ authorization_code: "c0de.sweep" }),
      }),
  },
  "DELETE /v1/me/data": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => deleteOfFreshLifter(ctx, "/v1/me/data"),
  },
  "GET /v1/settings": {
    budget: "mcp_read",
    status: 200,
    output: Settings,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/settings`, { headers: ctx.headers }),
  },
  "PUT /v1/settings": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { settings } = await seededSpecs(ctx);
      const body = JSON.stringify(settings);
      return new Request(`${ctx.url}/v1/settings`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "GET /v1/gyms": {
    budget: "mcp_read",
    status: 200,
    output: GymList.extend({ gyms: GymList.shape.gyms.min(1) }),
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/gyms`, { headers: ctx.headers }),
  },
  "PUT /v1/gyms/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { gym } = await seededSpecs(ctx);
      const copy = { ...gym, id: newId("gym", GymID), name: "Swept gym", is_default: false };
      return new Request(`${ctx.url}/v1/gyms/${copy.id}`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify(copy),
      });
    },
  },
  "DELETE /v1/gyms/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { gym } = await seededSpecs(ctx);
      const copy = { ...gym, id: newId("gym", GymID), name: "Gym to delete", is_default: false };
      await fetch(`${ctx.url}/v1/gyms/${copy.id}`, { method: "PUT", headers: json(ctx), body: JSON.stringify(copy) });
      return new Request(`${ctx.url}/v1/gyms/${copy.id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
  "GET /v1/connections": {
    budget: "mcp_read",
    status: 200,
    output: ConnectionList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/connections`, { headers: ctx.headers }),
  },
  "PUT /v1/connections/:id/preferences": {
    budget: "sync_push",
    status: 200,
    output: AiConnection,
    signedIn: true,
    make: async (ctx) => {
      const id = await connectionId(ctx);
      const body = JSON.stringify({ auto_accept: "session_adjustments", save_reports: true, shares_health: false });
      return new Request(`${ctx.url}/v1/connections/${id}/preferences`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "DELETE /v1/connections/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const id = await connectionId(ctx);
      return new Request(`${ctx.url}/v1/connections/${id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
  "GET /v1/reports": {
    budget: "mcp_read",
    status: 200,
    output: SavedReportList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/reports?since=2026-01-01T00:00:00Z`, { headers: ctx.headers }),
  },
  "PUT /v1/feedback/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    // One id: the timed calls are resends, which store it once.
    make: (ctx) => {
      const body = JSON.stringify({ ...SWEPT_FEEDBACK, sent_at: ctx.deps.now().toISOString() });
      return new Request(`${ctx.url}/v1/feedback/${SWEPT_FEEDBACK.id}`, { method: "PUT", headers: json(ctx), body });
    },
  },
};
