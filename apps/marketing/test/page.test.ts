// The built page, checked as it will be served: nothing missing, nothing broken, and light enough to open at once.
import { readFileSync } from "node:fs";
import { expect, it } from "vitest";
import { attributes, builtPage, isBuilt, pictureWeight, scriptWeight } from "./builtSite.ts";

const page = builtPage("index.html");
const { budgets } = JSON.parse(readFileSync(new URL("../../../perf-budgets.json", import.meta.url), "utf8")) as {
  budgets: { id: string; limit: number }[];
};

function limitOf(id: "site_scripts" | "site_pictures"): number {
  const budget = budgets.find((row) => row.id === id);
  if (budget === undefined) {
    throw new Error(`perf-budgets.json has no ${id}.`);
  }
  return budget.limit;
}

it("has every picture, script and stylesheet it names", () => {
  const files = [
    ...attributes(page, "img", "src"),
    ...attributes(page, "script", "src"),
    ...attributes(page, "link", "href").filter((href) => href.startsWith("/_next/")),
  ];
  expect(files.length).toBeGreaterThan(30);
  expect(files.filter((file) => !isBuilt(file))).toEqual([]);
});

it("has a section for every link to one", () => {
  const targets = attributes(page, "a", "href").filter((href) => href.startsWith("#"));
  const ids = new Set(attributes(page, "[a-z]+", "id"));
  expect(targets.length).toBeGreaterThan(4);
  expect(targets.filter((target) => !ids.has(target.slice(1)))).toEqual([]);
});

it("says what it is once, in one heading", () => {
  expect(page.match(/<h1/g)).toHaveLength(1);
});

it("keeps room for every picture before it loads", () => {
  const pictures = attributes(page, "img", "src").length;
  expect(attributes(page, "img", "width")).toHaveLength(pictures);
  expect(attributes(page, "img", "height")).toHaveLength(pictures);
});

it("loads nothing from another site", () => {
  const loaded = [...attributes(page, "script", "src"), ...attributes(page, "img", "src")];
  expect(loaded.filter((src) => !src.startsWith("/_next/"))).toEqual([]);
});

it("has a page for an address that isn't there", () => {
  expect(builtPage("404.html")).toContain("Nothing here.");
});

it("holds its scripts to their budget", () => {
  expect(scriptWeight(page)).toBeLessThanOrEqual(limitOf("site_scripts"));
});

it("holds its pictures to their budget", () => {
  expect(pictureWeight()).toBeLessThanOrEqual(limitOf("site_pictures"));
});
