import { describe, expect, it } from "vitest";
import { checkSwiftExclusive } from "./swiftExclusive.ts";
import { problemsIn } from "./swiftKit.ts";

const check = (line: string): string[] =>
  problemsIn(checkSwiftExclusive, { "Sources/Home/Data.swift": `func fill() {\n        ${line}\n}` });

describe("checkSwiftExclusive", () => {
  it.each(["record?.gain = Self.gain(inputs, record: record)", "self.record?.gain = gain(self.record)"])(
    "finds a value read while it is set: %s",
    (line) => {
      expect(check(line)).toEqual([expect.stringContaining("Sources/Home/Data.swift: record is read while")]);
    },
  );

  it.each(["record?.gain = gain", "record?.gain = Self.gain(record: latest)", "record?.gain = other.record"])(
    "accepts %s",
    (line) => {
      expect(check(line)).toEqual([]);
    },
  );
});
