import { expect, test } from "vitest";
import { checkPins } from "./pins.ts";

test("accepts exact versions and workspace links", () => {
  const manifest = {
    dependencies: { zod: "4.6.7", "@topset/schema": "workspace:*" },
    devDependencies: { x: "1.0.0-rc.1" },
  };
  expect(checkPins(["apps/api/package.json"], () => JSON.stringify(manifest))).toEqual([]);
});

test("names every range, tag or wildcard", () => {
  const manifest = { dependencies: { a: "^1.2.3", b: "~1.2.3" }, devDependencies: { c: "latest", d: "*" } };
  const problems = checkPins(["package.json", "README.md"], () => JSON.stringify(manifest));
  expect(problems.map((problem) => problem.message.split(" is ")[0])).toEqual(["a", "b", "c", "d"]);
});
