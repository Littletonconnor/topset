import { describe, expect, test } from "vitest";
import type { InSessionLoad, Kit } from "../src/progression/inSession.ts";
import { afterLayoff, offDayOffer } from "../src/progression/sessionStart.ts";
import { fixture } from "./loadFixture.ts";

interface LayoffCase {
  readonly name: string;
  readonly load_lb: number;
  readonly dates: { readonly last: string; readonly today: string; readonly age?: number };
  readonly kit: Kit;
  readonly expected: InSessionLoad;
}

interface OffDayCase {
  readonly name: string;
  readonly lift: { readonly planned_lb: number; readonly e1rm_lb: number };
  readonly first_set: { readonly load_lb: number; readonly reps: number; readonly rpe: number | null };
  readonly kit: Kit;
  readonly expected: InSessionLoad | null;
}

const doc = fixture("session-start") as {
  readonly layoff: readonly LayoffCase[];
  readonly off_day: readonly OffDayCase[];
};

describe("session-start.json", () => {
  test.each(doc.layoff)("layoff: $name", (c) => {
    expect(afterLayoff(c.load_lb, c.dates, c.kit)).toEqual(c.expected);
  });
  test.each(doc.off_day)("off day: $name", (c) => {
    expect(offDayOffer(c.lift, c.first_set, c.kit)).toEqual(c.expected);
  });
});
