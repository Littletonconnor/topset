import { describe, expect, it } from "vitest";
import { checkSwiftCalls } from "./swiftCalls.ts";
import { problemsIn } from "./swiftKit.ts";

const PACKAGE = {
  "Sources/Training/Race.swift": `
    public struct Race {
      public let name: String
      public var miles: Double = 1
      public var note: String?
      public var title: String { name }
    }
    public enum PlanText {
      public static func lines(_ names: [String], in unit: Unit = .pounds, then: () -> Void) {}
    }
    public struct Made { public init(from table: Dictionary<String, Int>, _ rest: Int...) {} }`,
};

const check = (text: string): string[] =>
  problemsIn(checkSwiftCalls, { ...PACKAGE, "Sources/Home/Row.swift": `import Training\n${text}` });

describe("checkSwiftCalls", () => {
  it("finds a call that passes what its declaration doesn't take", () => {
    expect(check('let a = Race(name: "10K", kilometers: 10)')).toEqual([
      "Sources/Home/Row.swift: Race(name:kilometers:) doesn't match its declaration, (name:miles:note:). " +
        "The Mac build refuses it.",
    ]);
  });

  it("finds a call that leaves out what its declaration needs", () => {
    expect(check("let a = Race(miles: 3)")).toHaveLength(1);
    expect(check("PlanText.lines(in: .pounds) {}")).toHaveLength(1);
  });

  it("finds a call to the file's own function after its parameters changed", () => {
    expect(check("struct Row { func show(_ a: Int, at b: Int) {}\nfunc all() { show(1) } }")).toEqual([
      expect.stringContaining("show(_:) doesn't match its declaration, (_:at:)"),
    ]);
  });

  it.each([
    'Race(name: "10K")',
    'Race(name: "10K", note: nil)',
    "PlanText.lines(names.map { $0.a ?? b(1, 2) }) {}",
    "PlanText.lines([1, 2], in: .kilograms, then: {})",
    "Made(from: table, 1, 2, 3)",
    "names.map(Race.init)",
    String.raw`ForEach(0..<count, id: \.self)`,
  ])("accepts %s", (call) => {
    expect(check(`let a = ${call}`)).toEqual([]);
  });
});
