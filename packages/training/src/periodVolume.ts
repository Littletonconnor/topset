// Hard sets a week for a period, per muscle group or muscle, beside the prior
// period and a typical target band. Longer periods report the weekly average,
// so a block or 28 days reads against the same weekly bands.
import { formatSets } from "./display.ts";
import { MUSCLE_GROUPS, MUSCLES } from "./muscles.ts";
import type { Muscle, MuscleGroup } from "./muscles.ts";
import type { Range, SessionInput } from "./types.ts";
import { weeklyVolume } from "./volume.ts";
import type { Catalog } from "./volume.ts";
import { daysBetween } from "./weeks.ts";

/**
 * The weekly hard sets that build muscle, per group, counted the way Topset
 * counts them: a set is 1 for its prime mover and 0.5 for a helper, which fit
 * growth best across 67 studies (Pelland et al. 2026, Sports Medicine,
 * PubMed 41343037). Not the lifter's own: the summary's caveats say so.
 *
 * Big muscles start a block at 10 and stop at 20: growth rises along a square
 * root of weekly sets, so a set at 5 buys about twice a set at 25, and pooled
 * trials found no quad or biceps benefit past 20 (Baz-Valle et al. 2022,
 * PMC8884877). Arms and shoulders hold muscles trained apart, so their bands
 * add up their muscles': arms is biceps 8–18 plus triceps 8–18; shoulders is
 * side delts 8–20 plus rear delts 8–20 plus front delts 0–12, whose presses
 * already train them. Calves 8–16. Glutes and core need no direct work, since
 * squats, hinges and presses train them (RP's MEV 0), so they are never low,
 * and stop at the 20 any muscle stops at.
 */
export const GROUP_TARGETS: Readonly<Record<MuscleGroup, Range>> = {
  chest: { min: 10, max: 20 },
  back: { min: 10, max: 20 },
  shoulders: { min: 16, max: 52 },
  quads: { min: 10, max: 20 },
  hamstrings: { min: 10, max: 20 },
  glutes: { min: 0, max: 20 },
  arms: { min: 16, max: 36 },
  calves: { min: 8, max: 16 },
  core: { min: 0, max: 20 },
};

/** Within this many sets of either end of a band is "on the edge". */
export const BAND_EDGE_SETS = 1;

export type VolumeBy = "group" | "muscle";
/** Same words as validate_program: "Hamstrings 6, at the bottom of 6–12" is low_edge. */
export type BandStatus = "low" | "low_edge" | "ok" | "high_edge" | "high";

/** Where weekly hard sets sit against a band. */
export function bandStatus(hardSets: number, range: Range): BandStatus {
  if (hardSets < range.min) {
    return "low";
  }
  if (hardSets > range.max) {
    return "high";
  }
  // A band from 0 has no low edge: no sets is fine there.
  if (range.min > 0 && hardSets < range.min + BAND_EDGE_SETS) {
    return "low_edge";
  }
  if (hardSets > range.max - BAND_EDGE_SETS) {
    return "high_edge";
  }
  return "ok";
}

/** { min: 10, max: 14 } → "10–14". */
export function formatRange(range: Range): string {
  return `${formatSets(range.min)}\u2013${formatSets(range.max)}`;
}

export interface VolumeRow {
  readonly key: MuscleGroup | Muscle;
  /** Hard sets a week, to the half set. */
  readonly hard_sets: number;
  /** The same for the compare period; null with no comparison. */
  readonly prior: number | null;
  /** "10–14", or null for muscles. */
  readonly target: string | null;
  readonly status: BandStatus | null;
}

export interface PeriodVolume {
  readonly rows: readonly VolumeRow[];
  readonly tonnage_lb: number;
  readonly unknown_exercises: readonly string[];
}

interface Window {
  readonly from: string;
  readonly to: string;
}

interface Totals {
  readonly sets: Map<string, number>;
  tonnage: number;
  readonly unknown: Set<string>;
}

function totals(input: Pick<PeriodVolumeInput, "sessions" | "catalog" | "by">, window: Window): Totals {
  const { sessions, catalog, by } = input;
  const inWindow = sessions.filter((s) => s.local_date >= window.from && s.local_date <= window.to);
  const out: Totals = { sets: new Map(), tonnage: 0, unknown: new Set() };
  for (const week of weeklyVolume(inWindow, catalog)) {
    const counts: Partial<Record<string, number>> = by === "group" ? week.by_group : week.by_muscle;
    for (const [key, sets] of Object.entries(counts)) {
      out.sets.set(key, (out.sets.get(key) ?? 0) + (sets ?? 0));
    }
    out.tonnage += week.tonnage_lb;
    for (const id of week.unknown_exercises) {
      out.unknown.add(id);
    }
  }
  return out;
}

/** Weeks in a window, never under one, so a short window isn't scaled up. */
function weeksIn(window: Window): number {
  return Math.max(1, (daysBetween(window.from, window.to) + 1) / 7);
}

const toHalf = (value: number): number => Math.round(value * 2) / 2;

function band(key: string, hardSets: number, by: VolumeBy): Pick<VolumeRow, "target" | "status"> {
  const group = by === "group" ? MUSCLE_GROUPS.find((g) => g === key) : undefined;
  if (group === undefined) {
    return { target: null, status: null };
  }
  const range = GROUP_TARGETS[group];
  return { target: formatRange(range), status: bandStatus(hardSets, range) };
}

export interface PeriodVolumeInput {
  readonly sessions: readonly SessionInput[];
  readonly catalog: Catalog;
  readonly period: Window;
  readonly compare: Window | null;
  readonly by: VolumeBy;
}

/** Rows for every group or muscle trained in either period, in the catalog's order. */
export function periodVolume(input: PeriodVolumeInput): PeriodVolume {
  const { period, compare, by } = input;
  const now = totals(input, period);
  const before = compare === null ? null : totals(input, compare);
  const keys: readonly (MuscleGroup | Muscle)[] = by === "group" ? MUSCLE_GROUPS : MUSCLES;
  const rows = keys.flatMap((key): VolumeRow[] => {
    const current = now.sets.get(key) ?? 0;
    const prior = before?.sets.get(key) ?? 0;
    if (current === 0 && prior === 0) {
      return [];
    }
    const hardSets = toHalf(current / weeksIn(period));
    const priorSets = before === null || compare === null ? null : toHalf(prior / weeksIn(compare));
    return [{ key, hard_sets: hardSets, prior: priorSets, ...band(key, hardSets, by) }];
  });
  return { rows, tonnage_lb: now.tonnage, unknown_exercises: [...now.unknown] };
}
