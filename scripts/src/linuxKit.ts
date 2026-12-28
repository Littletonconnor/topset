// The whole iPhone app, compiled and tested on Linux. Apple's frameworks exist
// only on a Mac, so apps/ios/StandIns declares the parts of them the app uses,
// and TopsetKit builds against those with the real Swift compiler: a missing
// import, a wrong type, an unhandled case or a data race fails here, minutes
// after the edit. This writes the scratch package that joins the two.
import type { Problem } from "./problem.ts";

export const STAND_INS = "apps/ios/StandIns/";
export const MAC_ONLY_TESTS = `${STAND_INS}mac-only-tests.txt`;
export const MACRO_PLUGIN = "StandInMacros";
/** The stand-in that comes with every import of Foundation: what Apple's Foundation has and Linux's lacks. */
const GAPS = "FoundationGaps";

/** What Linux's compiler can't read, line for line so that every error keeps its place. */
const REWRITES: readonly (readonly [RegExp, string])[] = [
  // A submodule. The stand-in declares its names in the module above it.
  [/^import CoreImage\.\w+$/gm, ""],
  // Objective-C calls.
  [/#selector\(((?:[^()]|\([^()]*\))*)\)/g, 'Selector("$1")'],
  [/@objc /g, ""],
  [/\(UIWindow\.self as NSObject\.Type\)\.init\(\)/g, "(UIWindow.withoutScene() as NSObject)"],
  // Linux's Foundation lacks some of Apple's. A file that forgot the import gets neither, as on a Mac.
  [/^((?:@\w+ )?(?:public |internal )?import )Foundation$/gm, `$1Foundation; $1${GAPS}`],
  // The app's own branch, not Linux's.
  [/#if os\(iOS\)/g, "#if true"],
];

export function linuxSource(swift: string): string {
  return REWRITES.reduce((text, [pattern, replacement]) => text.replaceAll(pattern, replacement), swift);
}

export interface StandIn {
  readonly name: string;
  /** All of its Swift, joined. */
  readonly code: string;
}

/** Each module a file or several joined import, once. */
export function importsIn(code: string): string[] {
  return [...new Set([...code.matchAll(/^(?:@\w+ )?(?:public )?import (\w+)$/gm)].map(([, name = ""]) => name))];
}

/** The stand-ins, and the macro plugin, that a stand-in's own files use. */
function dependencies(standIn: StandIn, names: ReadonlySet<string>): string[] {
  const modules = importsIn(standIn.code).filter((name) => names.has(name) && name !== standIn.name);
  return [...modules, ...(standIn.code.includes(MACRO_PLUGIN) ? [MACRO_PLUGIN] : [])].toSorted();
}

const SENTRY_BINARY = /\n\s*\.binaryTarget\(\s*name: "Sentry"[\s\S]*?\n\s*\),/;

/** An Xcode target's folder that builds as one more module, and the modules it imports. */
export interface AppFolder {
  readonly name: string;
  readonly dependencies: readonly string[];
}

const list = (names: readonly string[]): string => `[${names.map((name) => `"${name}"`).join(", ")}]`;

/** The Xcode project builds the UI tests off the main actor and with XCTest's UI half, which XCTest brings along. */
function folderTarget({ name, dependencies: uses }: AppFolder): string {
  const [settings, flags] = name.endsWith("UITests")
    ? ["strictSettings", ["-parse-as-library", "-Xfrontend", "-import-module", "-Xfrontend", "XCUIAutomation"]]
    : ["uiSettings + strictSettings", ["-parse-as-library"]];
  return `    .target(name: "${name}", dependencies: ${list(uses)}, swiftSettings: ${settings} + [.unsafeFlags(${list(flags)})]),`;
}

/** TopsetKit's own manifest, so its targets and compiler settings are the app's, with the stand-ins added. */
export function linuxManifest(
  kit: string,
  standIns: readonly StandIn[],
  { folders, tests }: { readonly folders: readonly AppFolder[]; readonly tests: AppFolder },
): string {
  const names = new Set(standIns.map(({ name }) => name));
  const [version = "", ...rest] = kit.replace(SENTRY_BINARY, "").split("\n");
  const targets = [
    `.macro(name: "${MACRO_PLUGIN}", path: "StandIns/${MACRO_PLUGIN}", swiftSettings: [.unsafeFlags(["-I", host])], linkerSettings: [.unsafeFlags(["-L", host, "-Xlinker", "-rpath", "-Xlinker", host])])`,
    // Optimised, because the tests' stores and pictures run through them.
    ...standIns.map(
      (standIn) =>
        `.target(name: "${standIn.name}", dependencies: ${list(dependencies(standIn, names))}, path: "StandIns/${standIn.name}", swiftSettings: [.unsafeFlags(["-suppress-warnings", "-O"])])`,
    ),
  ];
  return `${version}
// Written by scripts/linuxKit.ts from TopsetKit's manifest. Do not edit.
${rest.join("\n")}
import CompilerPluginSupport

let host = "/usr/lib/swift/host"
let standIns: [String] = ${list([...names])}

package.platforms = nil
package.products = []
package.dependencies += [.package(url: "https://github.com/apple/swift-openapi-runtime", exact: "1.13.4")]
package.targets += [
${folders.map(folderTarget).join("\n")}
    .testTarget(name: "${tests.name}", dependencies: ${list(tests.dependencies)}, swiftSettings: strictSettings),
]
for target in package.targets {
    target.dependencies.removeAll { if case .byNameItem(name: "Sentry", condition: _) = $0 { true } else { false } }
    target.dependencies += standIns.map { .target(name: $0) }
    target.linkerSettings = nil
    // App code this slow to type-check here is code a Mac's compiler gives up on. The next slowest takes 0.4 s.
    let slow = target.type == .test ? [] : ["-Xfrontend", "-warn-long-expression-type-checking=3000"]
    target.swiftSettings = (target.swiftSettings ?? []) + [.unsafeFlags(["-warnings-as-errors"] + slow)]
}
package.targets += [
    // The types generated from openapi.json, which no Mac build compiles: a schema they can't decode fails here.
    .target(
        name: "APITypes", dependencies: ["${GAPS}", .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime")],
        swiftSettings: strictSettings),
    .testTarget(name: "APITypesTests", dependencies: ["APITypes", "Contracts", "${GAPS}"], swiftSettings: strictSettings),
${targets.map((target) => `    ${target},`).join("\n")}
]
`;
}

export interface MacOnlyTest {
  /** What \`swift test --skip\` takes: \`Target.Suite\`, or \`Target.Suite/test\`. */
  readonly name: string;
  readonly reason: string;
}

/** One test a line, its name and then why Linux can't run it. */
export function parseMacOnlyTests(text: string): MacOnlyTest[] {
  return text
    .split("\n")
    .filter((line) => line.trim() !== "" && !line.startsWith("#"))
    .map((line) => {
      const [name = "", ...reason] = line.trim().split(/\s+/);
      return { name, reason: reason.join(" ") };
    });
}

/** Targets with no stand-in under them, which run on Linux at the speed they always have. */
const PLAIN = new Set(["TrainingTests", "ContractsTests", "APIClientTests", "WatchSyncTests"]);
const TEST_FUNCTION = /\n(?<indent> *)(?:@MainActor )?func (?<name>\w+)\([^\n]*\{\n(?<body>[\s\S]*?)\n\k<indent>\}/g;
const SPEED_LIMIT = /<=? \.(?:milli|micro)seconds\(/;

/** Tests of a time budget, as names to skip: over stand-ins, a time says nothing about the phone. */
export function speedTests(target: string, code: string): string[] {
  const suite = /\b(?:struct|class) (\w+Tests)\b|\bextension (\w+Tests)\b/.exec(code);
  const type = suite?.[1] ?? suite?.[2];
  return type === undefined || PLAIN.has(target)
    ? []
    : [...code.matchAll(TEST_FUNCTION)]
        .filter(({ groups }) => SPEED_LIMIT.test(groups?.body ?? ""))
        .map(({ groups }) => `${target}.${type}/${groups?.name}`);
}

/** Each entry names a test that exists and says why, so the list shrinks when a test goes. */
export function checkMacOnlyTests(
  tests: readonly MacOnlyTest[],
  files: readonly string[],
  read: (file: string) => string,
): Problem[] {
  return tests.flatMap(({ name, reason }) => {
    const [suite = "", test] = name.split("/");
    const [target = "", type = ""] = suite.split(".");
    const folder = `apps/ios/Packages/TopsetKit/Tests/${target}/`;
    const code = files
      .filter((file) => file.startsWith(folder) && file.endsWith(".swift"))
      .map(read)
      .filter((text) => new RegExp(`\\b(?:struct|class|extension|enum) ${type}\\b`).test(text));
    const found = code.length > 0 && (test === undefined || code.some((text) => text.includes(`func ${test}(`)));
    if (found && reason !== "") {
      return [];
    }
    const message = found
      ? `Say after ${name} what only an iPhone or a Mac has that it needs.`
      : `${name} is not a test any more. Take its line out.`;
    return [{ file: MAC_ONLY_TESTS, message }];
  });
}
