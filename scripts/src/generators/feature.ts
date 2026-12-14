// pnpm new:feature <Name>: a feature target in TopsetKit (RFC 0002, part 1).
// Its first screen and a test, the target and its test target in
// Package.swift, its test target in the app's scheme, so CI builds and runs
// it, and its row in the layer table, so check:repo knows it.
import { APP_SCHEME, schemeTestable } from "../swiftScheme.ts";
import type { Plan } from "./scaffold.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const PACKAGE = `${KIT}Package.swift`;
const LAYERS = "scripts/src/layers.ts";
const APP_FEATURE_ANCHOR = "// Tabs and navigation. The only target that knows every feature.";
const FIRST_TEST_TARGET = '.testTarget(name: "TrainingTests", dependencies: ["Training"]),';
const FEATURES_LIST = "const FEATURES = [";

function screen(name: string): string {
  return `import DesignSystem
import Store
import SwiftUI

/// Say what this screen is for and where it opens from.
public struct ${name}Screen: View {
    public init() {}

    public var body: some View {
        Form {
            Text("${name}")
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("${name}")
    }
}
`;
}

function screenTest(name: string): string {
  return `import SwiftUI
import Testing

@testable import ${name}

@Suite("${name} screen")
struct ${name}ScreenTests {
    @Test("the screen builds")
    func builds() {
        _ = ${name}Screen().body
    }
}
`;
}

/** Plans the files and edits for a new feature target named in PascalCase. */
export function planFeature(name: string, packageSwift: string): Plan {
  if (!/^[A-Z][A-Za-z]+$/.test(name)) {
    throw new Error(`Name the feature in PascalCase, such as Goals: "${name}" is not.`);
  }
  if (packageSwift.includes(`name: "${name}"`)) {
    throw new Error(`TopsetKit already has a ${name} target.`);
  }
  return {
    files: [
      { path: `${KIT}Sources/${name}/${name}Screen.swift`, content: screen(name) },
      { path: `${KIT}Tests/${name}Tests/${name}ScreenTests.swift`, content: screenTest(name) },
    ],
    edits: [
      {
        path: PACKAGE,
        before: APP_FEATURE_ANCHOR,
        text: `        .target(name: "${name}", dependencies: ["DesignSystem", "Store"], swiftSettings: uiSettings),\n`,
      },
      {
        path: PACKAGE,
        before: FIRST_TEST_TARGET,
        text: `        .testTarget(name: "${name}Tests", dependencies: ["${name}"], swiftSettings: uiSettings),`,
      },
      { path: APP_SCHEME, before: "</Testables>", text: schemeTestable(`${name}Tests`) },
      { path: LAYERS, replace: FEATURES_LIST, text: `${FEATURES_LIST}"${name}", ` },
    ],
    next: [
      `Write the RFC for the ${name} target first (pnpm new:rfc ${name.toLowerCase()}-feature), and add its row to RFC 0002.`,
      `Add "${name}" to AppFeature's dependencies in Package.swift and open ${name}Screen from AppTabs.`,
      "Run pnpm format, then pnpm verify; macOS CI builds and tests the target.",
    ],
  };
}
