import { describe, expect, test } from "vitest";
import { bodyPace, bodyTarget } from "../src/bodyPace.ts";
import type { BodyDirection, BodyPace, BodyTarget } from "../src/bodyPace.ts";
import type { BodyEntry } from "../src/bodyTrend.ts";
import { fixture } from "./loadFixture.ts";

interface Choice {
  direction: BodyDirection;
  weight_lb: number;
  advanced: boolean;
}

interface Fixture {
  targets: (Choice & { expected: BodyTarget })[];
  cases: (Choice & { name: string; since: string; entries: BodyEntry[]; expected: BodyPace | null })[];
}

const doc = fixture("body-pace") as Fixture;

describe("body-pace.json", () => {
  test.each(doc.targets)("$direction at $weight_lb lb, advanced $advanced", (c) => {
    const target = bodyTarget(c.direction, c.weight_lb, c.advanced);
    expect(target.aim_lb_week).toBeCloseTo(c.expected.aim_lb_week, 9);
    expect(target.low_lb_week).toBeCloseTo(c.expected.low_lb_week, 9);
    expect(target.high_lb_week).toBeCloseTo(c.expected.high_lb_week, 9);
  });

  test.each(doc.cases)("$name", (c) => {
    const target = bodyTarget(c.direction, c.weight_lb, c.advanced);
    expect(bodyPace(c.entries.toReversed(), c.since, target)).toEqual(c.expected);
  });
});
