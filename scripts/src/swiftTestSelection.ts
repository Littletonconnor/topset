// Which TopsetKit test targets a change can break, from the target graph in
// Package.swift: the test targets that changed, and every test target that
// depends, directly or through other targets, on a source target that
// changed. What every test reads, such as Package.swift, the shared fixtures,
// the Xcode version or the scripts that run them, selects every test; the
// TypeScript training math selects TrainingTests, which replays its answers;
// files the package never reads, such as the API, select none.
import type { SwiftTarget } from "./swiftPackage.ts";

export const PACKAGE_DIR = "apps/ios/Packages/TopsetKit/";

/** Files outside the package's targets that every test depends on. */
const EVERY_TEST = [
  /^apps\/ios\/Packages\/TopsetKit\/Package\.(swift|resolved)$/,
  /^apps\/ios\/scripts\//,
  /^apps\/ios\/Topset\.xcworkspace\//,
  /^apps\/ios\/Topset\.xcodeproj\/xcshareddata\/xcschemes\/Topset\.xcscheme$/,
  /^packages\/(schema|training)\/fixtures\//,
  /^\.xcode-version$/,
  /^\.github\/workflows\/ios\.yml$/,
];

/** The TypeScript training math: TrainingTests replays the simulated lifters' calls into it. */
const TRAINING_MATH = /^packages\/training\/(src|test)\//;

export type Selection =
  | { readonly kind: "all"; readonly because: string }
  | { readonly kind: "some"; readonly tests: string[] };

/** The target a file in the package belongs to, or null for a file outside Sources/ and Tests/. */
function targetOf(file: string): string | null {
  const match = /^(?:Sources|Tests)\/([^/]+)\//.exec(file.slice(PACKAGE_DIR.length));
  return match?.[1] ?? null;
}

/** The targets in `changed`, and every target that depends on one, however indirectly. */
function dependents(targets: readonly SwiftTarget[], changed: ReadonlySet<string>): Set<string> {
  const reached = new Set(changed);
  let grew = true;
  while (grew) {
    grew = false;
    for (const target of targets) {
      if (!reached.has(target.name) && target.dependencies.some((dep) => reached.has(dep))) {
        reached.add(target.name);
        grew = true;
      }
    }
  }
  return reached;
}

export function selectTests(targets: readonly SwiftTarget[], changedFiles: readonly string[]): Selection {
  const names = new Set(targets.map((target) => target.name));
  const changed = new Set<string>();
  for (const file of changedFiles) {
    if (EVERY_TEST.some((pattern) => pattern.test(file))) {
      return { kind: "all", because: file };
    }
    const target = file.startsWith(PACKAGE_DIR) ? targetOf(file) : null;
    if (TRAINING_MATH.test(file) && names.has("TrainingTests")) {
      changed.add("TrainingTests");
    } else if (target !== null && names.has(target)) {
      changed.add(target);
    } else if (file.startsWith(PACKAGE_DIR) && !file.endsWith(".md")) {
      return { kind: "all", because: file };
    }
  }
  const reached = dependents(targets, changed);
  const tests = targets.filter((target) => target.test && reached.has(target.name)).map((target) => target.name);
  return { kind: "some", tests: tests.toSorted() };
}
