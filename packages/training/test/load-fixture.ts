import { readFileSync } from "node:fs";

/** Fixtures are JSON so the Swift port can run the very same cases. */
export function fixture(name: string): unknown {
  const url = new URL(`../fixtures/${name}.json`, import.meta.url);
  return JSON.parse(readFileSync(url, "utf8"));
}
