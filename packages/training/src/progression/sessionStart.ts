// Adjustments as a lift's session starts: a lighter first load after weeks
// away, and an offer of a lighter day when the first working set felt much
// harder than the lift's e1RM predicts.
import { lighterLoad, snapLoad } from "../loads.ts";
import { correctedRpe } from "../ratingOffset.ts";
import { DEFAULT_GYM } from "../types.ts";
import { daysBetween } from "../weeks.ts";
import type { InSessionLoad, Kit } from "./inSession.ts";
import { clip, loadText } from "./voice.ts";

const LAYOFF_FREE_DAYS = 28;
const MAX_LAYOFF_DROP = 0.2;
const OFF_DAY_POINTS = 2;
/** A rating this low or lower is "4 or more reps left", not an exact count. */
const OPEN_ENDED_RPE = 6;
const OFF_DAY_DROP = 0.05;

/** An assisted lift after time away: the same share more help, rounded up. */
function moreHelp(load: number, away: { readonly pct: number; readonly weeks: number }, kit: Kit): InSessionLoad {
  const gym = kit.gym ?? DEFAULT_GYM;
  const more = snapLoad(load * (1 + away.pct), { loadingType: kit.loading_type, gym, mode: "up" });
  if (more <= load) {
    return { load_lb: load, because: null };
  }
  return { load_lb: more, because: clip(`${away.weeks} weeks since last time. Assist up to ${loadText(more)}.`) };
}

/**
 * The first load after time away: nothing for 4 weeks, then 1% a week (2%
 * from age 65), at most 20%, rounded down. An assisted lift gets that much
 * more help instead. A drop that rounds to a big kit step down holds.
 */
export function afterLayoff(
  load: number,
  dates: { readonly last: string; readonly today: string; readonly age?: number | null },
  kit: Kit,
): InSessionLoad {
  const days = daysBetween(dates.last, dates.today);
  if (days <= LAYOFF_FREE_DAYS) {
    return { load_lb: load, because: null };
  }
  const rate = (dates.age ?? 0) >= 65 ? 0.02 : 0.01;
  const pct = Math.min((rate * (days - LAYOFF_FREE_DAYS)) / 7, MAX_LAYOFF_DROP);
  const weeks = Math.floor(days / 7);
  if (kit.assisted === true) {
    return moreHelp(load, { pct, weeks }, kit);
  }
  const lighter = lighterLoad(load, pct, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM });
  if (lighter === null) {
    return { load_lb: load, because: null };
  }
  return { load_lb: lighter, because: clip(`${weeks} weeks since last time. Starting at ${loadText(lighter)}.`) };
}

/** The RPE a set should feel at for this e1RM, from the e1RM formula; never above 10. */
export function expectedRpe(e1rmLb: number, set: { readonly load_lb: number; readonly reps: number }): number {
  const repsInReserve = (30 * e1rmLb) / set.load_lb - 30 - set.reps;
  return Math.min(10, 10 - repsInReserve);
}

/**
 * A first working set 2 or more RPE points harder than the e1RM predicts
 * offers a lighter day: 5% off the planned load for the sets still to come.
 * An offer the lifter can take, never a change; null when the set felt as
 * expected. Warm-ups are never rated, so they never offer. Never on an
 * assisted lift, whose e1RM is not about the help it gets. The rating is
 * read through the lift's `rating_offset` (whole reps, default 0).
 */
export function offDayOffer(
  lift: { readonly planned_lb: number; readonly e1rm_lb: number; readonly rating_offset?: number },
  logged: { readonly load_lb: number; readonly reps: number; readonly rpe: number | null },
  kit: Kit,
): InSessionLoad | null {
  const planned = lift.planned_lb;
  const offset = lift.rating_offset ?? 0;
  const firstSet = { ...logged, rpe: logged.rpe === null ? null : correctedRpe(logged.rpe, offset) };
  // 6 and below mean 4 or more reps left: open-ended, so never a sign of a heavy day.
  if (kit.assisted === true || firstSet.rpe === null || firstSet.rpe <= OPEN_ENDED_RPE || firstSet.load_lb <= 0) {
    return null;
  }
  if (firstSet.rpe - expectedRpe(lift.e1rm_lb, firstSet) < OFF_DAY_POINTS) {
    return null;
  }
  const lighter = lighterLoad(planned, OFF_DAY_DROP, { loadingType: kit.loading_type, gym: kit.gym ?? DEFAULT_GYM });
  if (lighter === null) {
    return null;
  }
  return { load_lb: lighter, because: clip(`First set felt heavier than usual. A lighter day: ${loadText(lighter)}.`) };
}
