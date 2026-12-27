import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { HARDER_LIFTS, startFromHarder } from "../src/progression/harderLift.ts";
import type { HarderLiftInput, HarderLiftStart } from "../src/progression/harderLift.ts";
import type { Kit } from "../src/progression/inSession.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly input: HarderLiftInput;
  readonly kit: Kit;
  readonly expected: HarderLiftStart | null;
}

const doc = fixture("harder-lift") as {
  readonly cases: readonly Case[];
};

describe("harder-lift.json", () => {
  test.each(doc.cases)("$name", (c) => {
    expect(startFromHarder(c.input, c.kit)).toEqual(c.expected);
  });
});

interface CatalogLift {
  readonly id: string;
  readonly loading_type: string;
  readonly laterality: string;
}

test("every pair is in the catalog and loaded the same way", () => {
  const { exercises } = JSON.parse(readFileSync(new URL("../../catalog/exercises.json", import.meta.url), "utf8")) as {
    readonly exercises: readonly CatalogLift[];
  };
  const how = (id: string) => {
    const lift = exercises.find((exercise) => exercise.id === id);
    return lift === undefined ? id : `${lift.loading_type} ${lift.laterality}`;
  };
  for (const [id, harder] of Object.entries(HARDER_LIFTS)) {
    expect(harder.map(how)).toEqual(harder.map(() => how(id)));
  }
});
