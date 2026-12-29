import { describe, expect, it } from "vitest";
import { checkSwiftImports } from "./swiftImports.ts";
import { problemsIn } from "./swiftKit.ts";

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
const check = (file: string, text: string): string[] =>
  problemsIn(checkSwiftImports, { ...PACKAGE, [file]: text }).map((problem) => problem.split(", which")[0] ?? "");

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

  it("leaves alone a name in a comment or string, one the file's own module declares, and Apple's names", () => {
    const text = `import Store
      // .warmup sets come first
      let words = "a .warmup set"
      struct Day { var lifted = true }
      func title(_ strength: (level: String, warmup: Double)) -> Double { strength.warmup }
      let done = Day().lifted && list.first != nil`;
    expect(check("Sources/Logging/Day.swift", text)).toEqual([]);
  });

  it("finds a case and a type written with nothing before them", () => {
    const text = "import Store\nlet a = Bag(kind: .warmup)";
    expect(check("Sources/Logging/Rest.swift", text)).toEqual([
      "Sources/Logging/Rest.swift: Import Training: the file uses .warmup",
    ]);
    expect(check("Sources/Logging/Rest.swift", "import Store\nfunc weigh(_ gear: GearItem) {}")).toEqual([
      "Sources/Logging/Rest.swift: Import Training: the file uses GearItem",
    ]);
  });

  it("never asks for a module the file's layer may not import", () => {
    expect(check("Sources/Training/Plan.swift", "let a = day.lifted")).toEqual([]);
  });
});

describe("Apple's members used without their framework", () => {
  it.each([
    {
      file: "Sources/Friends/Races.swift",
      text: "import SwiftUI\n@Environment(\\.modelContext) private var context",
      problem: "Import SwiftData: the file uses .modelContext",
    },
    {
      file: "Tests/SettingsTests/NoteTests.swift",
      text: "import Testing\n#expect(note.categoryIdentifier == nil)",
      problem: "Import UserNotifications: the file uses .categoryIdentifier",
    },
    {
      file: "Sources/DesignSystem/Plate.swift",
      text: "import CoreGraphics\nlet a = weight.formatted(.number)",
      problem: "Import Foundation: the file uses .formatted(",
    },
    {
      file: "Tests/DesignSystemTests/LinkTests.swift",
      text: "import Testing\nlet a = link.host()",
      problem: "Import Foundation: the file uses .host(",
    },
    {
      file: "Sources/Store/Shop.swift",
      text: "import StoreKit\nfunc buy(with purchase: PurchaseAction) {}",
      problem: "Import SwiftUI: the file uses PurchaseAction",
    },
  ])("$problem", ({ file, text, problem }) => {
    expect(check(file, text)).toEqual([`${file}: ${problem}`]);
  });
});

describe("checkSwiftImports on Apple's members", () => {
  it("finds the edge of a rectangle in a file with only Foundation", () => {
    const text = "import Foundation\nstruct Room { let reach: CGRect\n var top: CGFloat { reach.minY } }";
    expect(check("Sources/DesignSystem/Room.swift", text)).toEqual([
      "Sources/DesignSystem/Room.swift: Import CoreGraphics: the file uses .minY",
    ]);
    expect(check("Sources/DesignSystem/Room.swift", `import CoreGraphics\n${text}`)).toEqual([]);
  });

  it("finds a link's title read in a file without LinkPresentation", () => {
    const text = "import UIKit\nlet a = item.activityViewControllerLinkMetadata(sheet)?.title";
    expect(check("Tests/DesignSystemTests/LinkTests.swift", text)).toEqual([
      expect.stringContaining("Import LinkPresentation"),
    ]);
  });
});

describe("checkSwiftImports on comparisons", () => {
  it("finds a compared case whose type isn't imported, though an imported type has the same case", () => {
    const files = {
      "Sources/Contracts/Slot.swift": "public struct Slot { public enum Scheme { case straight, backoff } }",
      "Sources/Training/Plan.swift": "public enum Scheme { case straight, backoff }",
      "Sources/Store/Lift.swift":
        "import Contracts\npublic final class Lift { public var scheme: Slot.Scheme { .straight } }",
    };
    const text = "import Training\nfunc way(lift: Lift) -> Scheme { lift.scheme == .backoff ? .backoff : .straight }";
    const found = (code: string) =>
      problemsIn(checkSwiftImports, { ...files, "Sources/Store/Finish.swift": code }).map(
        (problem) => problem.split(", which")[0],
      );
    expect(found(text)).toEqual(["Sources/Store/Finish.swift: Import Contracts: the file uses Scheme.backoff"]);
    expect(found(`import Contracts\n${text}`)).toEqual([]);
  });
});

describe("checkSwiftImports on values made with .init", () => {
  const files = {
    "Sources/DesignSystem/Words.swift":
      "public struct Words { public struct Figure { let text: String\n public init(_ text: String) {} } }",
    "Sources/Home/Best.swift": "import DesignSystem\nstruct Best {\n let figure: Words.Figure\n let day: Date\n }",
    "Sources/Home/Other.swift": "struct Other { let figure: String\n init(figure: String) {} }",
  };
  const found = (code: string) =>
    problemsIn(checkSwiftImports, { ...files, "Tests/HomeTests/BestTests.swift": code }).map(
      (problem) => problem.split(", which")[0],
    );
  const missing = ["Tests/HomeTests/BestTests.swift: Import DesignSystem: the file uses Figure.init"];

  it("finds one given to a member whose type isn't imported", () => {
    const text = '@testable import Home\nlet best = Best(figure: .init("1"), day: .init())';
    expect(found(text)).toEqual(missing);
    expect(found(`import DesignSystem\n${text}`)).toEqual([]);
  });

  it("finds one compared with such a member, on the next line too", () => {
    const text = '@testable import Home\nfunc isOne(best: Best?) -> Bool { best?.figure\n == .init("1") }';
    expect(found(text)).toEqual(missing);
  });

  it("leaves alone a member of the same name on a type the file never mentions", () => {
    expect(found('@testable import Home\nlet other = Other(figure: .init("1"))')).toEqual([]);
  });
});
