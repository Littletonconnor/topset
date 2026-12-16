import { describe, expect, test } from "vitest";
import { pace } from "../src/progression/pace.ts";
import type { Pace, PaceInput } from "../src/progression/pace.ts";
import { fixture } from "./loadFixture.ts";

interface PaceCase {
  readonly name: string;
  readonly input: PaceInput;
  readonly expected: Pace;
}

const doc = fixture("pace") as { readonly pace: readonly PaceCase[] };

describe("pace.json", () => {
  test("has cases", () => {
    expect(doc.pace.length).toBeGreaterThan(5);
  });
  test.each(doc.pace)("$name", (c) => {
    expect(pace(c.input)).toEqual(c.expected);
  });
});
