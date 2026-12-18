import { describe, expect, test } from "vitest";
import type { WilksScale } from "../src/wilks.ts";
import { wilksAgeGroup, wilksStanding } from "../src/wilksStanding.ts";
import type { WilksStanding } from "../src/wilksStanding.ts";
import { fixture } from "./loadFixture.ts";

interface C {
  name: string;
  score: number;
  scale: WilksScale;
  age: number | null;
  expected: WilksStanding;
}

describe("wilks-standing.json", () => {
  test.each((fixture("wilks-standing") as { cases: C[] }).cases)("$name", (c) => {
    expect(wilksStanding(c.score, c.scale, c.age)).toEqual(c.expected);
  });
});

describe("wilksStanding", () => {
  test("a higher score never stands lower", () => {
    for (const scale of ["men", "women"] as const) {
      let last = 0;
      for (let score = 50; score <= 600; score += 5) {
        const { percent } = wilksStanding(score, scale, 30);
        expect(percent).toBeGreaterThanOrEqual(last);
        last = percent;
      }
    }
  });

  test("every age from 14 has a group, oldest last", () => {
    expect(wilksAgeGroup(13)).toBeNull();
    expect(wilksAgeGroup(14)).toBe("14-18");
    expect(wilksAgeGroup(23)).toBe("19-23");
    expect(wilksAgeGroup(24)).toBe("24-39");
    expect(wilksAgeGroup(69)).toBe("60-69");
    expect(wilksAgeGroup(95)).toBe("70+");
  });
});
