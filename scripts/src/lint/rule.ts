// What Topset's own lint rules share: Oxlint's rule type, paths from the repository root and the API's logger.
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

/** A piece of code as Oxlint hands it over, read without its full type. */
export interface Node {
  readonly type: string;
  readonly range: [number, number];
  readonly [key: string]: unknown;
}

export const isNode = (value: unknown): value is Node =>
  typeof value === "object" && value !== null && "type" in value && typeof value.type === "string";

/** `logger` or `<anything>.logger`: the API's Logger, by the name it is always given. */
export function isLogger(object: unknown): boolean {
  if (!isNode(object)) {
    return false;
  }
  if (object.type === "Identifier") {
    return object.name === "logger";
  }
  return object.type === "MemberExpression" && isNode(object.property) && object.property.name === "logger";
}
