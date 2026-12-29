// pnpm check <file>: the fast loop to run after each edit. Formatting, then
// lint, types and the tests related to that one file, in the package that owns
// it. pnpm verify is still the definition of done.
import { spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const FORMATTED = /\.(tsx?|css|json|md|ya?ml)$/;

function run(
  label: string,
  command: string,
  args: { readonly argv: readonly string[]; readonly cwd: string },
): boolean {
  process.stdout.write(`check: ${label}\n`);
  const result = spawnSync(command, args.argv, { cwd: args.cwd, stdio: "inherit" });
  return result.status === 0;
}

/** The folder of the nearest package.json above the file, inside the repo. */
function packageOf(file: string): string {
  let dir = dirname(file);
  while (dir.startsWith(root) && !existsSync(join(dir, "package.json"))) {
    dir = dirname(dir);
  }
  return dir.startsWith(root) ? dir : root;
}

function checkTypeScript(file: string, pkg: string): boolean[] {
  const config = relative(pkg, join(root, "oxlint.config.ts"));
  const local = relative(pkg, file);
  return [
    run("lint", "pnpm", { argv: ["exec", "oxlint", "-c", config, "--deny-warnings", local], cwd: pkg }),
    run("types", "pnpm", { argv: ["exec", "tsc", "--noEmit"], cwd: pkg }),
    run("related tests", "pnpm", {
      argv: ["exec", "vitest", "related", "--run", "--passWithNoTests", local],
      cwd: pkg,
    }),
  ];
}

/** The Swift target a file is in: a TopsetKit target, or an Xcode target named after its folder. */
const SWIFT_TARGET = /apps\/ios\/(?:Packages\/TopsetKit\/(?:Sources|Tests)\/(\w+)|(Topset\w*))\//;

function checkSwift(file: string): boolean[] {
  const results = [
    run("format", "node", { argv: ["scripts/swift.ts", "format:check", file], cwd: root }),
    run("lint", "node", { argv: ["scripts/swift.ts", "lint", file], cwd: root }),
  ];
  const match = SWIFT_TARGET.exec(file);
  const target = match?.[1] ?? match?.[2];
  if (target !== undefined) {
    const mode = target.endsWith("Tests") && target !== "TopsetUITests" ? "test" : "target";
    results.push(run(`Swift ${mode}`, "apps/ios/scripts/linux.sh", { argv: [mode, target], cwd: root }));
  }
  return results;
}

function checkFile(file: string): boolean {
  const results: boolean[] = [];
  if (FORMATTED.test(file)) {
    results.push(run("format", "pnpm", { argv: ["exec", "oxfmt", "--check", file], cwd: root }));
  }
  if (/\.tsx?$/.test(file)) {
    results.push(...checkTypeScript(file, packageOf(file)));
  }
  if (file.endsWith(".css")) {
    results.push(
      run("lint", "pnpm", { argv: ["exec", "stylelint", "--max-warnings", "0", file], cwd: packageOf(file) }),
    );
  }
  if (file.endsWith(".md")) {
    results.push(run("instruction files", "node", { argv: ["scripts/checkAgents.ts"], cwd: root }));
  }
  if (file.endsWith(".swift")) {
    results.push(...checkSwift(file));
  }
  return results.every(Boolean);
}

const files = process.argv.slice(2).map((file) => resolve(process.env.INIT_CWD ?? process.cwd(), file));
if (files.length === 0) {
  process.stderr.write("Usage: pnpm check <file> [file...]\n");
  process.exitCode = 2;
} else {
  const missing = files.filter((file) => !existsSync(file));
  for (const file of missing) {
    process.stderr.write(`check: ${relative(root, file)} does not exist\n`);
  }
  const ok = files.filter((file) => existsSync(file)).map((file) => checkFile(file));
  process.exitCode = missing.length === 0 && ok.every(Boolean) ? 0 : 1;
}
