// How sure Topset is of a lift's strength: an e1RM, its spread (a relative
// standard deviation: 0.10 means about ±10%), where the first guess came
// from, and how many sets back it up. Rebuilt from the logged sets every
// time, so two devices always agree and nothing is stored.
import { daysBetween } from "../weeks.ts";
import { calibrationFloor } from "./floor.ts";
import { observe } from "./observe.ts";
import {
  BODYWEIGHT_SPREAD,
  BODYWEIGHT_SPREAD_NO_SEX,
  FLOOR_SPREAD,
  LIFT_RATIOS,
  bodyweightRatio,
  ratioFor,
} from "./priors.ts";
import type { Calibration, CalibrationInput, CalibrationSource, CalibrationState, ResolveRelated } from "./types.ts";

export const SPREAD_FINDING = 0.2;
export const SPREAD_CALIBRATED = 0.06;
const WEEKLY_NOISE = 0.01;
const LAYOFF_FREE_DAYS = 28;
/** Half a year away: too long to trust the last weight. */
const LOST_DAYS = 182;
const MAX_LAYOFF_DROP = 0.2;

interface Estimate {
  e: number;
  s2: number;
}

type Prior = Estimate & { source: CalibrationSource; from: string | null };

/** A guess from a related lift, when that lift's own number rests on logged sets. */
function relatedPrior(input: CalibrationInput, resolve: ResolveRelated): Prior | null {
  const ratio = LIFT_RATIOS[input.exercise.id];
  const related = ratio === undefined ? null : resolve(ratio.from);
  if (ratio === undefined || related === null || related.source === "floor" || related.source === "bodyweight") {
    return null;
  }
  const spread = Math.hypot(related.spread, ratio.spread);
  return {
    e: related.e1rm_lb * ratioFor(ratio, input.lifter.sex),
    s2: spread * spread,
    source: "related",
    from: ratio.from,
  };
}

function prior(input: CalibrationInput, resolve: ResolveRelated): Prior {
  const { exercise, lifter } = input;
  const related = relatedPrior(input, resolve);
  if (related !== null) {
    return related;
  }
  const multiple = bodyweightRatio(exercise.id, lifter.experience, lifter.sex);
  if (multiple !== null && lifter.bodyweight_lb !== null && lifter.bodyweight_lb > 0) {
    const spread = lifter.sex === null || lifter.sex === "other" ? BODYWEIGHT_SPREAD_NO_SEX : BODYWEIGHT_SPREAD;
    return { e: lifter.bodyweight_lb * multiple, s2: spread * spread, source: "bodyweight", from: null };
  }
  return { e: calibrationFloor(exercise), s2: FLOOR_SPREAD * FLOOR_SPREAD, source: "floor", from: null };
}

/** Time away: a little doubt every week, and after four weeks a lighter, wider estimate. */
function age(est: Estimate, days: number): void {
  const weeks = days / 7;
  est.s2 += WEEKLY_NOISE * WEEKLY_NOISE * weeks;
  if (days <= LAYOFF_FREE_DAYS) {
    return;
  }
  const off = weeks - LAYOFF_FREE_DAYS / 7;
  est.e *= 1 - Math.min(0.01 * off, MAX_LAYOFF_DROP);
  // Past half a year the lift finds its weight again, as on day one.
  const floor = days > LOST_DAYS ? SPREAD_FINDING : Math.min(0.05 + 0.01 * weeks, 0.15);
  est.s2 = Math.max(est.s2, floor * floor);
}

function stateOf(s: number, qualifying: number, sessions: number): CalibrationState {
  if (s >= SPREAD_FINDING) {
    return "finding";
  }
  return s <= SPREAD_CALIBRATED && qualifying >= 3 && sessions >= 2 ? "calibrated" : "settling";
}

/** A lift's calibration from its own sessions, starting from the best first guess. */
export function calibrate(input: CalibrationInput, resolve: ResolveRelated = () => null): Calibration {
  const start = prior(input, resolve);
  const est: Estimate = { e: start.e, s2: start.s2 };
  let source = start.source;
  let qualifying = 0;
  let sessions = 0;
  let last: string | null = null;
  for (const exposure of input.history.toReversed()) {
    const seen = exposure.deload === true ? null : observe(input, exposure.sets);
    if (seen === null) {
      continue;
    }
    if (last !== null) {
      age(est, daysBetween(last, exposure.local_date));
    }
    const k = est.s2 / (est.s2 + seen.r * seen.r);
    est.e += k * (seen.z - est.e);
    est.s2 *= 1 - k;
    qualifying += seen.count;
    sessions += 1;
    source = "history";
    last = exposure.local_date;
  }
  if (last !== null) {
    age(est, daysBetween(last, input.as_of));
  }
  const s = Math.sqrt(est.s2);
  return {
    state: stateOf(s, qualifying, sessions),
    source,
    from_exercise_id: source === "related" ? start.from : null,
    e1rm_lb: Math.round(est.e),
    spread: Math.round(s * 1000) / 1000,
    qualifying_sets: qualifying,
    sessions,
  };
}
