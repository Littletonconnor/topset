import { describe, expect, it } from "vitest";
import { checkSwiftFonts } from "./swiftFonts.ts";
import { problemsIn } from "./swiftKit.ts";

const check = (font: string): string[] =>
  problemsIn(checkSwiftFonts, {
    "Sources/DesignSystem/Font+Topset.swift":
      "extension Font { public static let topsetTitle1 = Font.title; public static let topsetTitle2 = Font.title2 }",
    "Sources/Home/Row.swift": `import DesignSystem\nlet row = Text(title).font(${font})`,
  });

describe("checkSwiftFonts", () => {
  it("names the fonts there are when one is made up", () => {
    expect(check(".topsetTitle")).toEqual([
      "Sources/Home/Row.swift: Nothing in TopsetKit is called .topsetTitle. The Mac build refuses it. There is topsetTitle1, topsetTitle2.",
    ]);
  });

  it.each([".topsetTitle1", ".title2"])("accepts %s", (font) => {
    expect(check(font)).toEqual([]);
  });
});
