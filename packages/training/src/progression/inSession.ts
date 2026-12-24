// Moves within one session: a working set harder than its target eases the
// sets still to come, on every lift, and one far under it makes them heavier
// while the lift finds its weight. Warm-ups are never rated, so the first
// working set is the first signal.
import { lighterLoad, snapLoad } from "../loads.ts";
import { correctedRpe } from "../ratingOffset.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { GymInput, LoadingType, Range } from "../types.ts";
import { clip, loadText } from "./voice.ts";

const PER_POINT = 0.04;
/** RPE 6 means 4 or more reps left, so it may be far more: at the top of the range it reads one point easier. */
const OPEN_ENDED_RPE = 6;
const MAX_SET_RAISE = 0.1;
const MAX_SET_DROP = 0.15;
const MAX_ADJUSTMENTS = 2;
/** Points under target before a set reads as light: one is noise. One point over is enough to ease. */
const LIGHT_POINTS = 2;
/** A lighter load further off than this, and than twice the share asked for, waits: reps come off first. */
const MAX_CLOSE_DROP = 0.1;

export interface Kit {
  readonly loading_type: LoadingType;
  readonly gym?: GymInput;
  /** An assisted lift: the load is the help, so lighter means more of it. */
  readonly assisted?: boolean;
}

export interface InSessionLoad {
  readonly load_lb: number;
  /** House voice, at most 80 characters; null when the next set stays as planned. */
  readonly because: string | null;
}

export interface NextSet extends InSessionLoad {
  /** Fewer reps to aim for, when the set was too hard and the kit has no lighter load close enough; else null. */
  readonly reps: number | null;
}

function snapDown(load: number, kit: Kit): number {
  return snapLoad(load, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM, mode: "down" });
}

/** The load after a change: a share more or less (never a big kit step down), or on an assisted lift that share less or more help. */
function moved(load: number, change: number, kit: Kit): number {
  if (kit.assisted !== true && change < 0) {
    return lighterLoad(load, -change, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM }) ?? load;
  }
  if (kit.assisted !== true) {
    return snapDown(load * (1 + change), kit);
  }
  const mode = change < 0 ? "up" : "down";
  return snapLoad(load * (1 - change), { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM, mode });
}

/** "Next set 185.", or on an assisted lift "Assist up to 60." */
function nextText(from: number, load: number, kit: Kit): string {
  if (kit.assisted !== true) {
    return `Next set ${loadText(load)}.`;
  }
  return load > from ? `Assist up to ${loadText(load)}.` : `Assist down to ${loadText(load)}.`;
}

export interface SetToSetInput {
  readonly load_lb: number;
  readonly set: { readonly reps: number; readonly rpe: number | null };
  readonly target: { readonly reps: Range; readonly rpe: Range };
  /** True for the exercise's first working set today. */
  readonly first: boolean;
  /** Whether Topset is still learning the lift. Only then does a light set make the next one heavier. */
  readonly learning: boolean;
  /** Changes already made to this exercise today. Two, or a set within a point of target, end the raises. */
  readonly adjustments: number;
  readonly settled: boolean;
  /** Whole reps the lifter's ratings run easy (+) or hard (−), from `appliedOffset`. Default 0. */
  readonly rating_offset?: number;
}

function points(input: SetToSetInput): {
  readonly down: number;
  readonly up: number;
  readonly short: number;
  readonly extra: number;
} {
  const { set, target } = input;
  const rpe = set.rpe === null ? null : correctedRpe(set.rpe, input.rating_offset ?? 0);
  const short = Math.max(0, target.reps.min - set.reps);
  const extra = Math.max(0, set.reps - target.reps.max);
  const over = rpe === null ? 0 : Math.max(0, rpe - target.rpe.max);
  const open = rpe !== null && rpe <= OPEN_ENDED_RPE && set.reps >= target.reps.max ? 1 : 0;
  const under = rpe === null || short > 0 ? 0 : Math.max(0, target.rpe.min - rpe + open);
  // Reps past the top offset effort over target, and effort over target offsets them: 13 reps at RPE 10
  // against 8–10 @ 8 is one point light, not two points heavy.
  return { down: Math.max(0, over + short - extra), up: Math.max(0, under + extra - over), short, extra };
}

