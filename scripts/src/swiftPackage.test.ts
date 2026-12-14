import { expect, test } from "vitest";
import { parsePackageSwift } from "./swiftPackage.ts";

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

test("keeps target dependencies and skips products from other packages", () => {
  const manifest = `.target(name: "Store", dependencies: ["Contracts", .target(name: "APIClient"),
    .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime")])`;
  expect(parsePackageSwift(manifest)).toEqual([
    { name: "Store", dependencies: ["Contracts", "APIClient"], test: false },
  ]);
});

test("reads every kind of target, so none escapes the layer check", () => {
  const manifest = `
    .executableTarget(name: "Tool", dependencies: ["APIClient"]),
    .macro(name: "Macros", dependencies: []),
    .plugin(name: "Lint", capability: .buildTool()),`;
  expect(parsePackageSwift(manifest).map((target) => target.name)).toEqual(["Tool", "Macros", "Lint"]);
});

test("treats a binary target as outside code: neither a target nor a dependency", () => {
  const manifest = `
    .binaryTarget(name: "Sentry", url: "https://example.com/Sentry.xcframework.zip", checksum: "abc"),
    .target(name: "AppFeature", dependencies: ["Home", "Sentry"]),
    .testTarget(name: "AppFeatureTests", dependencies: ["AppFeature", "Sentry"]),`;
  expect(parsePackageSwift(manifest)).toEqual([
    { name: "AppFeature", dependencies: ["Home"], test: false },
    { name: "AppFeatureTests", dependencies: ["AppFeature"], test: true },
  ]);
});
