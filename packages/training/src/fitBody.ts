// The fit check's rows about the lifter's body: limits, sets per muscle,
// muscles to bring up and lifts that start new.
import { formatSets } from "./display.ts";
import type { FitInput, FitRow } from "./fitTypes.ts";
import { constraintArea } from "./constraintAreas.ts";
import { MUSCLE_GROUPS, muscleCredits } from "./muscles.ts";
import type { Muscle, MuscleGroup } from "./muscles.ts";
import { formatRange, GROUP_TARGETS } from "./periodVolume.ts";
import type { Range } from "./types.ts";

/**
 * Weekly sets a muscle being brought up needs: two over where Topset starts
 * a muscle for the lifter's experience (8, 10, 12), so it climbs past the rest.
 */
export const FOCUS_FLOOR: Readonly<Record<FitInput["lifter"]["experience"], number>> = {
  new: 10,
  intermediate: 12,
  advanced: 14,
};
/** Fewer sets a new lifter may start a group at: 8 where an intermediate starts at 10. */
export const NEW_LIFTER_ALLOWANCE = 2;
/** A program this short only keeps muscle, which takes about 4 sets a group a week. */
export const STINT_WEEKS = 2;
export const KEEP_SETS = 4;

/** The fewest weekly sets a new program gives a group, by its band, the lifter and the program's length. */
export function groupFloor(range: Range, weeks: number, experience: FitInput["lifter"]["experience"]): number {
  if (range.min === 0) {
    return 0;
  }
  if (weeks <= STINT_WEEKS) {
    return Math.min(range.min, KEEP_SETS);
  }
  return experience === "new" ? range.min - NEW_LIFTER_ALLOWANCE : range.min;
}

/** A muscle being brought up comes within the first this many lifts of a day. */
export const FOCUS_EARLY = 2;

const capitalize = (text: string): string => `${text.charAt(0).toUpperCase()}${text.slice(1)}`;
/** "side_delts" → "Side delts". */
export const muscleName = (name: string): string => capitalize(name.replaceAll("_", " "));
const setsWord = (count: number): string => `${formatSets(count)} ${count === 1 ? "set" : "sets"}`;

export function limitRows(input: FitInput): FitRow[] {
  return input.lifter.constraints.map((limit): FitRow => {
    const title = capitalize(limit.area);
    const rule = constraintArea(limit);
    if (rule === undefined) {
      return { check: "limit", title, detail: limit.note, status: "note", fix: null };
    }
    const hits = input.days.flatMap((day) =>
      day.exercises.flatMap((item) =>
        item.movement_pattern !== null && rule.patterns.includes(item.movement_pattern)
          ? [{ lift: item.name, day: day.name }]
          : [],
      ),
    );
    const first = hits[0];
    if (first === undefined) {
      return { check: "limit", title, detail: `No ${rule.label}`, status: "ok", fix: null };
    }
    const more = hits.length > 1 ? ` and ${hits.length - 1} more` : "";
    const detail = `${first.lift} on ${first.day}${more}`;
    return { check: "limit", title, detail, status: "fix", fix: `Swap ${first.lift}` };
  });
}

function setsPer<K extends string>(
  input: FitInput,
  key: (credits: ReturnType<typeof muscleCredits>) => readonly (readonly [K, number])[],
): Map<K, number> {
  const totals = new Map<K, number>();
  for (const item of input.days.flatMap((day) => day.exercises)) {
    for (const [name, credit] of key(muscleCredits(item))) {
      totals.set(name, (totals.get(name) ?? 0) + credit * item.sets);
    }
  }
  return totals;
}

/**
 * Strength is built on fewer sets than growth, so a strength program under
 * the bands still fits. It says which muscles are under all the same, since
 * the lifter's week counts them against the same bands.
 */
function inRangeDetail(light: readonly MuscleGroup[]): string {
  const [first, second] = light;
  if (first === undefined) {
    return "Every muscle in its range";
  }
  let who = `${light.length} muscles are`;
  if (second === undefined) {
    who = `${capitalize(first)} is`;
  } else if (light.length === 2) {
    who = `${capitalize(first)} and ${second} are`;
  }
  return `Strength needs fewer sets. ${who} under the range for growth.`;
}

export function volumeRow(input: FitInput): FitRow {
  const groups = setsPer<MuscleGroup>(input, (credits) => credits.groups);
  const off = MUSCLE_GROUPS.flatMap((group) => {
    const sets = groups.get(group) ?? 0;
    const range = GROUP_TARGETS[group];
    const floor = groupFloor(range, input.weeks, input.lifter.experience);
    if (sets < floor && input.goal !== "strength") {
      return [{ group, sets, gap: floor - sets, word: "under", verb: "Add" }];
    }
    return sets > range.max ? [{ group, sets, gap: sets - range.max, word: "over", verb: "Drop" }] : [];
  });
  const first = off[0];
  if (first === undefined) {
    const light = MUSCLE_GROUPS.filter(
      (group) => (groups.get(group) ?? 0) < groupFloor(GROUP_TARGETS[group], input.weeks, input.lifter.experience),
    );
    return { check: "volume", title: "Sets per muscle", detail: inRangeDetail(light), status: "ok", fix: null };
  }
  const range = formatRange(GROUP_TARGETS[first.group]);
  const more = off.length > 1 ? ` ${off.length - 1} more outside theirs.` : "";
  const detail = `${capitalize(first.group)} ${formatSets(first.sets)}, ${first.word} ${range}.${more}`;
  const change = `${first.verb} ${setsWord(Math.ceil(first.gap))} of ${first.group}`;
  return { check: "volume", title: "Sets per muscle", detail, status: "fix", fix: change };
}

export function focusRows(input: FitInput): FitRow[] {
  const muscles = setsPer<Muscle>(input, (credits) => credits.muscles);
  const floor = FOCUS_FLOOR[input.lifter.experience];
  return input.focus.map((muscle): FitRow => {
    const title = muscleName(muscle);
    const sets = muscles.get(muscle) ?? 0;
    const trains = (item: FitInput["days"][number]["exercises"][number]): boolean =>
      item.primary_muscles.includes(muscle);
    const anyDay = input.days.find((day) => day.exercises.some(trains));
    if (sets === 0 || anyDay === undefined) {
      return { check: "focus", title, detail: "No lift for it yet", status: "fix", fix: "Add a lift for it" };
    }
    if (sets < floor) {
      const detail = `${setsWord(sets)} a week. ${floor} or more brings it up.`;
      return { check: "focus", title, detail, status: "fix", fix: `Add ${setsWord(Math.ceil(floor - sets))}` };
    }
    const early = input.days.find((day) => day.exercises.slice(0, FOCUS_EARLY).some(trains));
    if (early === undefined) {
      const detail = "Comes late on every day it's trained";
      return { check: "focus", title, detail, status: "fix", fix: `Move it first on ${anyDay.name}` };
    }
    return {
      check: "focus",
      title,
      detail: `${setsWord(sets)} a week, early on ${early.name}`,
      status: "ok",
      fix: null,
    };
  });
}

export function newLiftRow(input: FitInput): FitRow[] {
  if (input.new_lifts === 0) {
    return [];
  }
  const verb = input.new_lifts === 1 ? "starts" : "start";
  const detail = `${input.new_lifts} ${verb} light while Topset finds the weight`;
  return [{ check: "new_lifts", title: "New lifts", detail, status: "note", fix: null }];
}
