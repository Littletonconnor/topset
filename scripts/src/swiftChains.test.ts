import { describe, expect, it } from "vitest";
import { checkSwiftChains } from "./swiftChains.ts";
import { problemsIn } from "./swiftKit.ts";

const check = (lines: readonly string[]): string[] =>
  problemsIn(checkSwiftChains, { "Sources/Home/Page.swift": `var body: some View {\n${lines.join("\n")}\n}` });

const modifiers = (count: number): string[] =>
  Array.from({ length: count }, (_, i) => `        .onChange(of: value${i}) {\n            act(${i})\n        }`);

describe("checkSwiftChains", () => {
  it("names a chain longer than the compiler can be trusted with", () => {
    expect(check(["        Text(title)", ...modifiers(21)])).toEqual([
      expect.stringContaining("Sources/Home/Page.swift: 21 modifiers in one chain"),
    ]);
  });

  it("allows twenty, and counts two views apart", () => {
    expect(check(["        Text(title)", ...modifiers(20)])).toEqual([]);
    expect(check(["        Text(title)", ...modifiers(15), "        Text(name)", ...modifiers(15)])).toEqual([]);
  });
});
