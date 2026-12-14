import { describe, expect, test } from "vitest";
import { bodyTrend } from "../src/bodyTrend.ts";
import type { BodyEntry, BodyTrend } from "../src/bodyTrend.ts";
import { fixture } from "./loadFixture.ts";

interface C {
  name: string;
  entries: BodyEntry[];
  expected: BodyTrend | null;
}

describe("body-trend.json", () => {
  test.each((fixture("body-trend") as { cases: C[] }).cases)("$name", (c) => {
    expect(bodyTrend(c.entries)).toEqual(c.expected);
  });
});

describe("bodyTrend", () => {
  test("a change reads the rounded averages, so the numbers a lifter sees add up", () => {
    const trend = bodyTrend([
      { local_date: "2026-11-15", value: 80.04 },
      { local_date: "2026-12-13", value: 79.96 },
    ]);
    expect(trend?.average_7d).toBe(80);
    expect(trend?.change_4w).toBe(0);
  });
});
