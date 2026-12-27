import { describe, expect, test } from "vitest";
import { gainLb, gainPct, levelSet } from "../src/liftStrength.ts";
import type { LevelSet, StrengthDay } from "../src/liftStrength.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  name: string;
  today: string;
  days: StrengthDay[];
  level_set: LevelSet | null;
  gain_pct: number | null;
  gain_lb: number | null;
}

const { cases } = fixture("lift-strength") as { cases: Case[] };

describe("lift-strength.json", () => {
  test.each(cases)("$name", (c) => {
    expect(levelSet(c.days, c.today)).toEqual(c.level_set);
    expect(gainPct(c.days, c.today)).toBe(c.gain_pct);
    expect(gainLb(c.days, c.today)).toBe(c.gain_lb);
  });
});
