import { describe, expect, test } from "vitest";
import type { CoachInput } from "../src/coachInput.ts";
import { coachSteady } from "../src/coachSteady.ts";
import type { CoachSteady } from "../src/coachSteady.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly input: CoachInput;
  readonly expected: CoachSteady | null;
}

const { coach_steady: cases } = fixture("coach-read") as { readonly coach_steady: readonly Case[] };

describe("coach_steady in coach-read.json", () => {
  test.each(cases)("$name", (c) => {
    expect(coachSteady(c.input)).toEqual(c.expected);
  });
});
