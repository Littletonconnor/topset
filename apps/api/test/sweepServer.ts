// The server the sweeps call: the whole app over real HTTP, a lifter three weeks in, and that lifter's AI.
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StreamableHTTPClientTransport } from "@modelcontextprotocol/sdk/client/streamableHttp.js";
import type { AthleteID } from "@topset/schema/ids.ts";
import { eq, sql } from "drizzle-orm";
import { expect } from "vitest";
import { z } from "zod";
import { aiConnections } from "../src/db/connections.ts";
import { insights } from "../src/db/home.ts";
import { idempotencyKeys } from "../src/db/idempotency.ts";
import { proposals } from "../src/db/proposals.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { Level } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { listSessions } from "../src/services/sessions.ts";
import { createTestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import type { SweepContext } from "./sweepCases.ts";
import { HOME_ROUTE_CASES } from "./sweepHomeRoutes.ts";
import { KEPT_ROUTE_CASES } from "./sweepKeptRoutes.ts";
import { PROFILE_ROUTE_CASES } from "./sweepProfileRoutes.ts";
import { ROUTE_CASES } from "./sweepRoutes.ts";

/** One case for every endpoint the app serves. */
export const ALL_ROUTE_CASES = {
  ...ROUTE_CASES,
  ...PROFILE_ROUTE_CASES,
  ...HOME_ROUTE_CASES,
  ...KEPT_ROUTE_CASES,
};

export interface Sweep {
  readonly served: Served;
  readonly ctx: SweepContext;
  readonly mcp: Client;
  /** The level of every line the server has logged. */
  readonly levels: Level[];
  /** Forgets the writes, reads, proposals and posts so far, so no limit refuses the next call. The clock stands still:
   * moved on instead, it would leave the day the cases name, and refusals would hide what they test. */
  readonly clearLimits: () => Promise<void>;
  /** Takes every AI finding off Home, which holds three, so the next one has room. */
  readonly clearHome: () => Promise<void>;
  readonly close: () => Promise<void>;
}

export async function openSweep(athlete: { readonly id: AthleteID; readonly name: string }): Promise<Sweep> {
  const database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  await database.deps.db.execute("analyze"); // autovacuum does this live; without it the planner guesses table sizes
  const levels: Level[] = [];
  const { deps } = database;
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
    clearLimits: async () => {
      await deps.db.delete(idempotencyKeys);
      await deps.db.update(aiConnections).set({ readsRefilledAt: null });
      await deps.db.update(proposals).set({ createdAt: sql`${proposals.createdAt} - interval '1 day'` });
      await deps.db.update(insights).set({ createdAt: sql`${insights.createdAt} - interval '1 day'` });
    },
    clearHome: async () => {
      await deps.db.update(insights).set({ status: "replaced" }).where(eq(insights.status, "active"));
    },
    close: async () => {
      await mcp.close();
      await served.close();
      await database.drop();
    },
  };
}
