// search_exercises with names: every lift of a program someone brings, matched
// in one call. The lifter's own exercises are read first, and whatever the gym
// has, because the program is already written.
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { SearchExercisesOutput } from "@topset/schema/mcp/searchExercises.ts";
import { isClear, NameIndex } from "@topset/training/exerciseNameIndex.ts";
import type { z } from "zod";
import { catalogNames, searchCatalog, searchRows, suggestExercises } from "./catalog.ts";
import type { CatalogRow } from "./catalog.ts";

type Named = NonNullable<z.input<typeof SearchExercisesOutput>["named"]>[number];
type Lift = Pick<CatalogRow, "name"> & { readonly id: ExerciseID };

const OTHERS = 4;

const refOf = ({ id, name }: Lift) => ({ id, name });

function choicesFor(asked: string, own: readonly CatalogRow[]): Lift[] {
  const found = [...searchRows(own, { query: asked }), ...searchCatalog({ query: asked })];
  return found.length > 0 ? found : suggestExercises(asked, OTHERS);
}

/** Each name with the lift it means, whether that is sure, and what else it could be. */
export function namedLifts(names: readonly string[], own: readonly CatalogRow[]): Named[] {
  const mine = new NameIndex(own);
  return names.map((asked) => {
    const ranked = [mine.rank(asked), catalogNames().rank(asked)].find((matches) => isClear(matches));
    const clear = ranked?.[0]?.row;
    const choices = choicesFor(asked, own);
    const others = choices.filter((row) => row.id !== clear?.id).slice(0, OTHERS);
    return {
      asked,
      sure: clear !== undefined,
      match: clear === undefined ? null : refOf(clear),
      others: others.map((row) => refOf(row)),
    };
  });
}

/** "31 lifts looked up: 28 sure, 3 to check." */
export function namedHeadline(named: readonly Named[]): string {
  const sure = named.filter((row) => row.sure).length;
  const check = named.length - sure;
  return `${named.length} ${named.length === 1 ? "lift" : "lifts"} looked up: ${sure} sure${check === 0 ? "" : `, ${check} to check`}.`;
}
