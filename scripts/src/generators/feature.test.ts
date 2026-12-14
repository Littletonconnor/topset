import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { parsePackageSwift } from "../swiftPackage.ts";
import { checkSchemeTests } from "../swiftScheme.ts";
import { planFeature } from "./feature.ts";
import { applyEdit } from "./scaffold.ts";

const manifest = readFileSync(new URL("../../../apps/ios/Packages/TopsetKit/Package.swift", import.meta.url), "utf8");
const layers = readFileSync(new URL("../layers.ts", import.meta.url), "utf8");
const scheme = readFileSync(
  new URL("../../../apps/ios/Topset.xcodeproj/xcshareddata/xcschemes/Topset.xcscheme", import.meta.url),
  "utf8",
);

test("writes the screen and its test, and wires the target into the manifest and the layer table", () => {
  const plan = planFeature("Goals", manifest);
  expect(plan.files.map((file) => file.path)).toEqual([
    "apps/ios/Packages/TopsetKit/Sources/Goals/GoalsScreen.swift",
    "apps/ios/Packages/TopsetKit/Tests/GoalsTests/GoalsScreenTests.swift",
  ]);
  let updated = manifest;
  for (const edit of plan.edits.filter((each) => each.path.endsWith("Package.swift"))) {
    updated = applyEdit(updated, edit);
  }
  expect(updated).toContain(
    '.target(name: "Goals", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings)',
  );
  expect(updated).toContain('.testTarget(name: "GoalsTests", dependencies: ["Goals"], swiftSettings: uiSettings)');
  const schemeEdit = plan.edits.find((each) => each.path.endsWith("Topset.xcscheme"));
  expect(schemeEdit && checkSchemeTests(applyEdit(scheme, schemeEdit), parsePackageSwift(updated))).toEqual([]);
  const layerEdit = plan.edits.find((each) => each.path.endsWith("layers.ts"));
  expect(layerEdit && applyEdit(layers, layerEdit)).toContain('const FEATURES = ["Goals", "Home"');
});

test("refuses a name that is not PascalCase, or a target that exists", () => {
  expect(() => planFeature("goals", manifest)).toThrow("PascalCase");
  expect(() => planFeature("Home", manifest)).toThrow("already has a Home target");
});
