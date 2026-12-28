// search_exercises: the lifter's own exercises, then catalog matches, limited
// by default to what the lifter keeps in their gym, each with when they last did
// it and their current e1RM.
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { SearchExercisesInput, SearchExercisesOutput } from "@topset/schema/mcp/searchExercises.ts";
import { formatSet } from "@topset/training/display.ts";
import type { LiftHistory } from "@topset/training/exposures.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { searchCatalog, searchRows } from "./catalog.ts";
import { gymCanLoad } from "./gymKit.ts";
import type { CatalogRow } from "./catalog.ts";
import { listCustomExercises } from "./customExercises.ts";
import { plural } from "./display.ts";
import { namedHeadline, namedLifts } from "./namedLifts.ts";
import { historyOf, loadSessions } from "./history.ts";
import { envelope, readContext } from "./readContext.ts";
import { getSetup, setupCaveats } from "./setup.ts";
import type { GymSetup } from "./setup.ts";

type Input = z.output<typeof SearchExercisesInput>;

function describeSearch(input: Input): string {
  const parts = [
    input.query === undefined ? null : `"${input.query}"`,
    input.muscle === undefined ? null : input.muscle.replaceAll("_", " "),
    input.movement_pattern === undefined ? null : input.movement_pattern.replaceAll("_", " "),
    input.equipment === undefined ? null : input.equipment.replaceAll("_", " "),
  ].filter((part) => part !== null);
  return parts.length === 0 ? "the exercise list" : parts.join(", ");
}

type Row = Pick<CatalogRow, "name" | "movement_pattern" | "primary_muscles" | "equipment" | "tracking"> & {
  readonly id: ExerciseID;
};

function resultOf(row: Row, history: LiftHistory) {
  const latest = history.get(row.id)?.at(-1);
  const top = latest?.top_set ?? null;
  return {
    id: row.id,
    name: row.name,
    pattern: row.movement_pattern,
    primary: row.primary_muscles,
    equipment: row.equipment,
    tracking: row.tracking,
    last_done: latest === undefined || top === null ? null : { date: latest.local_date, display: formatSet(top) },
    e1rm_lb: latest?.e1rm_lb ?? null,
  };
}

/** The matches in the lifter's gym, and what was left out of them. */
function inGym(matches: readonly Row[], gym: GymSetup): { rows: Row[]; caveats: string[] } {
  const removed = new Set(gym.removed_exercises);
  const kept = matches.filter((row) => !removed.has(row.id));
  const rows = kept.filter((row) => gymCanLoad(row, gym.equipment));
  const takenOut = matches.length - kept.length;
  const hidden = kept.length - rows.length;
  const caveats: string[] = [];
  if (hidden > 0) {
    caveats.push(
      `${hidden === 1 ? "1 match needs" : `${hidden} matches need`} equipment the gym doesn't have; pass available_only: false to see them.`,
    );
  }
  if (takenOut > 0) {
    caveats.push(
      `The lifter took ${takenOut === 1 ? "1 match" : `${takenOut} matches`} out of their gym; use one only if they ask for it.`,
    );
  }
  return { rows, caveats };
}

export async function searchExercises(
  deps: Deps,
  caller: Caller,
  input: Input,
): Promise<z.input<typeof SearchExercisesOutput>> {
  const [context, setup, own] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    listCustomExercises(deps, caller),
  ]);
  if (input.names !== undefined) {
    const named = namedLifts(input.names, own);
    return { ...envelope(context, { headline: namedHeadline(named), caveats: [] }), named, results: [], more: 0 };
  }
  const filters = {
    query: input.query,
    movementPattern: input.movement_pattern,
    muscle: input.muscle,
    equipment: input.equipment,
  };
  const matches: Row[] = [...searchRows(own, filters), ...searchCatalog(filters)];
  const { rows: loadable, caveats: gymCaveats } = input.available_only
    ? inGym(matches, setup.gym)
    : { rows: matches, caveats: [] };
  const shown = loadable.slice(0, input.limit);
  const ids: ExerciseID[] = shown.map((row) => row.id);
  const history: LiftHistory =
    ids.length === 0 ? new Map() : historyOf(await loadSessions(deps, caller, { exerciseIds: ids, to: context.today }));
  const caveats = [...setupCaveats(setup), ...gymCaveats];
  const headline =
    loadable.length === 0
      ? `No exercises match ${describeSearch(input)}. Try fewer words or another filter.`
      : `${plural(loadable.length, "exercise")} ${loadable.length === 1 ? "matches" : "match"} ${describeSearch(input)}; showing ${shown.length}.`;
  return {
    ...envelope(context, { headline, caveats }),
    results: shown.map((row) => resultOf(row, history)),
    more: loadable.length - shown.length,
  };
}
