import { describe, expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { refusedOnPaths } from "./swiftPaths.ts";
import type { Sources } from "./swiftSource.ts";

const PACKAGE = {
  "Sources/Training/Peg.swift": "public struct Peg { let lifts: Int; public let next: Peg? }",
  "Sources/Store/Week.swift": `import Training
    public struct Week { public static func pegs(_ day: Int) -> [Peg] { [] }; public var first: Peg }`,
};

const refused = ({ swift, all }: Sources) =>
  swift.flatMap((file) =>
    refusedOnPaths(file, all).map(({ owner, name }) => ({ file: file.file, message: `${owner}.${name}` })),
  );

const check = (text: string): string[] =>
  problemsIn(refused, { ...PACKAGE, "Sources/Home/Row.swift": `import Store\nimport Training\n${text}` });

describe("refusedOnPaths", () => {
  it.each([
    String.raw`Week.pegs(1).map(\.lifts)`,
    "Week.pegs(day(1))[0].lifts",
    "Week.pegs(1).first?.next?.lifts",
    String.raw`Week.pegs(1).filter(\.isOn).map(\.next.lifts)`,
  ])("follows %s to the member the file may not use", (path) => {
    expect(check(`let a = ${path}`)).toEqual(["Sources/Home/Row.swift: Peg.lifts"]);
  });

  it("follows a value by the type the file writes for it, and not one it also names without a type", () => {
    expect(check("func a(_ week: Week) { week.first.lifts }")).toEqual(["Sources/Home/Row.swift: Peg.lifts"]);
    expect(check("func a(_ week: Week) {}\nlet week = other()\nlet b = week.first.lifts")).toEqual([]);
  });

  it("stops where it can't tell what comes next", () => {
    expect(check("let a = Week.pegs(1).count\nlet b = Week.pegs(1).reduce(0).lifts")).toEqual([]);
  });
});
