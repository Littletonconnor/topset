// The app's shared scheme lists every TopsetKit test target, so one
// `xcodebuild build-for-testing -workspace Topset.xcworkspace -scheme Topset`
// compiles the app, its extensions and every test once. A test target the
// scheme leaves out would never build or run in CI, so this check names it.
import type { Problem } from "./problem.ts";
import type { SwiftTarget } from "./swiftPackage.ts";

export const APP_SCHEME = "apps/ios/Topset.xcodeproj/xcshareddata/xcschemes/Topset.xcscheme";

/** The scheme's XML naming one TopsetKit test target, indented as Xcode writes it. */
export function schemeTestable(name: string): string {
  return [
    "         <TestableReference",
    '            skipped = "NO">',
    "            <BuildableReference",
    '               BuildableIdentifier = "primary"',
    `               BlueprintIdentifier = "${name}"`,
    `               BuildableName = "${name}"`,
    `               BlueprintName = "${name}"`,
    '               ReferencedContainer = "container:Packages/TopsetKit">',
    "            </BuildableReference>",
    "         </TestableReference>",
  ].join("\n");
}

/** The names of the test targets the scheme's TestAction lists from the TopsetKit package. */
export function schemeTestables(scheme: string): string[] {
  const testAction = /<TestAction[\s\S]*?<\/TestAction>/.exec(scheme)?.[0] ?? "";
  return [...testAction.matchAll(/<TestableReference[\s\S]*?<\/TestableReference>/g)]
    .map((match) => match[0])
    .filter((reference) => reference.includes('ReferencedContainer = "container:Packages/TopsetKit"'))
    .map((reference) => /BlueprintName = "([^"]+)"/.exec(reference)?.[1] ?? "");
}

export function checkSchemeTests(scheme: string, targets: readonly SwiftTarget[]): Problem[] {
  const listed = new Set(schemeTestables(scheme));
  const declared = new Set(targets.filter((target) => target.test).map((target) => target.name));
  return [
    ...[...declared]
      .filter((name) => !listed.has(name))
      .map((name) => ({
        file: APP_SCHEME,
        message: `${name} is a TopsetKit test target the Topset scheme does not list, so CI never runs it. Add a TestableReference for it.`,
      })),
    ...[...listed]
      .filter((name) => !declared.has(name))
      .map((name) => ({
        file: APP_SCHEME,
        message: `The Topset scheme lists ${name}, which Package.swift does not declare. Remove its TestableReference.`,
      })),
  ];
}
