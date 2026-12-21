// A lifter in kilograms, over real MCP HTTP: get_athlete names the unit, display
// strings read kilograms, and every `_lb` field stays pounds. A lifter in pounds
// asking at the same moment still reads pounds.
import * as plan from "@topset/schema/mcp/readPlan.ts";
import * as training from "@topset/schema/mcp/readTraining.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { z } from "zod";
import { settings } from "../src/db/settings.ts";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const metric = { id: seededAthleteId(1), name: "Sam" };
const imperial = { id: seededAthleteId(2), name: "Alex" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, metric);
  await seedWeek3(database.deps, imperial);
  await database.deps.db.update(settings).set({ units: "kg" }).where(eq(settings.athleteId, metric.id));
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

type Lifter = typeof metric;

/** Calls a tool as the lifter's dev connection; it must succeed and match its contract. */
async function read<S extends z.ZodType>(who: Lifter, tool: { name: string; args?: unknown }, output: S) {
  const result = await mcpOverHttp(served.url, devToken(who.id)).call(tool.name, tool.args ?? {});
  expect(result.isError ?? false).toBe(false);
  return output.parse(result.structuredContent);
}

const athleteOf = async (who: Lifter) => read(who, { name: "get_athlete" }, plan.GetAthleteOutput);

const progress = async (who: Lifter) =>
  read(who, { name: "get_exercise_progress", args: { exercise_id: "back-squat" } }, training.GetExerciseProgressOutput);

describe("a lifter in kilograms", () => {
  it("get_athlete names the unit; gym numbers stay pounds", async () => {
    const [kg, lb] = await Promise.all([athleteOf(metric), athleteOf(imperial)]);
    expect(kg.athlete.units).toBe("kg");
    expect(lb.athlete.units).toBe("lb");
    expect(kg.gym.plates_lb).toEqual([45, 35, 25, 10, 5, 2.5]);
  });

  it("reads display strings in kilograms while a pound lifter asking at once reads pounds", async () => {
    const [kg, lb] = await Promise.all([progress(metric), progress(imperial)]);
    expect(lb.e1rm_by_week[0]).toEqual({ week_of: "2026-11-30", e1rm_lb: 349, best_set: "255 × 8 @ 7" });
    expect(kg.e1rm_by_week[0]).toEqual({ week_of: "2026-11-30", e1rm_lb: 349, best_set: "115.5 × 8 @ 7" });
    expect(kg.prs.e1rm?.display).toBe("Est. max 164");
    expect(kg.prs.e1rm?.value_lb).toBe(lb.prs.e1rm?.value_lb);
  });
});
