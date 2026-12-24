import { describe, expect, test } from "vitest";
import type { CoachAnswer } from "../src/coachAnswer.ts";
import type { CoachInput } from "../src/coachInput.ts";
import { coachRead } from "../src/coachRead.ts";
import { fixture } from "./loadFixture.ts";

interface Case {
  readonly name: string;
  readonly input: CoachInput;
  readonly expected: readonly CoachAnswer[];
}

const { coach_read: cases } = fixture("coach-read") as { readonly coach_read: readonly Case[] };

describe("coach-read.json", () => {
  test("has cases", () => {
    expect(cases.length).toBeGreaterThan(20);
  });
  test.each(cases)("$name", (c) => {
    expect(coachRead(c.input)).toEqual(c.expected);
  });
});
