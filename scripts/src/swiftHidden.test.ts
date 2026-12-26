import { describe, expect, it } from "vitest";
import { checkSwiftHidden } from "./swiftHidden.ts";
import { problemsIn } from "./swiftKit.ts";

const check = (text: string): string[] =>
  problemsIn(checkSwiftHidden, {
    "Sources/Store/TimeText.swift": 'public func timeText(_ seconds: Double) -> String { "" }',
    "Sources/Home/Row.swift": `struct Row {\n${text}\n}`,
  });

const extension = (type: string): string =>
  `    var timeText = ""\n}\n\nextension ${type} {\n    var a: String { timeText(8) }`;

describe("checkSwiftHidden", () => {
  it("finds a property that hides a function the file passes or calls", () => {
    const hidden = [expect.stringContaining("Sources/Home/Row.swift: The property timeText hides the function")];
    expect(check('    @State private var timeText = ""\n    var a: String? { pace.map(timeText) }')).toEqual(hidden);
    expect(check('    let timeText = ""\n    var a: String { timeText(8) }')).toEqual(hidden);
  });

  it("reads a type's extensions with it, and other types apart", () => {
    expect(check(extension("Row"))).toHaveLength(1);
    expect(check(extension("Card"))).toEqual([]);
  });

  it("allows the property alone, the function alone, a closure and a member of another type", () => {
    expect(check('    var timeText: String { "" }\n    var a: String { row(timeText) }')).toEqual([]);
    expect(check("    var a: String { timeText(8) }")).toEqual([]);
    expect(check("    let timeText: (Double) -> String\n    var a: String { timeText(8) }")).toEqual([]);
    expect(check('    var timeText = ""\n    var a: String { Clock.timeText(8) }')).toEqual([]);
  });
});
