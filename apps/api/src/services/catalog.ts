// The exercise catalog, read once and indexed. Search matches names and
// aliases word by word ("ohp", "rdl", "dips"), and reads another app's name for
// the same lift ("Skullcrusher (EZ Bar)") through the shared name index.
import { AsyncLocalStorage } from "node:async_hooks";
import catalogFile from "@topset/catalog/exercises.json" with { type: "json" };
import { CatalogExercise } from "@topset/schema/exercise.ts";
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { Equipment } from "@topset/schema/equipment.ts";
import type { MovementPattern, Muscle } from "@topset/schema/vocab.ts";
import { EXACT, NameIndex } from "@topset/training/exerciseNameIndex.ts";
import { nameWords } from "@topset/training/exerciseNames.ts";
import { indexCatalog } from "@topset/training/volume.ts";
import type { Catalog } from "@topset/training/volume.ts";
import { z } from "zod";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

/** A lift as the training rules read it: a catalog row, or one of the lifter's own. */
export type CatalogRow = Omit<z.infer<typeof CatalogExercise>, "id"> & { readonly id: ExerciseID };

let loaded: {
  rows: readonly CatalogRow[];
  byId: ReadonlyMap<string, CatalogRow>;
  math: Catalog;
  names: NameIndex<CatalogRow>;
} | null = null;

/** Parsed on first use: the schema checks every row, so nothing downstream guesses. */
function catalog() {
  if (loaded === null) {
    const rows = z.array(CatalogExercise).parse(catalogFile.exercises);
    loaded = {
      rows,
      byId: new Map(rows.map((row) => [row.id, row])),
      math: indexCatalog(rows),
      names: new NameIndex(rows),
    };
  }
  return loaded;
}

/** The lifter's own exercises for the call being answered. AsyncLocalStorage keeps each request's to itself. */
const own = new AsyncLocalStorage<{ byId: ReadonlyMap<string, CatalogRow>; math: Catalog | null }>();

/** Runs `work` with these exercises known next to the catalog, so a program or a log can name them. */
export function withOwnExercises<T>(rows: readonly CatalogRow[], work: () => T): T {
  return own.run({ byId: new Map(rows.map((row) => [row.id, row])), math: null }, work);
}

/** The lift under this id: the catalog's, else one of the lifter's own in a call that loaded them. */
export const exerciseById = (id: string): CatalogRow | undefined =>
  catalog().byId.get(id) ?? own.getStore()?.byId.get(id);

/** Every known lift in the shape packages/training reads. Copied for the lifter's own only once something counts sets. */
export function trainingCatalog(): Catalog {
  const mine = own.getStore();
  if (mine === undefined || mine.byId.size === 0) {
    return catalog().math;
  }
  mine.math ??= new Map([...catalog().math, ...indexCatalog([...mine.byId.values()])]);
  return mine.math;
}

export interface CatalogFilters {
  readonly query?: string | undefined;
  readonly movementPattern?: MovementPattern | undefined;
  readonly muscle?: Muscle | undefined;
  readonly equipment?: Equipment | undefined;
}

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
    const name = nameWords(row.name);
    const aliases = row.aliases.map((alias) => nameWords(alias));
    key = { name, aliases, phrases: new Set([name, ...aliases].map((phrase) => phrase.join(" "))) };
    keys.set(row, key);
  }
  return key;
}

/** 0: exact name or alias; 1: every query word starts a word of the name; 2: of an alias; null: no match. */
function matchRank(row: Searchable, wanted: readonly string[]): number | null {
  const key = keyOf(row);
  if (key.phrases.has(wanted.join(" "))) {
    return 0;
  }
  const covers = (phrase: string[]) => wanted.every((w) => phrase.some((word) => word.startsWith(w)));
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

/** Ties put the plain lift before its variations: "Back Squat", then "1¼ Back Squat". */
const plainFirst = (a: Searchable, b: Searchable): number =>
  keyOf(a).name.length - keyOf(b).name.length || a.name.localeCompare(b.name);

/** The name index over the catalog, for a name read once. */
export const catalogNames = (): NameIndex<CatalogRow> => catalog().names;

/** Matching catalog rows, best match first, then the plainest name. */
export function searchCatalog(filters: CatalogFilters): CatalogRow[] {
  const { rows, names } = catalog();
  return searchRows(rows, filters, names);
}

/** The search tier: 0 the same words as a name or alias, in any order; then matchRank's; 3 only the name index. */
function rankOf(row: Searchable, wanted: readonly string[] | null, score: number | undefined): number | null {
  if (wanted === null) {
    return 0;
  }
  if (wanted.length === 0) {
    return null;
  }
  if (score !== undefined && score >= EXACT) {
    return 0;
  }
  return matchRank(row, wanted) ?? (score === undefined ? null : 3);
}

/**
 * Matching rows of any list, such as the lifter's own exercises, best match first, then the plainest name. Words
 * that start the name or an alias come first; then rows the name index finds, so "Overhead Triceps Extension (Rope)" finds the
 * cable extension done with a rope.
 */
export function searchRows<Row extends Searchable>(
  rows: readonly Row[],
  filters: CatalogFilters,
  names = new NameIndex<Row>(rows),
): Row[] {
  const wanted = filters.query === undefined ? null : nameWords(filters.query);
  const scores =
    filters.query === undefined ? null : new Map(names.rank(filters.query).map((match) => [match.row, match.score]));
  const ranked: { row: Row; rank: number; score: number }[] = [];
  for (const row of rows) {
    if (!passesFilters(row, filters)) {
      continue;
    }
    const score = scores?.get(row);
    const rank = rankOf(row, wanted, score);
    if (rank !== null) {
      ranked.push({ row, rank, score: score ?? Number.NEGATIVE_INFINITY });
    }
  }
  return ranked
    .toSorted((a, b) => a.rank - b.rank || b.score - a.score || plainFirst(a.row, b.row))
    .map(({ row }) => row);
}

/** Close matches for a mistyped id: "low-incline-bench" → the low-incline presses. */
export function suggestExercises(id: string, limit = 5): CatalogRow[] {
  const exact = searchCatalog({ query: id.replaceAll(/[-_]/g, " ") });
  if (exact.length > 0) {
    return exact.slice(0, limit);
  }
  const wanted = nameWords(id);
  return catalog()
    .rows.map((row) => ({ row, hits: wanted.filter((w) => nameWords(row.name).includes(w)).length }))
    .filter(({ hits }) => hits > 0)
    .toSorted((a, b) => b.hits - a.hits || plainFirst(a.row, b.row))
    .slice(0, limit)
    .map(({ row }) => row);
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
