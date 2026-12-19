import { describe, expect, test } from "vitest";
import { partsLine, setStyle, styleText, wantsAnotherPart } from "../src/setStyle.ts";
import type { SchemeInput } from "../src/setStyle.ts";
import type { SetType } from "../src/types.ts";
import { fixture } from "./loadFixture.ts";

interface Fixture {
  readonly style_text: readonly { name: string; input: SchemeInput; expected: string | null }[];
  readonly parts: readonly {
    name: string;
    sets: { type: SetType; load_lb: number | null; reps: number | null; rpe: number | null }[];
    expected: string;
  }[];
  readonly another: readonly { name: string; input: SchemeInput; part_reps: number[]; expected: boolean }[];
}

const cases = fixture("set-style") as Fixture;

describe("set-style.json", () => {
  test.each(cases.style_text)("style text: $name", (c) => {
    expect(styleText(c.input)).toBe(c.expected);
  });
  test.each(cases.parts)("parts: $name", (c) => {
    expect(partsLine(c.sets)).toBe(c.expected);
  });
  test.each(cases.another)("another: $name", (c) => {
    const style = setStyle(c.input);
    expect(style).not.toBeNull();
    expect(style === null ? null : wantsAnotherPart(style, c.part_reps)).toBe(c.expected);
  });
});