function said(input: SetToSetInput, short: number, extra: number): string {
  const { set, target } = input;
  if (short > 0) {
    return set.rpe === null
      ? `${set.reps} of ${target.reps.min}.`
      : `${set.reps} of ${target.reps.min} at RPE ${set.rpe}.`;
  }
  if (extra > 0) {
    return set.rpe === null ? `${set.reps} reps.` : `${set.reps} reps at RPE ${set.rpe}.`;
  }
  return `That was RPE ${set.rpe ?? 0}.`;
}

/** Whether a light set may still make the next one heavier. */
function mayRaise(input: SetToSetInput): boolean {
  return input.learning && !input.settled && input.adjustments < MAX_ADJUSTMENTS;
}

/** The share to move the next set by: negative is lighter, 0 holds. */
function changeFor(input: SetToSetInput): number {
  const { down, up, short } = points(input);
  if (input.first && (short >= 3 || (short > 0 && input.set.rpe === 10))) {
    return -MAX_SET_DROP;
  }
  if (down > 0) {
    return -Math.min(PER_POINT * down, MAX_SET_DROP);
  }
  return up >= LIGHT_POINTS && mayRaise(input) ? Math.min(PER_POINT * up, MAX_SET_RAISE) : 0;
}

/** Whether the kit's next load down is about the drop asked for: within 10%, or twice the share. */
function closeEnough(from: number, load: number, change: number): boolean {
  return load !== from && Math.abs(load - from) <= from * Math.max(MAX_CLOSE_DROP, -2 * change) + 1e-9;
}

/**
 * The other way to ease: a rep off per point over target and one more for the
 * fatigue still to come, never under the range. Null when there are none to take.
 */
function fewerReps(input: SetToSetInput): NextSet | null {
  const { down, short, extra } = points(input);
  const { set, target } = input;
  const reps = Math.max(target.reps.min, Math.min(set.reps, target.reps.max) - Math.ceil(down) - 1);
  if (reps >= set.reps) {
    return null;
  }
  return { load_lb: input.load_lb, reps, because: clip(`${said(input, short, extra)} Next set, aim for ${reps}.`) };
}

/**
 * The next working set. Each rep short of the range, or past its top, is a
 * point, and reps past the top offset RPE over target. One point too hard or
 * more eases the load 4% a point, at most 15%, whatever the sets before it
 * did: sets only get harder from there. A first set 3 or more reps short, or
 * at RPE 10 short of the range, drops the full 15%. When the next load down
 * is a far bigger step (40 to 35 lb dumbbells for 4%), or the lift has no
 * load, reps inside the range come off first. Two or more points too easy
 * raises the load 4% a point, at most 10%, only while Topset is learning the
 * lift, at most twice and not once a set landed. RPE 6 at the top of the
 * range is open-ended (4 or more left), so it counts a point further under.
 * Ratings are read through the lifter's rating offset. On an assisted lift
 * the help moves the other way: lighter is more help.
 */
export function nextSetLoad(input: SetToSetInput, kit: Kit): NextSet {
  const { short, extra } = points(input);
  const change = changeFor(input);
  const load = change === 0 ? input.load_lb : moved(input.load_lb, change, kit);
  const wrongWay = kit.assisted === true ? change > 0 === load > input.load_lb : change > 0 && load < input.load_lb;
  const fewer = change < 0 && !closeEnough(input.load_lb, load, change) ? fewerReps(input) : null;
  if (fewer !== null) {
    return fewer;
  }
  if (load === input.load_lb || wrongWay) {
    return { load_lb: input.load_lb, reps: null, because: null };
  }
  return {
    load_lb: load,
    reps: null,
    because: clip(`${said(input, short, extra)} ${nextText(input.load_lb, load, kit)}`),
  };
}
