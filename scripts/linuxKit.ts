// Writes apps/ios/build/kit, the package that builds the whole iPhone app on
// Linux (src/linuxKit.ts), for apps/ios/scripts/linux.sh. A file is written only when it
// changed, so the next build compiles only that, also in CI where the folder comes from a cache and
// everything else is newly checked out. Prints the tests to skip.
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import {
  MACRO_PLUGIN,
  MAC_ONLY_TESTS,
  STAND_INS,
  importsIn,
  linuxManifest,
  linuxSource,
  parseMacOnlyTests,
  speedTests,
} from "./src/linuxKit.ts";
import { parsePackageSwift } from "./src/swiftPackage.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const ios = join(root, "apps/ios");
const kit = join(ios, "Packages/TopsetKit");
const out = join(ios, "build/kit");

/** The Xcode targets' own folders. The UI tests only compile here: they drive a running app. */
const FOLDERS = ["Topset", "TopsetWidgets", "TopsetShare", "TopsetWatch", "TopsetWatchFace", "TopsetUITests"];

/** Tests that open the whole app through the stand-ins, so only Linux has them. */
const LINUX_TESTS = "StandIns/Tests/WholeAppTests";

const readText = (file: string): string => readFileSync(file, "utf8");

/** Every file under a folder. A linked folder is never entered, so clearing the scratch folder can't reach out of it. */
function filesIn(dir: string): string[] {
  return existsSync(dir)
    ? readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
        const path = join(dir, entry.name);
        if (entry.isDirectory()) {
          return filesIn(path);
        }
        return statSync(path).isFile() ? [path] : [];
      })
    : [];
}

function writeChanged(file: string, bytes: Buffer): void {
  if (existsSync(file) && readFileSync(file).equals(bytes)) {
    return;
  }
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, bytes);
}

/** Copies a folder. The app's own Swift is rewritten where Linux's compiler can't read it. */
function mirror(from: string, to: string, { app = true, swiftOnly = false } = {}): string[] {
  return filesIn(from)
    .filter((file) => !swiftOnly || file.endsWith(".swift"))
    .map((file) => {
      const copy = join(to, relative(from, file));
      const bytes = readFileSync(file);
      const rewritten = app && file.endsWith(".swift");
      writeChanged(copy, rewritten ? Buffer.from(linuxSource(bytes.toString("utf8"))) : bytes);
      return copy;
    });
}

const standIns = join(root, STAND_INS, "Sources");
const types = join(ios, "Packages/APITypes");
const kept = new Set([
  ...mirror(join(kit, "Sources"), join(out, "Sources")),
  ...mirror(join(kit, "Tests"), join(out, "Tests")),
  ...mirror(join(types, "Sources"), join(out, "Sources")),
  ...mirror(join(types, "Tests"), join(out, "Tests")),
  ...FOLDERS.flatMap((name) => mirror(join(ios, name), join(out, "Sources", name), { swiftOnly: true })),
  ...mirror(standIns, join(out, "StandIns"), { app: false }),
  ...mirror(join(ios, LINUX_TESTS), join(out, "Tests", basename(LINUX_TESTS))),
]);
for (const file of ["Sources", "Tests", "StandIns"].flatMap((folder) => filesIn(join(out, folder)))) {
  if (!kept.has(file)) {
    rmSync(file);
  }
}

const modules = readdirSync(standIns)
  .filter((name) => name !== MACRO_PLUGIN)
  .toSorted()
  .map((name) => ({
    name,
    code: filesIn(join(standIns, name)).map(readText).join("\n"),
  }));
const packageSwift = readFileSync(join(kit, "Package.swift"), "utf8");
const targets = new Set(parsePackageSwift(packageSwift).map(({ name }) => name));
const appFolder = (folder: string) => ({
  name: basename(folder),
  dependencies: importsIn(filesIn(folder).map(readText).join("\n")).filter((module) => targets.has(module)),
});
const manifest = linuxManifest(packageSwift, modules, {
  folders: FOLDERS.map((name) => appFolder(join(out, "Sources", name))),
  tests: appFolder(join(ios, LINUX_TESTS)),
});
writeChanged(join(out, "Package.swift"), Buffer.from(manifest));

const tests = join(kit, "Tests");
const skipped = [
  ...parseMacOnlyTests(readText(join(root, MAC_ONLY_TESTS))).map(({ name }) => name),
  ...filesIn(tests)
    .filter((file) => file.endsWith(".swift"))
    .flatMap((file) => speedTests(relative(tests, file).split("/")[0] ?? "", readText(file))),
];
// A regular expression each, matched from the start to the end of the test's name.
process.stdout.write(skipped.map((name) => `^${name.replaceAll(".", String.raw`\.`)}(?![A-Za-z0-9_])\n`).join(""));
