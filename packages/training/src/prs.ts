// Personal records, found as the history is walked oldest first. A record
// needs something to beat: the first exposure sets the bests and is never a PR.
import { formatDelta, formatLb, unitSymbol } from "./display.ts";

/** Same order as packages/schema PrKind, which is also the order they're shown in. */
export const PR_KINDS = ["e1rm", "load", "rep", "volume"] as const;
export type PrKind = (typeof PR_KINDS)[number];

export interface PrHit {
  readonly kind: PrKind;
  readonly value: number;
  /** "Est. max 382 (+6)", "New best load: 315", "New best reps: 185 × 9", "New best total: 12,400 lb". */
  readonly display: string;
}

/** The bests so far for one lift. Mutated as the walk goes; never shared. */
export interface RunningBests {
  e1rm: number | null;
  load: number | null;
  tonnage: number | null;
  /** Most reps ever done at each load. */
  repsAtLoad: Map<number, number>;
}

export function emptyBests(): RunningBests {
  return { e1rm: null, load: null, tonnage: null, repsAtLoad: new Map() };
}

interface Day {
  readonly e1rm_lb: number | null;
  readonly top_set: { readonly load_lb: number } | null;
  readonly sets: readonly { readonly load_lb: number; readonly reps: number }[];
  readonly tonnage_lb: number;
}

/** Most reps done before at this load or heavier, or null if never that heavy. */
function repsAtOrAbove(bests: RunningBests, load: number): number | null {
  let most: number | null = null;
  for (const [l, reps] of bests.repsAtLoad) {
    if (l >= load && (most === null || reps > most)) {
      most = reps;
    }
  }
  return most;
}

/** A rep PR: more reps than ever at that load or heavier. The heaviest such set wins. */
function repPr(bests: RunningBests, day: Day): PrHit | null {
  let hit: { load_lb: number; reps: number } | null = null;
  // Sets usually repeat a load, so each load's best is looked up once.
  const beforeAt = new Map<number, number | null>();
  for (const set of day.sets) {
    if (!beforeAt.has(set.load_lb)) {
      beforeAt.set(set.load_lb, repsAtOrAbove(bests, set.load_lb));
    }
    const before = beforeAt.get(set.load_lb) ?? null;
    if (before === null || set.reps <= before) {
      continue;
    }
    if (hit === null || set.load_lb > hit.load_lb) {
      hit = set;
    }
  }
  if (hit === null) {
    return null;
  }
  return { kind: "rep", value: hit.reps, display: `New best reps: ${formatLb(hit.load_lb)} × ${hit.reps}` };
}

function beats(value: number | null, best: number | null): value is number {
  return value !== null && best !== null && value > best;
}

function update(bests: RunningBests, day: Day): void {
  if (day.e1rm_lb !== null) {
    bests.e1rm = Math.max(bests.e1rm ?? 0, day.e1rm_lb);
  }
  if (day.top_set !== null) {
    bests.load = Math.max(bests.load ?? 0, day.top_set.load_lb);
  }
  if (day.tonnage_lb > 0) {
    bests.tonnage = Math.max(bests.tonnage ?? 0, day.tonnage_lb);
  }
  for (const set of day.sets) {
    bests.repsAtLoad.set(set.load_lb, Math.max(bests.repsAtLoad.get(set.load_lb) ?? 0, set.reps));
  }
}

/**
 * The day's PRs in display order, then folds the day into the bests.
 * A volume PR (most tonnage in a session) shows only when nothing else did.
 */
export function detectPrs(bests: RunningBests, day: Day): PrHit[] {
  const hits: PrHit[] = [];
  if (beats(day.e1rm_lb, bests.e1rm)) {
    hits.push({
      kind: "e1rm",
      value: day.e1rm_lb,
      display: `Est. max ${formatLb(day.e1rm_lb, true)} (${formatDelta(day.e1rm_lb - (bests.e1rm ?? 0), true)})`,
    });
  }
  const load = day.top_set?.load_lb ?? null;
  if (beats(load, bests.load)) {
    hits.push({ kind: "load", value: load, display: `New best load: ${formatLb(load)}` });
  }
  const rep = repPr(bests, day);
  if (rep !== null) {
    hits.push(rep);
  }
  if (hits.length === 0 && beats(day.tonnage_lb, bests.tonnage)) {
    hits.push({
      kind: "volume",
      value: day.tonnage_lb,
      display: `New best total: ${formatLb(day.tonnage_lb, true)} ${unitSymbol()}`,
    });
  }
  update(bests, day);
  return hits;
}

/** The PRs across several exposures: the latest hit of each kind, volume only if nothing else. */
export function periodPrs(days: readonly { readonly prs: readonly PrHit[] }[]): PrHit[] {
  const latest = new Map<PrKind, PrHit>();
  for (const day of days) {
    for (const hit of day.prs) {
      latest.set(hit.kind, hit);
    }
  }
  if (latest.size > 1) {
    latest.delete("volume");
  }
  return PR_KINDS.flatMap((kind) => {
    const hit = latest.get(kind);
    return hit === undefined ? [] : [hit];
  });
}
