import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { fullGear, missingGear } from "../src/gymGear.ts";
import type { GearItem } from "../src/gymGear.ts";
import { fixture } from "./loadFixture.ts";

interface Doc {
  readonly full: readonly { name: string; saved: string[]; has: string[]; lacks: string[] }[];
  readonly missing: readonly { name: string; needs: string[]; owned: string[]; expected: string[] }[];
}

const doc = fixture("gym-gear") as Doc;
const { sections } = JSON.parse(readFileSync(new URL("../../catalog/equipment.json", import.meta.url), "utf8")) as {
  sections: { items: GearItem[] }[];
};
const items = sections.flatMap((section) => section.items);

describe("gym-gear.json full", () => {
  test.each(doc.full)("$name", (c) => {
    const gear = fullGear(c.saved, items);
    expect(gear).toEqual(expect.arrayContaining(c.has));
    expect(gear.filter((item) => c.lacks.includes(item))).toEqual([]);
    expect(new Set(gear).size).toBe(gear.length);
  });
});

describe("gym-gear.json missing", () => {
  test.each(doc.missing)("$name", (c) => {
    expect(missingGear(c.needs, new Set(c.owned))).toEqual(c.expected);
  });
});
