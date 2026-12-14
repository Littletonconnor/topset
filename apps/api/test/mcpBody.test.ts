// get_body over real MCP HTTP: the week3 lifter's weigh-ins and waist from
// Apple Health, an entry typed into Topset, a deleted one gone, and the same
// numbers in kilograms and centimetres for a lifter who reads kilograms.
import { GetBodyOutput } from "@topset/schema/mcp/readBody.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { settings } from "../src/db/settings.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { saveMetrics } from "../src/services/metrics.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const sam = { id: seededAthleteId(1), name: "Sam" };
const kim = { id: seededAthleteId(2), name: "Kim" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, sam);
  await seedWeek3(database.deps, kim);
  await database.deps.db.update(settings).set({ units: "kg" }).where(eq(settings.athleteId, kim.id));
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

async function body(who: typeof sam, args: object = {}) {
  const result = await mcpOverHttp(served.url, devToken(who.id)).call("get_body", args);
  expect(result.isError ?? false).toBe(false);
  return GetBodyOutput.parse(result.structuredContent);
}

const waist = (value: number, day: string, deleted?: boolean) => ({
  type: "waist_in" as const,
  value,
  measured_at: `${day}T13:00:00Z`,
  local_date: day,
  external_id: `waist_in:${day}`,
  ...(deleted === undefined ? {} : { deleted }),
});

describe("get_body", () => {
  it("leads with weight, then each measurement, with Topset's averages", async () => {
    const read = await body(sam);
    expect(read.units).toEqual({ weight: "lb", length: "in" });
    expect(read.series.map((one) => one.type)).toEqual(["bodyweight_lb", "waist_in"]);
    const [weight] = read.series;
    expect(weight?.latest.source).toBe("apple_health");
    expect(weight?.average_7d_display).toMatch(/^\d+(\.\d)? lb$/);
    expect(weight?.change_display).toMatch(/^down [\d.]+ lb in 4 weeks$/);
    expect(read.headline).toContain("7-day average");
  });

  it("shows an entry typed into Topset as Topset's, and drops one the lifter deleted", async () => {
    const caller = userCaller(sam.id);
    await saveMetrics(database.deps, caller, { provider: "manual", metrics: [waist(33.4, "2026-12-15")] });
    const added = (await body(sam)).series.find((one) => one.type === "waist_in");
    expect(added?.latest).toEqual({ date: "2026-12-15", value: 33.4, display: "33.4 in", source: "topset" });
    await saveMetrics(database.deps, caller, { provider: "manual", metrics: [waist(33.4, "2026-12-15", true)] });
    const after = (await body(sam)).series.find((one) => one.type === "waist_in");
    expect(after?.latest.date).not.toBe("2026-12-15");
  });

  it("never shows one lifter's entry to another", async () => {
    const before = (await body(sam)).series;
    await saveMetrics(database.deps, userCaller(kim.id), { provider: "manual", metrics: [waist(30, "2026-12-16")] });
    expect((await body(sam)).series).toEqual(before);
  });

  it("reads kilograms and centimetres for a lifter in kilograms", async () => {
    const read = await body(kim);
    expect(read.units).toEqual({ weight: "kg", length: "cm" });
    expect(read.series[0]?.latest.display).toMatch(/ kg$/);
    expect(read.series[1]?.latest.display).toMatch(/ cm$/);
  });

  it("keeps to the weeks asked for", async () => {
    const read = await body(sam, { weeks: 1 });
    expect(read.series[0]?.weeks).toHaveLength(1);
    expect(read.series[0]?.entries.every((entry) => entry.date >= "2026-12-14")).toBe(true);
  });
});
