import { describe, expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { checkSwiftSwitches } from "./swiftSwitches.ts";

const PACKAGE = { "Sources/Training/SetKind.swift": "public enum SetKind { case working, warmup, drop(Int) }" };

const check = (body: string): string[] =>
  problemsIn(checkSwiftSwitches, {
    ...PACKAGE,
    "Sources/Home/Row.swift": `import Training\nfunc title(_ kind: SetKind) { switch kind { ${body} } }`,
  });

describe("checkSwiftSwitches", () => {
  it("names the cases a switch leaves out", () => {
    expect(check("case .working: a()")).toEqual([
      "Sources/Home/Row.swift: A switch over SetKind leaves out .warmup, .drop. The Mac build refuses it.",
    ]);
  });

  it.each([
    "case .working, .warmup: a()\ncase .drop(let count): b(count)",
    "case .working: a()\ndefault: b()",
    "case .working: a()\ncase let other: b(other)",
    "case .someoneElses: a()",
  ])("accepts %s", (body) => {
    expect(check(body)).toEqual([]);
  });
});
