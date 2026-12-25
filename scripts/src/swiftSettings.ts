// Every Swift target carries the same strict compiler settings. TopsetKit's
// manifest applies them in one loop at the bottom, so
// this check reads the manifest as text and fails when the loop, a required
// setting, or a UI target's main-actor default is missing.
import { PACKAGE_SWIFT } from "./layers.ts";
import type { Problem } from "./problem.ts";
import { callBody, parsePackageSwift } from "./swiftPackage.ts";

/** What every target gets, from `strictSettings` in Package.swift. */
export const STRICT_SETTINGS = [
  '.enableUpcomingFeature("NonisolatedNonsendingByDefault")',
  '.enableUpcomingFeature("InferIsolatedConformances")',
  '.enableUpcomingFeature("ExistentialAny")',
  '.enableUpcomingFeature("MemberImportVisibility")',
] as const;

/** Targets that are plain Swift (they build on Linux) or that a background actor uses; all others default to the main actor. */
export const NONISOLATED_TARGETS = new Set([
  "Training",
  "Contracts",
  "APIClient",
  "HistoryFiles",
  "Store",
  "WatchSync",
]);

// A binary target takes no settings, so the loop skips it.
const LOOP =
  /for target in package\.targets where target\.type != \.binary \{\s*target\.swiftSettings = \(target\.swiftSettings \?\? \[\]\) \+ strictSettings\s*\}/;

function block(text: string, name: string): string {
  const start = text.indexOf(`let ${name}: [SwiftSetting] = [`);
  return start === -1 ? "" : text.slice(start, text.indexOf("]\n", start) + 1);
}

/** The arguments of the `.target(` or `.testTarget(` call that declares `name`. */
function declaration(text: string, name: string): string {
  const match = new RegExp(`\\.(?:target|testTarget)\\(\\s*name:\\s*"${name}"`).exec(text);
  return match === null ? "" : callBody(text, match.index + match[0].indexOf("("));
}

function uiTargetProblems(text: string): Problem[] {
  return parsePackageSwift(text)
    .filter((target) => !NONISOLATED_TARGETS.has(target.name.replace(/Tests$/, "")))
    .filter((target) => !/swiftSettings:\s*uiSettings/.test(declaration(text, target.name)))
    .map((target) => ({
      file: PACKAGE_SWIFT,
      message: `${target.name} is a UI target; give it \`swiftSettings: uiSettings\` so it defaults to the main actor.`,
    }));
}

export function checkSwiftSettings(text: string): Problem[] {
  const problems: Problem[] = [];
  if (!LOOP.test(text)) {
    problems.push({
      file: PACKAGE_SWIFT,
      message: "The manifest must end with the loop that adds strictSettings to every target.",
    });
  }
  const strict = block(text, "strictSettings");
  for (const setting of STRICT_SETTINGS.filter((wanted) => !strict.includes(wanted))) {
    problems.push({ file: PACKAGE_SWIFT, message: `strictSettings is missing ${setting}.` });
  }
  if (!block(text, "uiSettings").includes(".defaultIsolation(MainActor.self)")) {
    problems.push({
      file: PACKAGE_SWIFT,
      message: "uiSettings must be [.defaultIsolation(MainActor.self)].",
    });
  }
  return [...problems, ...uiTargetProblems(text)];
}
