import { expect, test } from "vitest";
import { parsePackageSwift } from "./swift-package.ts";

test("reads targets, test targets and their dependencies, across lines", () => {
  const manifest = `
    targets: [
        .target(name: "DesignSystem", swiftSettings: uiSettings),
        .target(
            name: "AppFeature",
            dependencies: ["DesignSystem", "Home"],
            swiftSettings: uiSettings
        ),
        .testTarget(name: "AppFeatureTests", dependencies: ["AppFeature"]),
    ]`;
  expect(parsePackageSwift(manifest)).toEqual([
    { name: "DesignSystem", dependencies: [], test: false },
    { name: "AppFeature", dependencies: ["DesignSystem", "Home"], test: false },
    { name: "AppFeatureTests", dependencies: ["AppFeature"], test: true },
  ]);
});
