// Stalls: three sessions in a row with no e1RM above the best of the six
// before them, counting back to the last break of more than 2 weeks. Only
// recent sessions count, so one good day months ago, or the strength an
// injury took, never keeps a lift that is climbing again marked as stalled.
// The first stall builds reps at the same load (double progression already
// does), the second takes 5% off (10% when 2 or more reps short of the
// range), and from the third the load holds and a swap next block is offered,
// unless the lifter now misses the bottom of the range there: then it drops
// again, once every three sessions, so a lifter who lost strength (an
// injury, an illness) is never left grinding a load they can't lift.
import { setE1rm } from "../e1rm.ts";
import { lighterLoad } from "../loads.ts";
import { daysBetween } from "../weeks.ts";
import { DEFAULT_GYM } from "../types.ts";
import { judgedSets, liftedLoad } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

export const STALL_SESSIONS = 3;
/** Each run of 3 sessions is measured against the best of this many sessions before it. */
export const STALL_LOOKBACK = 6;

/** The best e1RM of an exposure's judged working sets, or null when none estimates. */
export function bestE1rm(input: Pick<NextTargetInput, "prescription" | "exercise">, exposure: Exposure): number | null {
  let best: number | null = null;
  for (const set of judgedSets(exposure, input.prescription.scheme ?? "straight")) {
    const e1rm = setE1rm(set, input.exercise).e1rm_lb;
    if (e1rm !== null && (best === null || e1rm > best)) {
      best = e1rm;
    }
  }
  return best;
}

/** Past this many days between sessions, the lift is rebuilding from time away: older sessions don't count. */
export const STALL_LAYOFF_DAYS = 14;

/** Sessions since the last layoff, newest first: a lift climbing back toward an old best is not stalled. */
function sinceLayoff(history: readonly Exposure[]): readonly Exposure[] {
  const gap = history.findIndex(
    (exposure, i) =>
      i + 1 < history.length &&
      daysBetween(history[i + 1]?.local_date ?? exposure.local_date, exposure.local_date) > STALL_LAYOFF_DAYS,
  );
  return gap === -1 ? history : history.slice(0, gap + 1);
}

/** Stalls in a row, newest first: each run of 3 sessions with no e1RM above the 6 sessions before it since the last layoff. */
export function stallCount(input: NextTargetInput): number {
  const bests = sinceLayoff(input.history).flatMap((e) => {
    const best = e.deload === true ? null : bestE1rm(input, e);
    return best === null ? [] : [best];
  });
  let count = 0;
  for (let start = 0; start + STALL_SESSIONS < bests.length; start += STALL_SESSIONS) {
    const recent = Math.max(...bests.slice(start, start + STALL_SESSIONS));
    const before = bests.slice(start + STALL_SESSIONS, start + STALL_SESSIONS + STALL_LOOKBACK);
    if (recent > Math.max(...before)) {
      break;
    }
    count += 1;
  }
  return count;
}

/** The last 3 sessions were all at today's load, so a drop happens once and the next one waits for 3 new sessions. */
function heldForStall(judged: Judged): boolean {
  const scheme = judged.input.prescription.scheme ?? "straight";
  const recent = judged.input.history.filter((e) => e.deload !== true).slice(0, STALL_SESSIONS);
  return (
    recent.length === STALL_SESSIONS &&
    recent.every((e) => {
      const sets = judgedSets(e, scheme);
      return sets.length > 0 && liftedLoad(sets, judged.assisted) === judged.load;
    })
  );
}

/** 5% lighter, 10% when 2 or more reps short of the range; null when that rounds to no change or a big kit step. */
function stallDrop(judged: Judged): number | null {
  const { input, load } = judged;
  const min = input.prescription.reps?.min ?? 0;
  const short = min - Math.min(...judged.sets.map((s) => s.reps ?? 0));
  const pct = short >= 2 ? 0.1 : 0.05;
  return lighterLoad(load, pct, { loadingType: input.exercise.loading_type, gym: input.gym ?? DEFAULT_GYM });
}

/** The second stall drops the load; from the third it holds and a swap is offered, or drops again on a miss. Null otherwise. */
export function onStall(judged: Judged): NextTargetResult | null {
  const { input, load, assisted } = judged;
  if (assisted || load <= 0) {
    return null;
  }
  const stalls = stallCount(input);
  const sessions = stalls * STALL_SESSIONS;
  const base = { reps: input.prescription.reps, sets_delta: 0, rule_applied: "double" as const };
  // From the third stall the load holds, unless the lifter can no longer reach the range at it.
  const missed = Math.min(...judged.sets.map((s) => s.reps ?? 0)) < (input.prescription.reps?.min ?? 0);
  if (stalls >= STALL_SESSIONS && !missed) {
    const because = clip(`No new best in ${sessions} sessions. Same ${loadText(load)}; try a swap next block.`);
    return { ...base, load_lb: load, decision: "hold", because };
  }
  const dropped = stalls >= 2 && heldForStall(judged) ? stallDrop(judged) : null;
  if (dropped === null) {
    return null;
  }
  const because = clip(`No new best in ${sessions} sessions. Dropping to ${loadText(dropped)} to build back.`);
  return { ...base, load_lb: dropped, decision: "drop", because };
}
