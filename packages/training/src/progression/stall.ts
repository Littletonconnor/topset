// Stalls: three sessions in a row with no e1RM above the best before them.
// The first stall builds reps at the same load (double progression already
// does), the second takes 5% off (10% when 2 or more reps short of the
// range), and from the third the load holds and a swap next block is offered.
import { setE1rm } from "../e1rm.ts";
import { snapLoad } from "../loads.ts";
import { DEFAULT_GYM } from "../types.ts";
import { judgedSets } from "./judged.ts";
import type { Judged } from "./judged.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, loadText } from "./voice.ts";

export const STALL_SESSIONS = 3;

function bestE1rm(input: NextTargetInput, exposure: Exposure): number | null {
  let best: number | null = null;
  for (const set of judgedSets(exposure, input.prescription.scheme ?? "straight")) {
    const e1rm = setE1rm(set, input.exercise).e1rm_lb;
    if (e1rm !== null && (best === null || e1rm > best)) {
      best = e1rm;
    }
  }
  return best;
}

/** Stalls in a row, newest first: each run of 3 sessions with no e1RM above every session before it. */
export function stallCount(input: NextTargetInput): number {
  const bests = input.history.flatMap((e) => {
    const best = e.deload === true ? null : bestE1rm(input, e);
    return best === null ? [] : [best];
  });
  let count = 0;
  for (let start = 0; start + STALL_SESSIONS < bests.length; start += STALL_SESSIONS) {
    const recent = Math.max(...bests.slice(start, start + STALL_SESSIONS));
    if (recent > Math.max(...bests.slice(start + STALL_SESSIONS))) {
      break;
    }
    count += 1;
  }
  return count;
}

/** The second stall drops the load; from the third it holds and a swap is offered. Null otherwise. */
export function onStall(judged: Judged): NextTargetResult | null {
  const { input, load, assisted } = judged;
  if (assisted || load <= 0) {
    return null;
  }
  const stalls = stallCount(input);
  const sessions = stalls * STALL_SESSIONS;
  const base = { reps: input.prescription.reps, sets_delta: 0, rule_applied: "double" as const };
  if (stalls >= STALL_SESSIONS) {
    const because = clip(`No e1RM gain in ${sessions} sessions. Same ${loadText(load)}; try a swap next block.`);
    return { ...base, load_lb: load, decision: "hold", because };
  }
  if (stalls < 2) {
    return null;
  }
  const min = input.prescription.reps?.min ?? 0;
  const short = min - Math.min(...judged.sets.map((s) => s.reps ?? 0));
  const pct = short >= 2 ? 0.1 : 0.05;
  const dropped = snapLoad(load * (1 - pct), {
    loadingType: input.exercise.loading_type,
    gym: input.gym ?? DEFAULT_GYM,
    mode: "down",
  });
  if (dropped >= load) {
    return null;
  }
  const because = clip(`No e1RM gain in ${sessions} sessions. Dropping to ${loadText(dropped)} to build back.`);
  return { ...base, load_lb: dropped, decision: "drop", because };
}
