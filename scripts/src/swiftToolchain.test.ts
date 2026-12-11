import { expect, test } from "vitest";
import { checkSwiftPins, ownedSwiftFiles, swiftLintBinary } from "./swiftToolchain.ts";

test("Xcode and the Linux toolchain must name the same Swift release", () => {
  expect(checkSwiftPins("26.6", "6.3.3")).toEqual([]);
  expect(checkSwiftPins("26.6", "6.2").map((problem) => problem.file)).toEqual([".swift-version"]);
});

test("an Xcode with no known Swift release asks for its row", () => {
  const [problem] = checkSwiftPins("99.0", "6.3.3");
  expect(problem?.message).toContain("Xcode 99.0 has no row");
});

test("a missing pin file is named", () => {
  expect(checkSwiftPins(null, "6.3.3").map((problem) => problem.file)).toEqual([".xcode-version"]);
  expect(checkSwiftPins("26.6", null).map((problem) => problem.file)).toEqual([".swift-version"]);
});

test("the formatter and linter skip build output and generated code, but not the tests of generated code", () => {
  const files = [
    "apps/ios/Packages/TopsetKit/Sources/Store/WorkoutLog.swift",
    "apps/ios/Packages/TopsetKit/Tests/ContractsTests/Generated/TypesTests.swift",
    "apps/ios/Packages/TopsetKit/Sources/Contracts/Generated/Types.swift",
    "apps/ios/build/linux/Package.swift",
    "apps/ios/Packages/TopsetKit/.build/checkouts/x.swift",
    "README.md",
  ];
  expect(ownedSwiftFiles(files)).toEqual([
    "apps/ios/Packages/TopsetKit/Sources/Store/WorkoutLog.swift",
    "apps/ios/Packages/TopsetKit/Tests/ContractsTests/Generated/TypesTests.swift",
  ]);
});

test("picks SwiftLint's build for the machine", () => {
  expect(swiftLintBinary("darwin", "arm64")).toBe("SwiftLintBinary.artifactbundle/macos/swiftlint");
  expect(swiftLintBinary("linux", "x64")).toBe("SwiftLintBinary.artifactbundle/linux/amd64/swiftlint");
  expect(swiftLintBinary("linux", "arm64")).toBe("SwiftLintBinary.artifactbundle/linux/arm64/swiftlint");
  expect(swiftLintBinary("win32", "x64")).toBeNull();
});
