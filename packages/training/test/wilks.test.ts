import { describe, expect, test } from "vitest";
import { wilks, wilksScale } from "../src/wilks.ts";
import type { WilksScale } from "../src/wilks.ts";
import { fixture } from "./loadFixture.ts";

interface C {
  name: string;
  total_lb: number;
  bodyweight_lb: number;
  scale: WilksScale;
  expected: number;
}

describe("wilks.json", () => {
  test.each((fixture("wilks") as { cases: C[] }).cases)("$name", (c) => {
    expect(wilks(c.total_lb, c.bodyweight_lb, c.scale)).toBe(c.expected);
  });
});

describe("wilksScale", () => {
  test("male and female pick a scale; anything else has none", () => {
    expect(wilksScale("male")).toBe("men");
    expect(wilksScale("female")).toBe("women");
    expect(wilksScale("other")).toBeNull();
    expect(wilksScale(null)).toBeNull();
  });
});

describe("wilks", () => {
  test("the lifts' shares add up to the total's score, give or take rounding", () => {
    const parts = [365, 255, 455].map((lb) => wilks(lb, 182.4, "men"));
    expect(Math.abs(parts.reduce((a, b) => a + b, 0) - wilks(1075, 182.4, "men"))).toBeLessThan(0.2);
  });
});
