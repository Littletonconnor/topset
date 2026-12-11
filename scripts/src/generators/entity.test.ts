import { expect, test } from "vitest";
import { planEntity } from "./entity.ts";

const ids = 'export const SessionID = prefixedId("ses", "SessionID");';

test("writes the schema, fixtures and table, and registers the id and the schema", () => {
  const plan = planEntity("BodyMetric", "bm", ids);
  expect(plan.files.map((file) => file.path)).toEqual([
    "packages/schema/src/body-metric.ts",
    "packages/schema/fixtures/valid/BodyMetric/example.json",
    "packages/schema/fixtures/invalid/BodyMetric/foreign-id.json",
    "apps/api/src/db/body-metrics.ts",
  ]);
  expect(plan.files[3]?.content).toContain('export const bodyMetrics = topset\n  .table(\n    "body_metrics",');
  expect(plan.edits.map((edit) => edit.text)).toContain(
    'export const BodyMetricID = prefixedId("bm", "BodyMetricID");',
  );
  expect(plan.edits.map((edit) => edit.text)).toContain("  BodyMetric: bodymetric.BodyMetric,");
  expect(plan.migration).toBe("add_body_metrics");
});

test("refuses a name that is not PascalCase, a bad or taken prefix, or an id that exists", () => {
  expect(() => planEntity("body_metric", "bm", ids)).toThrow("is not PascalCase");
  expect(() => planEntity("BodyMetric", "BM", ids)).toThrow("is not an id prefix");
  expect(() => planEntity("BodyMetric", "ses", ids)).toThrow('"ses" is taken');
  expect(() => planEntity("Session", "sx", 'export const SessionID = prefixedId("ses"')).toThrow("already exists");
});
