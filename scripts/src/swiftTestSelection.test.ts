import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { parsePackageSwift } from "./swiftPackage.ts";
import { selectTests } from "./swiftTestSelection.ts";

const targets = parsePackageSwift(
  readFileSync(new URL("../../apps/ios/Packages/TopsetKit/Package.swift", import.meta.url), "utf8"),
);
const file = (path: string) => `apps/ios/Packages/TopsetKit/${path}`;

describe("selectTests", () => {
  test("a feature's change runs its own tests and the app's", () => {
    expect(selectTests(targets, [file("Sources/Settings/AboutScreen.swift")])).toEqual({
      kind: "some",
      tests: ["AppFeatureTests", "SettingsTests"],
    });
  });

  test("a change to Store reaches every test target that builds on it", () => {
    const selection = selectTests(targets, [file("Sources/Store/Diagnostics.swift")]);
    expect(selection.kind).toBe("some");
    const tests = selection.kind === "some" ? selection.tests : [];
    expect(tests).toEqual(expect.arrayContaining(["StoreTests", "HealthTests", "HomeTests", "AppFeatureTests"]));
    expect(tests).not.toContain("TrainingTests");
    expect(tests).not.toContain("WidgetsTests");
  });

  test("the TypeScript training math runs TrainingTests, which replays it", () => {
    expect(selectTests(targets, ["packages/training/src/progression/stall.ts"])).toEqual({
      kind: "some",
      tests: ["TrainingTests"],
    });
  });

  test("a test file runs only its own target", () => {
    expect(selectTests(targets, [file("Tests/HistoryTests/MonthSummaryTests.swift")])).toEqual({
      kind: "some",
      tests: ["HistoryTests"],
    });
  });

  test("notes, the API and the app project run nothing", () => {
    const changed = ["README.md", "apps/api/src/main.ts", "apps/ios/Topset/TopsetApp.swift"];
    expect(selectTests(targets, changed)).toEqual({ kind: "some", tests: [] });
  });

  test("the manifest, shared fixtures and scripts run everything", () => {
    for (const changed of [
      file("Package.swift"),
      "packages/training/fixtures/e1rm.json",
      "apps/ios/scripts/xcode.sh",
      "apps/ios/Topset.xcworkspace/contents.xcworkspacedata",
      "apps/ios/Topset.xcodeproj/xcshareddata/xcschemes/Topset.xcscheme",
    ]) {
      expect(selectTests(targets, [changed])).toEqual({ kind: "all", because: changed });
    }
  });
});
