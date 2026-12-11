// What Topset's own lint rules share: Oxlint's rule type and paths from the repository root.
import { relative, resolve } from "node:path";
import type { RuleTester } from "oxlint/plugins-dev";

/** A lint rule as Oxlint's JavaScript plugin interface defines it. */
export type Rule = Parameters<RuleTester["run"]>[1];

/** The repository root, so rules match the same paths whichever folder Oxlint runs from. */
export const REPO_ROOT = resolve(import.meta.dirname, "../../..");

/** The file's path from the repository root, such as apps/api/src/services/notes.ts. */
export function repoPath(filename: string): string {
  return relative(REPO_ROOT, resolve(REPO_ROOT, filename));
}

/** Test files are checked by the test rules, not the product rules. */
export function isTest(path: string): boolean {
  return path.endsWith(".test.ts") || path.split("/").includes("test");
}
