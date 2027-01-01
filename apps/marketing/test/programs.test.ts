// What the page says of Topset's programs, held to the programs the app offers.
import { existsSync, readFileSync } from "node:fs";
import { expect, it } from "vitest";
import { builtPage } from "./builtSite.ts";

const catalog = new URL("../../../packages/catalog/programs.json", import.meta.url);
const { programs } = JSON.parse(readFileSync(catalog, "utf8")) as {
  programs: { id: string; versions: { days: unknown[] }[] }[];
};
const page = builtPage("index.html");
const shown = [
  ...builtPage("programs/index.html").matchAll(
    /href="\/programs\/([^/"]+)\/">(?:(?!<\/a>).)*<p[^>]*>([^<]+ days a week)<\/p><\/a>/g,
  ),
].map(([, id, days]) => ({ id, days }));

function daysOf(id: string | undefined): string | undefined {
  const counts = programs.find((program) => program.id === id)?.versions.map((version) => version.days.length);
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
  expect(shown).toHaveLength(programs.length);
  expect(shown).toEqual(shown.map(({ id }) => ({ id, days: daysOf(id) })));
});

it("counts every program", () => {
  expect(page).toContain(`See all ${programs.length}`);
});

it("has a lifter to stand for every day the finder can show", () => {
  const lifts = new Set([...page.matchAll(/\\"picture\\":\\"([a-z-]+)\\"/g)].map(([, lift]) => lift));
  expect(lifts.size).toBeGreaterThan(5);
  const missing = [...lifts].filter(
    (lift) => !existsSync(new URL(`../out/pictures/stand/${lift}.avif`, import.meta.url)),
  );
  expect(missing).toEqual([]);
});
