import { describe, expect, test } from "vitest";
import type { InSessionLoad, Kit } from "../src/progression/inSession.ts";
import { backOffLoad, backOffs, dayReading, liftReading, startForToday } from "../src/progression/todayReading.ts";
import type { BackOffPlan, DayReading, FirstSet, ReadLift } from "../src/progression/todayReading.ts";
import { fixture } from "./loadFixture.ts";

const doc = fixture("today-reading") as {
  readonly lift: readonly {
    readonly name: string;
    readonly set: FirstSet;
    readonly e1rm_lb: number | null;
    readonly offset?: number;
    readonly expected: number | null;
  }[];
  readonly day: readonly {
    readonly name: string;
    readonly lifts: readonly ReadLift[];
    readonly expected: DayReading;
  }[];
  readonly start: readonly {
    readonly name: string;
    readonly lift: { readonly planned_lb: number; readonly groups: readonly string[] };
    readonly day: DayReading;
    readonly kit: Kit;
    readonly expected: InSessionLoad;
  }[];
  readonly back_off: readonly {
    readonly name: string;
    readonly top: FirstSet;
    readonly plan: BackOffPlan;
    readonly kit: Kit;
    readonly expected: number;
  }[];
  readonly back_off_words: readonly {
    readonly name: string;
    readonly current_lb: number;
    readonly next_lb: number;
    readonly expected: InSessionLoad | null;
  }[];
};

describe("today-reading.json", () => {
  test.each(doc.lift)("lift: $name", (c) => {
    expect(liftReading(c.set, c.e1rm_lb, c.offset ?? 0)).toBe(c.expected);
  });
  test.each(doc.day)("day: $name", (c) => {
    expect(dayReading(c.lifts)).toEqual(c.expected);
  });
  test.each(doc.start)("start: $name", (c) => {
    expect(startForToday(c.lift, c.day, c.kit)).toEqual(c.expected);
  });
  test.each(doc.back_off)("back-off: $name", (c) => {
    expect(backOffLoad(c.top, c.plan, c.kit)).toBe(c.expected);
  });
  test.each(doc.back_off_words)("back-off words: $name", (c) => {
    expect(backOffs(c.current_lb, c.next_lb)).toEqual(c.expected);
  });
});
