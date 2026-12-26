import { describe, expect, it } from "vitest";
import { checkSwiftAccess } from "./swiftAccess.ts";
import { problemsIn } from "./swiftKit.ts";

const PACKAGE = {
  "Sources/DesignSystem/Stacks.swift": `
    public struct Stacks {
      static func pegs(_ week: Int) -> [Peg] { [] }
      struct Peg { let lifts: Int }
      private var glow: Int { 0 }
    }
    public struct Medal { let gold: Int }
    public struct Ribbon { public init() {} }`,
};

const check = (file: string, text: string): string[] => problemsIn(checkSwiftAccess, { ...PACKAGE, [file]: text });

describe("checkSwiftAccess", () => {
  it("finds a member that isn't public in the module that declares it", () => {
    expect(check("Sources/Home/Row.swift", "import DesignSystem\nfunc a(_ medal: Medal) { show(medal.gold) }")).toEqual(
      [
        "Sources/Home/Row.swift: Medal.gold isn't public in DesignSystem. " +
          "Mark it `public`, or use what DesignSystem already offers. The Mac build refuses this one.",
      ],
    );
  });

  it("asks a test for @testable, and is content with it", () => {
    const text = "import DesignSystem\nlet a = Stacks.pegs(1).map(\\.lifts)";
    expect(check("Tests/HomeTests/RowTests.swift", text)).toEqual([
      "Tests/HomeTests/RowTests.swift: Stacks.pegs isn't public in DesignSystem. " +
        "Import it with `@testable import DesignSystem`. The Mac build refuses this one.",
    ]);
    expect(check("Tests/HomeTests/RowTests.swift", `@testable ${text}`)).toEqual([]);
  });

  it("finds a public type made without a public init", () => {
    const text = "import DesignSystem\nlet a = Ribbon()\nlet b = Medal(gold: 1)";
    expect(check("Sources/Home/Row.swift", text)).toEqual([expect.stringContaining("Medal.init isn't public")]);
  });

  it("finds a private member used from another file of its type", () => {
    const text = "extension Stacks { var bright: Int { glow + 1 } }";
    expect(check("Sources/DesignSystem/Stacks+Glow.swift", text)).toEqual([
      expect.stringContaining("Stacks.glow is private to another file"),
    ]);
    const own = "extension Stacks { var bright: Int { let glow = 2; return glow } }";
    expect(check("Sources/DesignSystem/Stacks+Glow.swift", own)).toEqual([]);
  });
});
