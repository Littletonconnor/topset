// The pinned Swift tools and how to run them on this machine.
// Xcode is pinned by .xcode-version and the Linux toolchain by .swift-version;
// swift-format ships inside both. SwiftLint is pinned here, by version and the
// checksum of its official release bundle, which holds macOS and Linux builds.
import type { Problem } from "./problem.ts";

export const XCODE_VERSION_FILE = ".xcode-version";
export const SWIFT_VERSION_FILE = ".swift-version";

export const SWIFTLINT = {
  version: "0.65.1",
  sha256: "c3a1d77647ca18c1b7e9be7dbc6cd4490d26422f28814b76370244ff61970869",
} as const;

export function swiftLintBundleUrl(version: string): string {
  return `https://github.com/realm/SwiftLint/releases/download/${version}/SwiftLintBinary.artifactbundle.zip`;
}

/**
 * The Swift release each Xcode ships, from `xcrun swift --version`. A new
 * Xcode in .xcode-version needs its row here, so the Linux toolchain can be
 * moved to the same release.
 */
export const XCODE_SWIFT: Readonly<Record<string, string>> = {
  "26.6": "6.3.3",
  "27.2": "6.4.2",
};

/** .xcode-version and .swift-version must name the same Swift release, or the two formatters disagree. */
export function checkSwiftPins(xcode: string | null, swift: string | null): Problem[] {
  if (xcode === null || swift === null) {
    const missing = xcode === null ? XCODE_VERSION_FILE : SWIFT_VERSION_FILE;
    return [{ file: missing, message: "Pin the toolchain: one line with the version." }];
  }
  const expected = XCODE_SWIFT[xcode];
  if (expected === undefined) {
    return [
      {
        file: "scripts/src/swiftToolchain.ts",
        message: `Xcode ${xcode} has no row in XCODE_SWIFT. Add it with the Swift release \`xcrun swift --version\` prints.`,
      },
    ];
  }
  if (expected === swift) {
    return [];
  }
  return [
    {
      file: SWIFT_VERSION_FILE,
      message: `Xcode ${xcode} ships Swift ${expected}, but ${SWIFT_VERSION_FILE} says ${swift}. Set it to ${expected}.`,
    },
  ];
}

const SKIPPED = [/(^|\/)build\//, /(^|\/)\.build\//, /\/Sources\/[^/]+\/Generated\//];

/** The Swift files the formatter and linter own: every tracked one except build output and generated code. */
export function ownedSwiftFiles(files: readonly string[]): string[] {
  return files.filter((file) => file.endsWith(".swift") && !SKIPPED.some((pattern) => pattern.test(file)));
}

/** The path inside SwiftLint's release bundle for this machine. */
export function swiftLintBinary(platform: string, arch: string): string | null {
  if (platform === "darwin") {
    return "SwiftLintBinary.artifactbundle/macos/swiftlint";
  }
  if (platform === "linux") {
    return `SwiftLintBinary.artifactbundle/linux/${arch === "arm64" ? "arm64" : "amd64"}/swiftlint`;
  }
  return null;
}
