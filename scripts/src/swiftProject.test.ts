import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { checkProjectIds } from "./swiftProject.ts";

const project = readFileSync(new URL("../../apps/ios/Topset.xcodeproj/project.pbxproj", import.meta.url), "utf8");

test("every object in the app's project has its own ID", () => {
  expect(checkProjectIds(project)).toEqual([]);
  expect(project).toMatch(/^\t\t[0-9A-F]{24} \/\* .* \*\/ = \{/m);
});

test("two objects with one ID are named", () => {
  const clash = [
    "\t\tA10000000000000000000312 /* HistoryFiles in Frameworks */ = {isa = PBXBuildFile; };",
    "\t\tA10000000000000000000313 /* Watch in Frameworks */ = {isa = PBXBuildFile; };",
    "\t\tA10000000000000000000312 /* PBXContainerItemProxy */ = {",
    "\t\t\t\tA10000000000000000000312 /* HistoryFiles in Frameworks */,",
  ].join("\n");
  expect(checkProjectIds(clash).map((problem) => problem.message)).toEqual([
    "HistoryFiles in Frameworks and PBXContainerItemProxy share the ID A10000000000000000000312, so Xcode can't open the project. Give the newer one an ID no other object has, here and where it is used.",
  ]);
});
