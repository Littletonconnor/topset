// What `pnpm <name>` can run from a folder: a script in the root or the
// nearest package.json, a pnpm built-in, or a tool installed in node_modules.
import { existsSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";

const BUILT_INS = new Set(["add", "dlx", "exec", "install", "remove", "run", "update"]);

function scriptsIn(packageJson: string): string[] {
  if (!existsSync(packageJson)) {
    return [];
  }
  const parsed: unknown = JSON.parse(readFileSync(packageJson, "utf8"));
  if (typeof parsed !== "object" || parsed === null || !("scripts" in parsed)) {
    return [];
  }
  const { scripts } = parsed;
  return typeof scripts === "object" && scripts !== null ? Object.keys(scripts) : [];
}

/** The folder of the nearest package.json at or above `dir`, stopping at the root. */
function packageDir(root: string, dir: string): string {
  let current = dir;
  while (current !== "." && current !== "" && !existsSync(join(root, current, "package.json"))) {
    current = dirname(current);
  }
  return current === "" ? "." : current;
}

export function commandChecker(root: string): (file: string, name: string) => boolean {
  return (file, name) => {
    const pkg = packageDir(root, dirname(file));
    const scripts = new Set([...scriptsIn(join(root, "package.json")), ...scriptsIn(join(root, pkg, "package.json"))]);
    if (scripts.has(name) || BUILT_INS.has(name)) {
      return true;
    }
    return [root, join(root, pkg)].some((dir) => existsSync(join(dir, "node_modules", ".bin", name)));
  };
}
