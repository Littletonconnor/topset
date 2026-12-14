import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { parsePackageSwift } from "./swiftPackage.ts";
import { checkSchemeTests, schemeTestables } from "./swiftScheme.ts";

const scheme = readFileSync(
  new URL("../../apps/ios/Topset.xcodeproj/xcshareddata/xcschemes/Topset.xcscheme", import.meta.url),
  "utf8",
);
const targets = parsePackageSwift(
  readFileSync(new URL("../../apps/ios/Packages/TopsetKit/Package.swift", import.meta.url), "utf8"),
);

test("the Topset scheme lists every TopsetKit test target", () => {
  expect(checkSchemeTests(scheme, targets)).toEqual([]);
  expect(schemeTestables(scheme)).toContain("TrainingTests");
});

test("a test target the scheme leaves out is named", () => {
  const withNew = [...targets, { name: "ChartsTests", dependencies: [], test: true }];
  expect(checkSchemeTests(scheme, withNew).map((problem) => problem.message)).toEqual([
    "ChartsTests is a TopsetKit test target the Topset scheme does not list, so CI never runs it. Add a TestableReference for it.",
  ]);
});

test("a testable for a removed target is named", () => {
  const without = targets.filter((target) => target.name !== "HistoryTests");
  expect(checkSchemeTests(scheme, without).map((problem) => problem.message)).toEqual([
    "The Topset scheme lists HistoryTests, which Package.swift does not declare. Remove its TestableReference.",
  ]);
});
