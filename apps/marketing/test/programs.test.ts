// What the page says of Topset's programs, held to the programs the app offers.
import { existsSync, readFileSync } from "node:fs";
import { expect, it } from "vitest";
import { builtPage } from "./builtSite.ts";

const catalog = new URL("../../../packages/catalog/programs.json", import.meta.url);
const { programs } = JSON.parse(readFileSync(catalog, "utf8")) as {
  programs: { name: string; versions: { days: unknown[] }[] }[];
};
const page = builtPage("index.html");
const shown = [...page.matchAll(/<h3>([^<]+)<\/h3><p[^>]*>([^<]+ days a week)<\/p>/g)].map(([, name, days]) => ({
  name,
  days,
}));

function daysOf(name: string | undefined): string | undefined {
  const counts = programs.find((program) => program.name === name)?.versions.map((version) => version.days.length);
  if (counts === undefined) {
    return undefined;
  }
  const [least, most] = [Math.min(...counts), Math.max(...counts)];
  if (least === most) {
    return `${least} days a week`;
  }
  return `${least} ${most === least + 1 ? "or" : "to"} ${most} days a week`;
}

it("gives each program the days it has in the app", () => {
  expect(shown.length).toBeGreaterThan(4);
  expect(shown).toEqual(shown.map(({ name }) => ({ name, days: daysOf(name) })));
});

it("counts every program", () => {
  expect(page).toContain(`${programs.length} are ready to start.`);
});

it("has a lifter to stand for every day the finder can show", () => {
  const lifts = new Set([...page.matchAll(/\\"picture\\":\\"([a-z-]+)\\"/g)].map(([, lift]) => lift));
  expect(lifts.size).toBeGreaterThan(5);
  const missing = [...lifts].filter(
    (lift) => !existsSync(new URL(`../out/pictures/stand/${lift}.avif`, import.meta.url)),
  );
  expect(missing).toEqual([]);
});
