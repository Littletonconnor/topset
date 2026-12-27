import { describe, expect, it, test } from "vitest";
import { checkMacOnlyTests, importsIn, linuxManifest, linuxSource, parseMacOnlyTests, speedTests } from "./linuxKit.ts";

test("rewrites what Linux's compiler can't read and keeps every line where it was", () => {
  const swift = `import CoreImage.CIFilterBuiltins
picker.addTarget(self, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
    @objc func changed(_ picker: UIDatePicker) {}
#if os(iOS)
let window = (UIWindow.self as NSObject.Type).init()`;
  expect(linuxSource(swift).split("\n")).toEqual([
    "",
    'picker.addTarget(self, action: Selector("Coordinator.changed(_:)"), for: .valueChanged)',
    "    func changed(_ picker: UIDatePicker) {}",
    "#if true",
    "let window = (UIWindow.withoutScene() as NSObject)",
  ]);
});

test("a file sees Linux's stand-ins for Foundation only where it imports Foundation", () => {
  expect(linuxSource("import Foundation\npublic import Foundation\nimport Store")).toBe(
    "import Foundation; import FoundationGaps\npublic import Foundation; public import FoundationGaps\nimport Store",
  );
});

test("reads each module a file imports once", () => {
  expect(importsIn("import SwiftUI\n@testable import Home\npublic import Store\nimport SwiftUI\n// import No")).toEqual(
    ["SwiftUI", "Home", "Store"],
  );
});

describe("linuxManifest", () => {
  const kit = `// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    targets: [
        .binaryTarget(
            name: "Sentry",
            checksum: "abc"
        ),
        .target(name: "Home", dependencies: ["Store"]),
    ]
)`;
  const manifest = linuxManifest(
    kit,
    [
      { name: "SwiftUI", code: "import UIKit\nimport Foundation\n// uses StandInMacros" },
      { name: "UIKit", code: "import Foundation" },
    ],
    {
      folders: [
        { name: "Topset", dependencies: ["AppFeature"] },
        { name: "TopsetUITests", dependencies: [] },
      ],
      tests: { name: "WholeAppTests", dependencies: ["AppFeature"] },
    },
  );

  it("keeps the app's own targets under the tools version, without the prebuilt framework", () => {
    expect(manifest.startsWith("// swift-tools-version: 6.2\n")).toBe(true);
    expect(manifest).toContain('.target(name: "Home", dependencies: ["Store"])');
    expect(manifest).not.toContain("binaryTarget");
  });

  it("adds each stand-in with the stand-ins and macros it uses", () => {
    expect(manifest).toContain('.target(name: "SwiftUI", dependencies: ["StandInMacros", "UIKit"]');
    expect(manifest).toContain('.target(name: "UIKit", dependencies: []');
  });

  it("adds the tests only Linux has", () => {
    expect(manifest).toContain('.testTarget(name: "WholeAppTests", dependencies: ["AppFeature"]');
  });

  it("adds the Xcode targets' folders, the UI tests off the main actor as in the project", () => {
    expect(manifest).toContain('.target(name: "Topset", dependencies: ["AppFeature"], swiftSettings: uiSettings');
    expect(manifest).toMatch(/name: "TopsetUITests"[^\n]*swiftSettings: strictSettings[^\n]*XCUIAutomation/);
  });
});

const TESTS = "apps/ios/Packages/TopsetKit/Tests/HomeTests/HomeDataTests.swift";
const CODE = `struct HomeDataTests {
    @Test("fast")
    func budget() throws {
        #expect(fastest < .milliseconds(limit))
    }

    @Test("right")
    func counts() {
        #expect(data.count == 1)
    }
}`;

test("finds the tests of a time budget, which Linux skips where stand-ins are in the way", () => {
  expect(speedTests("HomeTests", CODE)).toEqual(["HomeTests.HomeDataTests/budget"]);
  expect(speedTests("TrainingTests", CODE)).toEqual([]);
});

test("a skipped test exists and says why", () => {
  const list = parseMacOnlyTests(`# A note
HomeTests.HomeDataTests/counts a Mac's fonts

HomeTests.HomeDataTests a Mac's fonts
HomeTests.HomeDataTests/gone a Mac's fonts
HomeTests.OldTests a Mac's fonts
HomeTests.HomeDataTests/budget`);
  const problems = checkMacOnlyTests(list, [TESTS], () => CODE);
  expect(problems.map(({ message }) => message)).toEqual([
    "HomeTests.HomeDataTests/gone is not a test any more. Take its line out.",
    "HomeTests.OldTests is not a test any more. Take its line out.",
    "Say after HomeTests.HomeDataTests/budget what only an iPhone or a Mac has that it needs.",
  ]);
});
