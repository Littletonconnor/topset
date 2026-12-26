import { describe, expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { checkSwiftUnknown } from "./swiftUnknown.ts";

const check = (line: string): string[] =>
  problemsIn(checkSwiftUnknown, {
    "Sources/DesignSystem/Row.swift": "public struct Row {}\npublic typealias RowID = Row",
    "Sources/Home/Card.swift": `struct Card<Content> {\n    func show() { ${line} }\n}`,
  });

describe("checkSwiftUnknown", () => {
  it("finds a type that is gone while a file still makes one", () => {
    expect(check("play(DotAudio(lift: lift))")).toEqual([
      "Sources/Home/Card.swift: DotAudio is declared nowhere in TopsetKit. If it is Apple's, add it to scripts/src/appleCalls.ts.",
    ]);
  });

  it.each(["Row(1)", "RowID(1)", "Content()", "UIImage(data)", "Text(name)", "Chart.Point(1)", 'say("DotAudio(1)")'])(
    "accepts %s",
    (line) => {
      expect(check(line)).toEqual([]);
    },
  );
});
