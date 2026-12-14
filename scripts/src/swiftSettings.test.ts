import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { checkSwiftSettings } from "./swiftSettings.ts";

const manifest = readFileSync(new URL("../../apps/ios/Packages/TopsetKit/Package.swift", import.meta.url), "utf8");

test("TopsetKit's manifest gives every target the strict settings", () => {
  expect(checkSwiftSettings(manifest)).toEqual([]);
});

test("a manifest without the loop fails", () => {
  const broken = manifest.replace(/for target in package\.targets[^{]*\{[^}]*\}/, "");
  expect(checkSwiftSettings(broken).map((problem) => problem.message)).toEqual([
    "The manifest must end with the loop that adds strictSettings to every target.",
  ]);
});

test("a missing upcoming feature is named", () => {
  const broken = manifest.replace('    .enableUpcomingFeature("ExistentialAny"),\n', "");
  expect(checkSwiftSettings(broken).map((problem) => problem.message)).toEqual([
    'strictSettings is missing .enableUpcomingFeature("ExistentialAny").',
  ]);
});

test("a UI target without the main-actor default fails, even with resources before its settings", () => {
  const broken = manifest.replace(/(name: "Home", dependencies: \[[^\]]*\]),\s*swiftSettings: uiSettings/, "$1");
  expect(broken).not.toBe(manifest);
  expect(checkSwiftSettings(broken).map((problem) => problem.message)).toEqual([
    "Home is a UI target; give it `swiftSettings: uiSettings` so it defaults to the main actor.",
  ]);
});
