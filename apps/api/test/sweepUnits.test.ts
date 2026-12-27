// Every MCP tool, for a lifter who reads kilograms: no sentence it sends back names a load in pounds.
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, expect, test } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { settings } from "../src/db/settings.ts";
import { TOOL_CASES } from "./sweepCases.ts";
import { openSweep } from "./sweepServer.ts";
import type { Sweep } from "./sweepServer.ts";

let sweep: Sweep;

beforeAll(async () => {
  const athlete = { id: seededAthleteId(1), name: "Sam" };
  sweep = await openSweep(athlete);
  await sweep.ctx.deps.db.update(settings).set({ units: "kg" }).where(eq(settings.athleteId, athlete.id));
});

afterAll(async () => {
  await sweep.close();
});

/** Every piece of text in a result that reads as a load in pounds, with where it is. */
function inPounds(value: unknown, path = ""): string[] {
  if (typeof value === "string") {
    return /\d ?(?:lbs?|pounds)\b/.test(value) ? [`${path}: ${value}`] : [];
  }
  return typeof value === "object" && value !== null
    ? Object.entries(value).flatMap(([key, child]) => inPounds(child, `${path}.${key}`))
    : [];
}

test.each(Object.entries(TOOL_CASES))("MCP tool %s answers a kilogram lifter in kilograms", async (name, tool) => {
  if (TOOLS.find((candidate) => candidate.name === name)?.readOnly !== true) {
    await sweep.clearLimits();
  }
  const prepared = (await tool.prepare?.(sweep.ctx)) ?? {};
  const result = await sweep.mcp.callTool({ name, arguments: tool.arguments(sweep.ctx, prepared) });
  expect(result.isError === true ? result.content : null).toBeNull();
  expect(inPounds(result.structuredContent)).toEqual([]);
});
