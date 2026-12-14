import { describe, expect, test } from "vitest";
import { afterLastWarmup, nextSetLoad } from "../src/progression/inSession.ts";
import type { InSessionLoad, Kit, SetToSetInput } from "../src/progression/inSession.ts";
import { fixture } from "./loadFixture.ts";

interface WarmupCase {
  readonly name: string;
  readonly planned_lb: number;
  readonly warmup_rpe: number | null;
  readonly kit: Kit;
  readonly expected: InSessionLoad;
}

interface SetCase {
  readonly name: string;
  readonly input: SetToSetInput;
  readonly kit: Kit;
  readonly expected: InSessionLoad;
}

const doc = fixture("in-session") as {
  readonly warmup: readonly WarmupCase[];
  readonly set_to_set: readonly SetCase[];
};

describe("in-session.json", () => {
  test.each(doc.warmup)("warm-up: $name", (c) => {
    expect(afterLastWarmup(c.planned_lb, c.warmup_rpe, c.kit)).toEqual(c.expected);
  });
  test.each(doc.set_to_set)("set to set: $name", (c) => {
    expect(nextSetLoad(c.input, c.kit)).toEqual(c.expected);
  });
});
