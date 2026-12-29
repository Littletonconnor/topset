// Imports only point down (RFC 0002, part 1). Swift: every TopsetKit target's
// dependencies must be in the table below. TypeScript: a package never reaches
// into another package's files or into an app. The API's own layers are
// checked by Oxlint (no-restricted-imports in oxlint.config.ts).
import { dirname, join, normalize } from "node:path";
import type { Problem } from "./problem.ts";
import type { SwiftTarget } from "./swiftPackage.ts";

export const PACKAGE_SWIFT = "apps/ios/Packages/TopsetKit/Package.swift";
const KIT = "apps/ios/Packages/TopsetKit/";

const BELOW_FEATURES = ["Store", "DesignSystem", "Training", "Contracts", "Activities", "HistoryFiles"];
const FEATURES = ["Home", "Logging", "Programs", "History", "Proposals", "Settings", "Onboarding", "Friends"];

/** Each TopsetKit target and the targets it may import. A new target gets a row here. */
export const SWIFT_LAYERS: Readonly<Record<string, readonly string[]>> = {
  Contracts: [],
  Training: ["Contracts"],
  DesignSystem: [],
  APIClient: ["Contracts"],
  HistoryFiles: ["Training"],
  Store: ["Contracts", "Training", "APIClient", "HistoryFiles"],
  WatchSync: ["Training", "Contracts"],
  Watch: ["WatchSync", "Training"],
  WatchFace: [],
  Activities: ["Contracts"],
  Health: ["Store", "Training", "Contracts"],
  Widgets: ["Activities", "DesignSystem", "Contracts"],
  ...Object.fromEntries(FEATURES.map((feature) => [feature, BELOW_FEATURES])),
  Logging: [...BELOW_FEATURES, "WatchSync"],
  AppFeature: [...FEATURES, ...BELOW_FEATURES, "Health", "WatchSync"],
};

function allowedFor(target: SwiftTarget): readonly string[] | undefined {
  if (!target.test) {
    return SWIFT_LAYERS[target.name];
  }
  const subject = target.name.replace(/Tests$/, "");
  const below = SWIFT_LAYERS[subject];
  return below === undefined ? undefined : [subject, ...below];
}

export function checkSwiftLayers(targets: readonly SwiftTarget[]): Problem[] {
  return targets.flatMap((target) => {
    const allowed = allowedFor(target);
    if (allowed === undefined) {
      const message = `Target ${target.name} has no row in SWIFT_LAYERS (scripts/src/layers.ts). Add one.`;
      return [{ file: PACKAGE_SWIFT, message }];
    }
    return target.dependencies
      .filter((dependency) => !allowed.includes(dependency))
      .map((dependency) => ({
        file: PACKAGE_SWIFT,
        message: `${target.name} may not import ${dependency}; it may import ${allowed.join(", ") || "nothing in the package"}. (RFC 0002)`,
      }));
  });
}

function swiftFileProblem(file: string, names: ReadonlySet<string>, all: ReadonlySet<string>): string | null {
  const [folder = "", target = "", ...rest] = file.slice(KIT.length).split("/");
  if (folder !== "Sources" && folder !== "Tests") {
    return null;
  }
  if (!names.has(target)) {
    return `${target} is not a target in Package.swift.`;
  }
  if (folder === "Sources") {
    return null;
  }
  const source = `${KIT}Sources/${target.replace(/Tests$/, "")}/${rest.join("/").replace(/Tests\.swift$/, ".swift")}`;
  return all.has(source) ? null : `A test file mirrors a source file; ${source} does not exist.`;
}

/** Sources/<Target>/ and Tests/<Target>Tests/ match Package.swift, and each test file mirrors a source file. */
export function checkSwiftFiles(files: readonly string[], targets: readonly SwiftTarget[]): Problem[] {
  const names = new Set(targets.map((target) => target.name));
  const all = new Set(files);
  return files
    .filter((file) => file.startsWith(KIT) && file.endsWith(".swift") && file !== PACKAGE_SWIFT)
    .flatMap((file) => {
      const message = swiftFileProblem(file, names, all);
      return message === null ? [] : [{ file, message: `${message} (RFC 0002)` }];
    });
}

/**
 * Xcode refuses a target with two Swift files of one name, even in different
 * folders, and the Linux build does not notice. One file name per target.
 */
export function checkSwiftFileNames(files: readonly string[]): Problem[] {
  const seen = new Map<string, string>();
  return files
    .filter((file) => file.startsWith(KIT) && file.endsWith(".swift"))
    .flatMap((file) => {
      const [kind = "", target = ""] = file.slice(KIT.length).split("/");
      const key = `${kind}/${target}/${file.slice(file.lastIndexOf("/") + 1)}`;
      const first = seen.get(key);
      seen.set(key, first ?? file);
      return first === undefined
        ? []
        : [{ file, message: `${target} already has a file with this name, ${first}. Xcode refuses both. (RFC 0002)` }];
    });
}

/** The folder a TypeScript file belongs to: its package, scripts/, or the API. */
function ownerOf(file: string): string {
  const parts = file.split("/");
  if (parts[0] === "packages" || parts[0] === "apps") {
    return parts.slice(0, 2).join("/");
  }
  return parts[0] === "scripts" ? "scripts" : "";
}

function importProblem(file: string, specifier: string): string | null {
  const owner = ownerOf(file);
  if (specifier.startsWith(".")) {
    const target = normalize(join(dirname(file), specifier));
    if (owner === "" || target.startsWith(`${owner}/`)) {
      return null;
    }
    if (owner === "scripts" && !target.includes("/")) {
      return null;
    } // the root configs the checks read
    return `"${specifier}" reaches outside ${owner}. Import the other package by name (@topset/...).`;
  }
  if (owner.startsWith("packages/") && /^@topset\/(api|ios|marketing)\b/.test(specifier)) {
    return `"${specifier}": packages never import an app.`;
  }
  return null;
}

const IMPORT = /(?:^|\n)\s*(?:import|export)\b[^"'`;]*?from\s*["']([^"']+)["']|\bimport\(\s*["']([^"']+)["']\s*\)/g;

export function checkTypeScriptImports(files: readonly string[], read: (file: string) => string): Problem[] {
  return files
    .filter((file) => /\.tsx?$/.test(file) && ownerOf(file) !== "")
    .flatMap((file) =>
      [...read(file).matchAll(IMPORT)].flatMap((match) => {
        const message = importProblem(file, match[1] ?? match[2] ?? "");
        return message === null ? [] : [{ file, message: `${message} (RFC 0002)` }];
      }),
    );
}
