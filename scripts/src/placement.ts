// Every file has one home (RFC 0002, parts 2, 4 and 5). Given a list of repo
// paths, returns each one that sits outside its home, with where it belongs.
import type { Problem } from "./problem.ts";

const TOP_FOLDERS = new Set(["apps", "packages", "rfc", "scripts", ".github"]);
const TOP_FILES = new Set([
  ".gitattributes",
  ".gitignore",
  ".mcp.json",
  ".nvmrc",
  ".oxfmtrc.json",
  ".swift-format",
  ".swift-version",
  ".swiftlint.yml",
  ".xcode-version",
  "AGENTS.md",
  "CLAUDE.md",
  "README.md",
  "oxlint.config.ts",
  "package.json",
  "pnpm-lock.yaml",
  "perf-budgets.json",
  "pnpm-workspace.yaml",
  "tsconfig.base.json",
  "turbo.json",
]);
// Files a tool reads from a fixed path outside the folders above.
const TOOL_FILES = new Set([".railway/railway.ts"]);
const APPS = new Set(["api", "ios", "marketing"]);
const PACKAGES = new Set(["catalog", "schema", "tokens", "training"]);
const API_LAYERS = new Set(["config", "db", "http", "mcp", "services"]);
/** The marketing site: pages in app/, what they are made of in sections/, and what those share in parts/. */
const SITE_LAYERS = new Set(["app", "sections", "parts"]);
const CATCH_ALL = /^(utils?|helpers?|common|misc|shared|core|extensions?)$/i;
const SWIFT_HOMES = [
  "apps/ios/Topset/",
  "apps/ios/TopsetWidgets/",
  "apps/ios/TopsetShare/",
  "apps/ios/TopsetWatch/",
  "apps/ios/TopsetWatchFace/",
  "apps/ios/TopsetUITests/",
  "apps/ios/Packages/TopsetKit/Sources/",
  "apps/ios/Packages/TopsetKit/Tests/",
  // The generated API types and their test, which only Linux builds (apps/ios/scripts/linux.sh).
  "apps/ios/Packages/APITypes/Sources/",
  "apps/ios/Packages/APITypes/Tests/",
  // Apple's frameworks as Linux sees them, so the whole app compiles there (scripts/src/linuxKit.ts).
  "apps/ios/StandIns/Sources/",
  "apps/ios/StandIns/Tests/",
];

function topLevel(file: string): string | null {
  const [first = "", ...rest] = file.split("/");
  if (rest.length === 0) {
    return TOP_FILES.has(first) ? null : "Top-level files are fixed; put this in a package.";
  }
  if (!TOP_FOLDERS.has(first)) {
    return `Top-level folders are ${[...TOP_FOLDERS].join(", ")}. Move it into one.`;
  }
  const [second = ""] = rest;
  if (first === "apps" && !APPS.has(second)) {
    return "apps/ holds ios/, api/ and marketing/ only.";
  }
  if (first === "packages" && !PACKAGES.has(second)) {
    return "packages/ holds schema, training, catalog and tokens.";
  }
  return null;
}

function catchAllName(file: string): string | null {
  const segments = file.split("/").map((segment) => segment.replace(/(\.test)?\.[a-z]+$/i, ""));
  const bad = segments.find((segment) => CATCH_ALL.test(segment));
  return bad === undefined ? null : `"${bad}" is a catch-all name. Name it after what it does.`;
}

/** apps/api/: src/ by layer, plus scripts/, test/ and Drizzle Kit's config (RFC 0010, part 10). */
function apiHome(parts: readonly string[]): string | null {
  const [src, layer = "", file] = parts;
  if (parts.length === 1 && src === "drizzle.config.ts") {
    return null;
  }
  if (src === "scripts" || src === "test") {
    return null;
  }
  if (src !== "src") {
    return "API code lives in apps/api/src/, scripts/ or test/.";
  }
  if (file === undefined || API_LAYERS.has(layer)) {
    return null;
  }
  return `apps/api/src/ has the layers ${[...API_LAYERS].join(", ")}. Move it into one.`;
}

/** apps/marketing/: src/ by layer, plus test/ and Next's config. */
function siteHome(parts: readonly string[]): string | null {
  const [src, layer = ""] = parts;
  if ((parts.length === 1 && src === "next.config.ts") || src === "test") {
    return null;
  }
  if (src === "src" && parts.length > 2 && SITE_LAYERS.has(layer)) {
    return null;
  }
  return `The site's code lives in apps/marketing/src/, in ${[...SITE_LAYERS].join("/, ")}/. Its tests live in test/.`;
}

/** The apps with TypeScript of their own, and where each keeps it. */
const APP_HOMES = new Map([
  ["api", apiHome],
  ["marketing", siteHome],
]);

function scriptsHome(parts: readonly string[]): string | null {
  return parts.length === 2 || parts[1] === "src" ? null : "Put it in scripts/src/.";
}

function typeScriptHome(file: string): string | null {
  const parts = file.split("/");
  if (parts.length === 1) {
    return null;
  }
  if (parts[0] === "scripts") {
    return scriptsHome(parts);
  }
  const appHome = parts[0] === "apps" ? APP_HOMES.get(parts[1] ?? "") : undefined;
  if (appHome !== undefined) {
    return appHome(parts.slice(2));
  }
  if (parts[0] === "packages" && ["src", "test", "scripts"].includes(parts[2] ?? "")) {
    return null;
  }
  return "TypeScript lives in a package's src/, test/ or scripts/ folder.";
}

function testHome(file: string, all: ReadonlySet<string>): string | null {
  if (!file.endsWith(".test.ts")) {
    return null;
  }
  if (/^(packages\/[^/]+|apps\/(?:api|marketing))\/test\//.test(file)) {
    return null;
  }
  const subject = file.replace(/\.test\.ts$/, ".ts");
  return all.has(subject) ? null : `A test sits beside the file it tests; ${subject} does not exist.`;
}

function swiftHome(file: string): string | null {
  if (file === "apps/ios/Packages/TopsetKit/Package.swift" || file === "scripts/openapi/Package.swift") {
    return null;
  }
  if (SWIFT_HOMES.some((home) => file.startsWith(home))) {
    return null;
  }
  return "Swift lives in TopsetKit's Sources/ or Tests/, or in an Xcode target folder. StandIns/ declares Apple's frameworks for Linux, and scripts/openapi/Package.swift pins the API generator.";
}

function homeFor(file: string, all: ReadonlySet<string>): string | null {
  if (TOOL_FILES.has(file)) {
    return null;
  }
  if (file.includes(".symbolset/")) {
    return "Interface icons are SF Symbols, so a custom symbol has no home. Exercise drawings are image sets.";
  }
  const top = topLevel(file) ?? catchAllName(file);
  if (top !== null) {
    return top;
  }
  if (/\.tsx?$/.test(file)) {
    return typeScriptHome(file) ?? testHome(file, all);
  }
  if (file.endsWith(".swift")) {
    return swiftHome(file);
  }
  return null;
}

export function checkPlacement(files: readonly string[]): Problem[] {
  const all = new Set(files);
  return files.flatMap((file) => {
    const message = homeFor(file, all);
    return message === null ? [] : [{ file, message: `${message} (RFC 0002)` }];
  });
}
