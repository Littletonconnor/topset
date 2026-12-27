// The server the sweeps call: the whole app over real HTTP, a lifter three weeks in, and that lifter's AI.
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StreamableHTTPClientTransport } from "@modelcontextprotocol/sdk/client/streamableHttp.js";
import type { AthleteID } from "@topset/schema/ids.ts";
import { expect } from "vitest";
import { z } from "zod";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { Level } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { listSessions } from "../src/services/sessions.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import type { SweepContext } from "./sweepCases.ts";
import { HOME_ROUTE_CASES } from "./sweepHomeRoutes.ts";
import { PROFILE_ROUTE_CASES } from "./sweepProfileRoutes.ts";
import { ROUTE_CASES } from "./sweepRoutes.ts";

/** One case for every endpoint the app serves. */
export const ALL_ROUTE_CASES = { ...ROUTE_CASES, ...PROFILE_ROUTE_CASES, ...HOME_ROUTE_CASES };

export interface Sweep {
  readonly served: Served;
  readonly ctx: SweepContext;
  readonly mcp: Client;
  /** The level of every line the server has logged. */
  readonly levels: Level[];
  /** The clock stands still; this moves it on, so writes stay inside 10 a minute. */
  readonly passMinute: () => void;
  readonly close: () => Promise<void>;
}

export async function openSweep(athlete: { readonly id: AthleteID; readonly name: string }): Promise<Sweep> {
  const database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  await database.deps.db.execute("analyze"); // autovacuum does this live; without it the planner guesses table sizes
  let shiftMs = 0;
  const levels: Level[] = [];
  const deps = { ...database.deps, now: () => new Date(SEED_NOW.getTime() + shiftMs) };
  const served = await serveApp(
    deps,
    {
      log: (level) => {
        levels.push(level);
      },
    },
    { developers: [athlete.id] },
  );
  const [session] = await listSessions(database.deps, userCaller(athlete.id), { from: "2026-12-01", to: "2026-12-31" });
  if (session === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const mcp = new Client({ name: "sweep", version: "1" });
  const callTool = async (name: string, args: Readonly<Record<string, unknown>>) => {
    const result = await mcp.callTool({ name, arguments: args });
    expect(result.isError === true ? result.content : null, `Sweep setup: ${name}`).toBeNull();
    return z.record(z.string(), z.unknown()).parse(result.structuredContent);
  };
  const headers = { authorization: `Bearer ${devToken(athlete.id)}` };
  const ctx = { url: served.url, headers, session, callTool, deps, athleteId: athlete.id };
  await mcp.connect(new StreamableHTTPClientTransport(new URL(`${served.url}/v1`), { requestInit: { headers } }));
  return {
    served,
    ctx,
    mcp,
    levels,
    passMinute: () => {
      shiftMs += 61_000;
    },
    close: async () => {
      await mcp.close();
      await served.close();
      await database.drop();
    },
  };
}
