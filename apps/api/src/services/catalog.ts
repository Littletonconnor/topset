// The exercise catalog, read once and indexed. Search matches names and
// aliases word by word, so "ohp", "incline press", "rdl" and "dips" all find
// their lift.
import catalogFile from "@topset/catalog/exercises.json" with { type: "json" };
import { CatalogExercise } from "@topset/schema/exercise.ts";
import type { Equipment, MovementPattern, Muscle } from "@topset/schema/vocab.ts";
import { indexCatalog } from "@topset/training/volume.ts";
import type { Catalog } from "@topset/training/volume.ts";
import { z } from "zod";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

export type CatalogRow = z.infer<typeof CatalogExercise>;

let loaded: { rows: readonly CatalogRow[]; byId: ReadonlyMap<string, CatalogRow>; math: Catalog } | null = null;

/** Parsed on first use: the schema checks every row, so nothing downstream guesses. */
function catalog() {
  if (loaded === null) {
    const rows = z.array(CatalogExercise).parse(catalogFile.exercises);
    loaded = { rows, byId: new Map(rows.map((row) => [row.id, row])), math: indexCatalog(rows) };
  }
  return loaded;
}

export const exerciseById = (id: string): CatalogRow | undefined => catalog().byId.get(id);

/** The catalog in the shape packages/training reads. */
export const trainingCatalog = (): Catalog => catalog().math;

export interface CatalogFilters {
  readonly query?: string | undefined;
  readonly movementPattern?: MovementPattern | undefined;
  readonly muscle?: Muscle | undefined;
  readonly equipment?: Equipment | undefined;
}

/** Lowercase words; apostrophes drop and any other mark splits, so "Farmer's" is "farmers" and "pull-up" is "pull up". */
const words = (text: string): string[] =>
  text
    .toLowerCase()
    .replaceAll(/['’]/g, "")
    .split(/[^a-z0-9]+/)
    .filter(Boolean);

/** A plural query word as its singular, so "dips" finds "Chest Dip"; two-letter words and "ss" endings stay. */
const stem = (word: string): string =>
  word.length > 2 && word.endsWith("s") && !word.endsWith("ss") ? word.slice(0, -1) : word;

/** The fields search reads, which catalog rows and the lifter's own exercises share. */
export type Searchable = Pick<
  CatalogRow,
  "name" | "aliases" | "movement_pattern" | "equipment" | "primary_muscles" | "secondary_muscles"
>;

/** A row's name and aliases as words, split once per row rather than once per search. */
const keys = new WeakMap<
  Searchable,
  { readonly name: string[]; readonly aliases: string[][]; readonly phrases: Set<string> }
>();

function keyOf(row: Searchable) {
  let key = keys.get(row);
  if (key === undefined) {
    const name = words(row.name);
    const aliases = row.aliases.map((alias) => words(alias));
    key = { name, aliases, phrases: new Set([name, ...aliases].map((phrase) => phrase.join(" "))) };
    keys.set(row, key);
  }
  return key;
}

/** 0: exact name or alias; 1: every query word starts a word of the name; 2: of an alias; null: no match. */
function matchRank(row: Searchable, query: string): number | null {
  const wanted = words(query);
  const stems = wanted.map((word) => stem(word));
  const key = keyOf(row);
  if (key.phrases.has(wanted.join(" ")) || key.phrases.has(stems.join(" "))) {
    return 0;
  }
  const covers = (phrase: string[]) => stems.every((w) => phrase.some((word) => word.startsWith(w)));
  if (covers(key.name)) {
    return 1;
  }
  return key.aliases.some(covers) ? 2 : null;
}

function passesFilters(row: Searchable, filters: CatalogFilters): boolean {
  if (filters.movementPattern !== undefined && row.movement_pattern !== filters.movementPattern) {
    return false;
  }
  if (filters.equipment !== undefined && !row.equipment.includes(filters.equipment)) {
    return false;
  }
  const muscle = filters.muscle;
  return muscle === undefined || row.primary_muscles.includes(muscle) || row.secondary_muscles.includes(muscle);
}

/** Matching catalog rows, best match first, then by name. */
export function searchCatalog(filters: CatalogFilters): CatalogRow[] {
  return searchRows(catalog().rows, filters);
}

/** Matching rows of any list, such as the lifter's own exercises, best match first, then by name. */
export function searchRows<Row extends Searchable>(rows: readonly Row[], filters: CatalogFilters): Row[] {
  const ranked: { row: Row; rank: number }[] = [];
  for (const row of rows) {
    if (!passesFilters(row, filters)) {
      continue;
    }
    const rank = filters.query === undefined ? 0 : matchRank(row, filters.query);
    if (rank !== null) {
      ranked.push({ row, rank });
    }
  }
  return ranked.toSorted((a, b) => a.rank - b.rank || a.row.name.localeCompare(b.row.name)).map(({ row }) => row);
}

/** Close matches for a mistyped id: "low-incline-bench" → the low-incline presses. */
export function suggestExercises(id: string, limit = 5): CatalogRow[] {
  const exact = searchCatalog({ query: id.replaceAll(/[-_]/g, " ") });
  if (exact.length > 0) {
    return exact.slice(0, limit);
  }
  const wanted = words(id);
  return catalog()
    .rows.map((row) => ({ row, hits: wanted.filter((w) => words(row.name).includes(w)).length }))
    .filter(({ hits }) => hits > 0)
    .toSorted((a, b) => b.hits - a.hits || a.row.name.localeCompare(b.row.name))
    .slice(0, limit)
    .map(({ row }) => row);
}

/** Whether a gym with this equipment can do the exercise: it has every implement listed. */
export function gymCanLoad(row: Pick<CatalogRow, "equipment">, equipment: readonly Equipment[]): boolean {
  return row.equipment.every((item) => item === "bodyweight" || equipment.includes(item));
}

/** The failure for an exercise id that is in neither the catalog nor the lifter's own. */
export function unknownExercise(id: string): Failure {
  const suggestions = suggestExercises(id).map((row) => ({ id: row.id, name: row.name }));
  return failure(
    "unknown_exercise",
    {
      message: `No exercise with id "${id}".`,
      fix: suggestions.length > 0 ? "Use one of the suggestions, or call search_exercises." : "Call search_exercises.",
    },
    { suggestions },
  );
}
