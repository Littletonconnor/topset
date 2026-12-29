// The four weeks on each program's page: they climb the way the program says it does.
import { expect, it } from "vitest";
import { PROGRAMS } from "../src/parts/catalog.ts";
import { programPage } from "../src/parts/programPages.ts";
import { exampleFor } from "../src/parts/weeks.ts";

const heading = ({ top }: { readonly top: string }) => top;

const pages = PROGRAMS.map(({ id }) => programPage(id));
const byWeight = pages.filter((page) => page.harder === undefined && exampleFor(page).lift.percent === undefined);

it.each(pages)("shows four weeks of a lift that $program.name has", (page) => {
  const { lift, weeks } = exampleFor(page);
  expect(weeks).toHaveLength(4);
  expect(page.version.days.flatMap(({ lifts }) => lifts)).toContain(lift);
});

it.each(byWeight)("adds 5 lb in $program.name after a week of full sets", (page) => {
  const { lift, weeks } = exampleFor(page);
  const [first = 0, ...rest] = weeks.map(({ top }) => Number(/^([\d.]+) lb$/.exec(top)?.[1]));
  expect(rest).toEqual([first, first, first + 5]);
  expect(weeks[2]?.under).toBe(Array.from({ length: lift.sets }, () => lift.reps.max).join(", "));
});

it("climbs by percent, then backs off", () => {
  expect(exampleFor(programPage("strong-by-percent")).weeks.map(heading)).toEqual(["75%", "80%", "85%", "65%"]);
});

it("climbs by reps where there is no weight to add", () => {
  expect(exampleFor(programPage("no-weights")).weeks.map(heading)).toEqual(["8 reps", "12 reps", "16 reps", "20 reps"]);
});
