import { describe, expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { checkSwiftStyles } from "./swiftStyles.ts";

const check = (text: string): string[] =>
  problemsIn(checkSwiftStyles, {
    "Sources/DesignSystem/Font+Topset.swift": "extension Font { public static let topsetTitle2 = Font.title2 }",
    "Sources/Home/Row.swift": `import DesignSystem\n${text}`,
  });

describe("checkSwiftStyles", () => {
  it("finds a font that nothing declares", () => {
    expect(check("let a = Text(name).font(.topsetTitle)")).toEqual([
      expect.stringContaining("Sources/Home/Row.swift: Nothing declares .topsetTitle;"),
    ]);
  });

  it("allows one that the package declares", () => {
    expect(check("let a = Text(name).font(.topsetTitle2)")).toEqual([]);
  });
});
