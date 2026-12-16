// POST /v1/metrics and the service behind it: one source per provider, one
// value per external id, and readiness reads what arrives.
import type { MetricUpload } from "@topset/schema/body.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { dataSources, metrics } from "../src/db/metrics.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { saveMetrics } from "../src/services/metrics.ts";
import { readinessReport } from "../src/services/readiness.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athlete = { id: seededAthleteId(1), name: "Sam" };
const caller = userCaller(athlete.id);
const auth = { authorization: `Bearer ${devToken(athlete.id)}`, "content-type": "application/json" };

// Each test writes its own day, because the tests run in a random order;
// the readiness test writes today, 2026-12-15 in the seeded clock.
const hrv = (value: number, day = "2026-12-15"): MetricUpload => ({
  type: "hrv_ms",
  value,
  measured_at: `${day}T07:00:00Z`,
  local_date: day,
  external_id: `hrv_ms:${day}`,
});

async function rowsFor(externalId: string) {
  return database.deps.db
    .select({ value: metrics.value, rev: metrics.rev })
    .from(metrics)
    .where(and(eq(metrics.athleteId, athlete.id), eq(metrics.externalId, externalId)));
}

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("saveMetrics", () => {
  it("keeps one value per external id: a resend replaces it", async () => {
    await saveMetrics(database.deps, caller, { provider: "apple_health", metrics: [hrv(40, "2026-12-20")] });
    await saveMetrics(database.deps, caller, { provider: "apple_health", metrics: [hrv(44, "2026-12-20")] });
    expect(await rowsFor("hrv_ms:2026-12-20")).toEqual([{ value: 44, rev: 1 }]);
  });

  it("takes the last of two metrics with the same external id in one batch", async () => {
    await saveMetrics(database.deps, caller, {
      provider: "apple_health",
      metrics: [hrv(30, "2026-12-14"), hrv(31, "2026-12-14")],
    });
    expect((await rowsFor("hrv_ms:2026-12-14")).map((row) => row.value)).toEqual([31]);
  });

  it("uses the athlete's one Apple Health source and stamps its last sync", async () => {
    await saveMetrics(database.deps, caller, { provider: "apple_health", metrics: [hrv(45, "2026-12-12")] });
    const sources = await database.deps.db
      .select({ provider: dataSources.provider, lastSyncAt: dataSources.lastSyncAt })
      .from(dataSources)
      .where(eq(dataSources.athleteId, athlete.id));
    expect(sources).toEqual([{ provider: "apple_health", lastSyncAt: database.deps.now() }]);
  });

  it("feeds readiness: today's HRV moves today's HRV input", async () => {
    await saveMetrics(database.deps, caller, { provider: "apple_health", metrics: [hrv(200)] });
    const high = await readinessReport(database.deps, caller, { days: 1 });
    await saveMetrics(database.deps, caller, { provider: "apple_health", metrics: [hrv(1)] });
    const low = await readinessReport(database.deps, caller, { days: 1 });
    const delta = (report: typeof low) => report.today?.inputs.find((input) => input.metric === "hrv_ms")?.delta_pct;
    expect(delta(low) ?? 100).toBeLessThan(delta(high) ?? 0);
  });
});

describe("POST /v1/metrics", () => {
  it("stores a batch and answers 204", async () => {
    const body = JSON.stringify({ provider: "apple_health", metrics: [hrv(50, "2026-12-13")] });
    const response = await fetch(`${served.url}/v1/metrics`, { method: "POST", headers: auth, body });
    expect(response.status).toBe(204);
    expect((await rowsFor("hrv_ms:2026-12-13")).map((row) => row.value)).toEqual([50]);
  });

  it("answers an empty batch, or one from another provider, with 400", async () => {
    const batches = [
      { provider: "apple_health", metrics: [] },
      { provider: "whoop", metrics: [hrv(50)] },
    ];
    const responses = await Promise.all(
      batches.map((batch) =>
        fetch(`${served.url}/v1/metrics`, { method: "POST", headers: auth, body: JSON.stringify(batch) }),
      ),
    );
    expect(responses.map((response) => response.status)).toEqual([400, 400]);
  });
});
