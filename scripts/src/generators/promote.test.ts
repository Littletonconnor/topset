import { expect, test } from "vitest";
import { mirrorTest, planPromote } from "./promote.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const present = new Set([
  `${KIT}Sources/Home`,
  `${KIT}Sources/DesignSystem`,
  `${KIT}Sources/Home/StatRow.swift`,
  `${KIT}Tests/HomeTests/StatRowTests.swift`,
]);
const exists = (path: string) => present.has(path);

test("moves the file and the test that mirrors it", () => {
  const plan = planPromote(`${KIT}Sources/Home/StatRow.swift`, "DesignSystem", exists);
  expect(plan.moves).toEqual([
    { from: `${KIT}Sources/Home/StatRow.swift`, to: `${KIT}Sources/DesignSystem/StatRow.swift` },
    { from: `${KIT}Tests/HomeTests/StatRowTests.swift`, to: `${KIT}Tests/DesignSystemTests/StatRowTests.swift` },
  ]);
  expect(plan.next[0]).toContain("public");
});

test("names the mirrored test of a file in a subfolder", () => {
  expect(mirrorTest("Store", "Import/HistoryFile.swift")).toBe(`${KIT}Tests/StoreTests/Import/HistoryFileTests.swift`);
});

test("refuses paths outside Sources, unknown targets and the same target", () => {
  expect(() => planPromote("README.md", "DesignSystem", exists)).toThrow("Give a Swift file");
  expect(() => planPromote(`${KIT}Sources/Home/StatRow.swift`, "Nowhere", exists)).toThrow("no Nowhere target");
  expect(() => planPromote(`${KIT}Sources/Home/StatRow.swift`, "Home", exists)).toThrow("already in Home");
});
