import { describe, expect, test } from "vitest";
import { nextSetLoad } from "../src/progression/inSession.ts";
import type { InSessionLoad, Kit, SetToSetInput } from "../src/progression/inSession.ts";
import { fixture } from "./loadFixture.ts";

interface SetCase {
  readonly name: string;
  readonly input: SetToSetInput;
  readonly kit: Kit;
  readonly expected: InSessionLoad;
}

const doc = fixture("in-session") as {
  readonly set_to_set: readonly SetCase[];
};

describe("in-session.json", () => {
  test.each(doc.set_to_set)("set to set: $name", (c) => {
    expect(nextSetLoad(c.input, c.kit)).toEqual(c.expected);
  });
});
