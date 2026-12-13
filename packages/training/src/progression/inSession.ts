// Moves within one session while a lift finds its weight: the rated last
// warm-up raises a first working load that was set too light, and a working
// set far off its target moves the next one.
import { snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { GymInput, LoadingType, Range } from "../types.ts";
import { clip, loadText } from "./voice.ts";

const PER_POINT = 0.04;
const MAX_WARMUP_RAISE = 0.2;
const MAX_SET_RAISE = 0.1;
const MAX_SET_DROP = 0.15;
const MAX_ADJUSTMENTS = 2;

export interface Kit {
  readonly loading_type: LoadingType;
  readonly gym?: GymInput;
}

export interface InSessionLoad {
  readonly load_lb: number;
  /** House voice, at most 80 characters; null when the load stays. */
  readonly because: string | null;
}

function snapDown(load: number, kit: Kit): number {
  return snapLoad(load, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM, mode: "down" });
}

/**
 * The first working load after the last warm-up is rated: RPE 5 or easier
 * means the planned load is too light, so it rises 4% per point below 6, at
 * most 20%, rounded down.
 */
export function afterLastWarmup(planned: number, warmupRpe: number | null, kit: Kit): InSessionLoad {
  if (warmupRpe === null || warmupRpe > 5) {
    return { load_lb: planned, because: null };
  }
  const raised = snapDown(planned * (1 + Math.min(PER_POINT * (6 - warmupRpe), MAX_WARMUP_RAISE)), kit);
  if (raised <= planned) {
    return { load_lb: planned, because: null };
  }
  return { load_lb: raised, because: clip(`Last warm-up was RPE ${warmupRpe}. Starting at ${loadText(raised)}.`) };
}

export interface SetToSetInput {
  readonly load_lb: number;
  readonly set: { readonly reps: number; readonly rpe: number | null };
  readonly target: { readonly reps: Range; readonly rpe: Range };
  /** True for the exercise's first working set today. */
  readonly first: boolean;
  /** Changes already made to this exercise today; a set that landed within a point ends them. */
  readonly adjustments: number;
  readonly settled: boolean;
}

function points(input: SetToSetInput): { readonly down: number; readonly up: number; readonly short: number } {
  const { set, target } = input;
  const short = Math.max(0, target.reps.min - set.reps);
  const over = set.rpe === null ? 0 : Math.max(0, set.rpe - target.rpe.max);
  const under = set.rpe === null || short > 0 ? 0 : Math.max(0, target.rpe.min - set.rpe);
  return { down: over + short, up: under, short };
}

function said(input: SetToSetInput, short: number): string {
  const { set, target } = input;
  if (short > 0) {
    return set.rpe === null
      ? `${set.reps} of ${target.reps.min}.`
      : `${set.reps} of ${target.reps.min} at RPE ${set.rpe}.`;
  }
  return `That was RPE ${set.rpe ?? 0}.`;
}

/** The share to move the next set by: negative is lighter, 0 holds. */
function changeFor(input: SetToSetInput): number {
  const { down, up, short } = points(input);
  if (input.first && (short >= 3 || (short > 0 && input.set.rpe === 10))) {
    return -MAX_SET_DROP;
  }
  if (down >= 2) {
    return -Math.min(PER_POINT * down, MAX_SET_DROP);
  }
  return up >= 2 ? Math.min(PER_POINT * up, MAX_SET_RAISE) : 0;
}

/**
 * The next working set's load. Two or more points off target (each rep short
 * of the range is a point) moves it 4% a point, at most 10% up and 15% down; a
 * first set 3 or more reps short, or at RPE 10 short of the range, drops the
 * full 15%. One point off is noise and holds. Two changes at most.
 */
export function nextSetLoad(input: SetToSetInput, kit: Kit): InSessionLoad {
  const hold = { load_lb: input.load_lb, because: null };
  if (input.settled || input.adjustments >= MAX_ADJUSTMENTS) {
    return hold;
  }
  const { short } = points(input);
  const change = changeFor(input);
  const load = change === 0 ? input.load_lb : snapDown(input.load_lb * (1 + change), kit);
  if (load === input.load_lb || (change > 0 && load < input.load_lb)) {
    return hold;
  }
  return { load_lb: load, because: clip(`${said(input, short)} Next set ${loadText(load)}.`) };
}
