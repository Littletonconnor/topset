// Today's reading: what the first working set of each lift says about the
// lifter today, against what Topset expects of them. Inside one lift the
// set-to-set rule moves later sets; across lifts, a day that reads light on
// its first two lifts starts later lifts of the same muscles lighter, and a
// top set's back-offs follow what today's top set showed.
import { epleyRir, loadForReps } from "../e1rm.ts";
import { lighterLoad, snapLoad } from "../loads.ts";
import { correctedRpe } from "../ratingOffset.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { Range } from "../types.ts";
import type { InSessionLoad, Kit } from "./inSession.ts";
import { clip, loadText } from "./voice.ts";

/** Both of the first two readings this far under, or further, make a light day. */
export const LIGHT_DAY = -0.05;
/** Later lifts of the same muscles start this much lighter on a light day. */
export const LIGHT_DAY_DROP = 0.05;
/** A rating this low or lower is "4 or more reps left", not an exact count. */
const OPEN_ENDED_RPE = 6;
/** Past this many reps the e1RM formula reads too loosely to judge a day. */
const MAX_REPS = 12;

export interface FirstSet {
  readonly load_lb: number;
  readonly reps: number;
  readonly rpe: number | null;
}

/** Rounds half away from zero to three places, as Swift's `rounded()` does. */
function round3(value: number): number {
  return (Math.sign(value) * Math.round(Math.abs(value) * 1000)) / 1000;
}

/**
 * One lift's reading: the first working set's e1RM, read through the rating
 * offset, as a share over (+) or under (−) the lift's estimate. Null when the
 * set can't say: unrated, RPE 6 or lower, over 12 reps, or no estimate.
 */
export function liftReading(set: FirstSet, e1rmLb: number | null, offset = 0): number | null {
  if (e1rmLb === null || e1rmLb <= 0 || set.load_lb <= 0 || set.rpe === null || set.rpe <= OPEN_ENDED_RPE) {
    return null;
  }
  if (set.reps < 1 || set.reps > MAX_REPS) {
    return null;
  }
  const today = epleyRir(set.load_lb, set.reps, 10 - correctedRpe(set.rpe, offset));
  return round3(today / e1rmLb - 1);
}

export interface ReadLift {
  /** The lift's primary muscle groups. */
  readonly groups: readonly string[];
  /** Its reading, or null when its first set couldn't say. */
  readonly reading: number | null;
}

export interface DayReading {
  /** True when the first two readings were both 5% or more under. */
  readonly light: boolean;
  /** Their mean, rounded to a tenth of a percent; null with fewer than two. */
  readonly reading: number | null;
  /** The muscle groups the first two read lifts train. */
  readonly groups: readonly string[];
}

/** The day from its lifts in the order they were done: the first two that read decide it. */
export function dayReading(lifts: readonly ReadLift[]): DayReading {
  const read = lifts.filter((lift) => lift.reading !== null).slice(0, 2);
  const first = read[0]?.reading ?? null;
  const second = read[1]?.reading ?? null;
  if (first === null || second === null) {
    return { light: false, reading: null, groups: [] };
  }
  const groups = [...new Set(read.flatMap((lift) => lift.groups))].toSorted();
  return { light: first <= LIGHT_DAY && second <= LIGHT_DAY, reading: round3((first + second) / 2), groups };
}

/**
 * Where a later lift starts today: 5% lighter, rounded down, when the day
 * reads light and it trains a muscle the first two lifts did; otherwise as
 * planned. Never on an assisted lift, and never a big kit step down.
 */
export function startForToday(
  lift: { readonly planned_lb: number; readonly groups: readonly string[] },
  day: DayReading,
  kit: Kit,
): InSessionLoad {
  const plannedLb = lift.planned_lb;
  const hold = { load_lb: plannedLb, because: null };
  const shared = lift.groups.some((group) => day.groups.includes(group));
  if (!day.light || !shared || kit.assisted === true || plannedLb <= 0 || day.reading === null) {
    return hold;
  }
  const lighter = lighterLoad(plannedLb, LIGHT_DAY_DROP, {
    loadingType: kit.loading_type,
    gym: kit.gym ?? DEFAULT_GYM,
  });
  if (lighter === null) {
    return hold;
  }
  const pct = Math.round(-day.reading * 100);
  return { load_lb: lighter, because: clip(`First lifts read ${pct}% light today. Starting at ${loadText(lighter)}.`) };
}

/**
 * Back-off sets from today's top set, `pct` percent lighter. A top set that
 * landed in its range and RPE target counts as is; one off target is read as
 * an e1RM, through the rating offset, and turned back into the load that
 * would have been on target. Unrated, it counts as is. Rounded to the
 * nearest load the gym can make, as the plan's back-offs are.
 */
export function backOffLoad(top: FirstSet, plan: BackOffPlan, kit: Kit): number {
  const gym = kit.gym ?? DEFAULT_GYM;
  return snapLoad((topEquivalent(top, plan) * (100 - plan.pct)) / 100, { loadingType: kit.loading_type, gym });
}

export interface BackOffPlan {
  readonly reps: Range;
  readonly rpe: Range | null;
  /** How much lighter the back-offs are, in percent. */
  readonly pct: number;
  /** Whole reps the lifter's ratings run easy (+) or hard (−). Default 0. */
  readonly rating_offset?: number;
}

/** The top-set load today's top set says was on target. */
function topEquivalent(top: FirstSet, plan: BackOffPlan): number {
  const rpe = top.rpe === null ? null : correctedRpe(top.rpe, plan.rating_offset ?? 0);
  if (rpe === null || plan.rpe === null || rpe <= OPEN_ENDED_RPE) {
    return top.load_lb;
  }
  const reps = Math.max(plan.reps.min, Math.min(plan.reps.max, top.reps));
  if (reps === top.reps && rpe >= plan.rpe.min && rpe <= plan.rpe.max) {
    return top.load_lb;
  }
  return loadForReps(epleyRir(top.load_lb, top.reps, 10 - rpe), reps, 10 - plan.rpe.max);
}

/** "Back-offs from today's top set: 205.", or null when they stay where they are. */
export function backOffs(currentLb: number, nextLb: number): InSessionLoad | null {
  if (nextLb === currentLb || nextLb <= 0) {
    return null;
  }
  return { load_lb: nextLb, because: clip(`Back-offs from today's top set: ${loadText(nextLb)}.`) };
}
