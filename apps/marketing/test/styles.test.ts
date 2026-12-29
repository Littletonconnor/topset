// A class a component asks for is in its stylesheet. CSS Modules answer a missing one with nothing, and the page
// just looks wrong.
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { expect, it } from "vitest";

const SRC = join(import.meta.dirname, "../src");
const components = readdirSync(SRC, { recursive: true, encoding: "utf8" }).filter((file) => file.endsWith(".tsx"));

/** "styles.words" for each class `file` uses and its stylesheet lacks. */
function missing(file: string): string[] {
  const source = readFileSync(join(SRC, file), "utf8");
  const code = source.replaceAll(/^import .*$/gm, "");
  return [...source.matchAll(/import (\w+) from "([^"]+\.module\.css)"/g)].flatMap(([, name = "", path = ""]) => {
    const css = readFileSync(join(SRC, dirname(file), path), "utf8");
    const used = [...code.matchAll(new RegExp(`\\b${name}\\.(\\w+)`, "g"))].map((match) => match[1] ?? "");
    return used.filter((wanted) => !new RegExp(`\\.${wanted}\\b`).test(css)).map((wanted) => `${name}.${wanted}`);
  });
}

it.each(components)("%s uses only classes that exist", (file) => {
  expect(missing(file)).toEqual([]);
});
