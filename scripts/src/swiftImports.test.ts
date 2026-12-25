import { describe, expect, it } from "vitest";
import { checkSwiftImports } from "./swiftImports.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const PACKAGE = {
  "Sources/Training/SetKind.swift": "public enum SetKind { case working, warmup }",
  "Sources/Store/Gear.swift": `
    import Training
    public struct Bag { public let id: Int; public let item: GearItem }
    public struct Gear { public static let items: [GearItem] = []; public var kind: SetKind }`,
  "Sources/Training/GearItem.swift":
    "public struct GearItem { public let id: String }\npublic struct Other { let id: Int }",
  "Sources/DesignSystem/Strip.swift": `
    import SwiftUI
    enum Strip { static func width(share: Double) -> CGFloat { 0 } }
    public struct StripDay { public let lifted: Bool; public let id: Int }`,
};

/** What the check says about one file added to the package. */
function check(file: string, text: string) {
  const all: Record<string, string> = { ...PACKAGE, [file]: text };
  const problems = checkSwiftImports(
    Object.keys(all).map((path) => KIT + path),
    (path) => all[path.slice(KIT.length)] ?? "",
  );
  return problems.map((problem) => `${problem.file.slice(KIT.length)}: ${problem.message.split(", which")[0]}`);
}

describe("checkSwiftImports", () => {
  it("finds an enum case whose module isn't imported", () => {
    const text = "import Store\nlet isLight = gear.kind == .warmup";
    expect(check("Sources/Logging/Rest.swift", text)).toEqual([
      "Sources/Logging/Rest.swift: Import Training: the file uses .warmup",
    ]);
    expect(check("Sources/Logging/Rest.swift", `import Training\n${text}`)).toEqual([]);
  });

  it("finds a member of a type the file reaches through another module, even under a common name", () => {
    const text = "@testable import Store\nlet ids = Gear.items.map(\\.id)";
    expect(check("Tests/StoreTests/GearTests.swift", text)).toEqual([
      "Tests/StoreTests/GearTests.swift: Import Training: the file uses GearItem.id",
    ]);
  });

  it("follows a value whose type the file writes, even where the names on the way are common ones", () => {
    const text = `import Store
      struct Day { var item: Int }
      func title(_ bag: Bag) -> String { bag.item.id }`;
    expect(check("Sources/Logging/BagRow.swift", text)).toEqual([
      "Sources/Logging/BagRow.swift: Import Training: the file uses GearItem.id",
    ]);
    expect(check("Sources/Logging/BagRow.swift", `import Training\n${text}`)).toEqual([]);
  });

  it("finds a CGFloat compared with a number in a file with no framework that brings it", () => {
    const text = "import Testing\n@testable import DesignSystem\n#expect(Strip.width(share: 1) == 300)";
    expect(check("Tests/DesignSystemTests/StripTests.swift", text)).toEqual([
      "Tests/DesignSystemTests/StripTests.swift: Import CoreGraphics: the file uses a CGFloat",
    ]);
  });

  it("finds Apple members used without their framework", () => {
    expect(
      check("Sources/Friends/Races.swift", "import SwiftUI\n@Environment(\\.modelContext) private var context"),
    ).toEqual(["Sources/Friends/Races.swift: Import SwiftData: the file uses .modelContext"]);
    expect(
      check("Tests/SettingsTests/NoteTests.swift", "import Testing\n#expect(note.categoryIdentifier == nil)"),
    ).toEqual(["Tests/SettingsTests/NoteTests.swift: Import UserNotifications: the file uses .categoryIdentifier"]);
    expect(check("Sources/DesignSystem/Plate.swift", "import CoreGraphics\nlet a = weight.formatted(.number)")).toEqual(
      ["Sources/DesignSystem/Plate.swift: Import Foundation: the file uses .formatted("],
    );
  });

  it("leaves alone a name in a comment or string, one the file's own module declares, and Apple's names", () => {
    const text = `import Store
      // .warmup sets come first
      let words = "a .warmup set"
      struct Day { var lifted = true }
      func title(_ strength: (level: String, warmup: Double)) -> Double { strength.warmup }
      let done = Day().lifted && list.first != nil`;
    expect(check("Sources/Logging/Day.swift", text)).toEqual([]);
  });

  it("never asks for a module the file's layer may not import", () => {
    expect(check("Sources/Training/Plan.swift", "let a = day.lifted")).toEqual([]);
  });
});
