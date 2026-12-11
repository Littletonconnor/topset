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

test("reads every kind of target, so none escapes the layer check", () => {
  const manifest = `
    .executableTarget(name: "Tool", dependencies: ["APIClient"]),
    .macro(name: "Macros", dependencies: []),
    .plugin(name: "Lint", capability: .buildTool()),`;
  expect(parsePackageSwift(manifest).map((target) => target.name)).toEqual(["Tool", "Macros", "Lint"]);
});
