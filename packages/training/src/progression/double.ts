import { snapLoad, stepFor } from "../loads.ts";
import { DEFAULT_GYM, type SetInput } from "../types.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "./types.ts";
import { clip, lb, repList } from "./voice.ts";

/** The sets double progression judges: work sets, or just the top set for top + back-off. */
export function judgedSets(exposure: Exposure, scheme: "straight" | "top_backoff"): SetInput[] {
  const work = exposure.sets.filter((s) => (s.type === "working" || s.type === "failure") && s.reps !== null);
  if (scheme === "straight" || work.length === 0) return work;
  const top = work.reduce((a, b) => ((b.load_lb ?? 0) > (a.load_lb ?? 0) ? b : a));
  return [top];
}

/** The load lifted. For assisted sets that is the least assistance used (the hardest set). */
export function liftedLoad(sets: readonly SetInput[], assisted: boolean): number {
  const loads = sets.map((s) => s.load_lb ?? 0);
  return assisted ? Math.min(...loads) : Math.max(...loads);
}

/** top: every set at the top of the range, effort in range. heavy: top reps but above the RPE range. */
type Outcome = "top" | "heavy" | "in_range" | "short" | "miss";

function outcome(sets: readonly SetInput[], input: NextTargetInput): Outcome {
  const { reps, rpe, sets: planned, scheme } = input.prescription;
  if (reps === null || sets.length === 0) return "short";
  if (sets.some((s) => (s.reps ?? 0) < reps.min)) return "miss";
  if (scheme !== "top_backoff" && sets.length < planned) return "short";
  if (!sets.every((s) => (s.reps ?? 0) >= reps.max)) return "in_range";
  const effortOk = rpe === null || sets.every((s) => s.rpe === null || s.rpe <= rpe.max);
  return effortOk ? "top" : "heavy";
}

function times(n: number): string {
  return n === 2 ? "twice" : `${n} times`;
}

/** Consecutive recent non-deload exposures that missed the bottom of the range at this load. */
function missStreak(input: NextTargetInput, load: number, assisted: boolean): number {
  const scheme = input.prescription.scheme ?? "straight";
  let streak = 0;
  for (const exposure of input.history) {
    if (exposure.deload === true) continue;
    const sets = judgedSets(exposure, scheme);
    if (sets.length === 0 || liftedLoad(sets, assisted) !== load) break;
    if (outcome(sets, input) !== "miss") break;
    streak += 1;
  }
  return streak;
}

/** The next load up that this gym can load, or null when there is none (top of the rack). */
function nextLoadUp(load: number, input: NextTargetInput, assisted: boolean): number | null {
  const gym = input.gym ?? DEFAULT_GYM;
  const { loading_type } = input.exercise;
  const step = stepFor(loading_type, input.steps, input.prescription.step_lb ?? null);
  if (assisted) {
    const next = Math.max(0, snapLoad(load - step, loading_type, gym, "nearest"));
    return next < load ? next : null;
  }
  let next = snapLoad(load + step, loading_type, gym, "nearest");
  if (next <= load) next = snapLoad(load + step, loading_type, gym, "up");
  return next > load ? next : null;
}

/** Double progression for one slot, given that history[0] is a judged, non-deload exposure. */
export function doubleProgression(input: NextTargetInput, last: Exposure): NextTargetResult {
  const rule = input.rule.kind === "double" ? input.rule : { kind: "double" as const };
  const scheme = input.prescription.scheme ?? "straight";
  const assisted = input.exercise.tracking === "assisted_reps";
  const sets = judgedSets(last, scheme);
  const load = liftedLoad(sets, assisted);
  const hit = repList(sets.map((s) => s.reps ?? 0));
  const reps = input.prescription.reps;
  const base = { reps, sets_delta: 0, rule_applied: "double" as const };
  const result = outcome(sets, input);

  if (result === "top") {
    const up = nextLoadUp(load, input, assisted);
    if (up === null) {
      return {
        ...base,
        load_lb: load,
        decision: "hold",
        because: clip(`Hit ${hit}. ${lb(load)} is the heaviest here, so hold.`),
      };
    }
    const change = assisted ? `Assist down to ${lb(up)}.` : `Adding ${lb(up - load)} lb.`;
    return { ...base, load_lb: up, decision: "add_load", because: clip(`Hit ${hit}. ${change}`) };
  }
  if (result === "in_range") {
    const goal = reps === null ? "" : ` Aim for ${reps.max} on every set.`;
    return { ...base, load_lb: load, decision: "add_reps", because: clip(`Hit ${hit}.${goal}`) };
  }
  if (result === "heavy") {
    const top = input.prescription.rpe?.max ?? 10;
    const felt = Math.max(...sets.map((s) => s.rpe ?? 0));
    return {
      ...base,
      load_lb: load,
      decision: "hold",
      because: clip(`Hit ${hit} at RPE ${felt}. Same ${lb(load)} until it's RPE ${top}.`),
    };
  }
  if (result === "short") {
    return {
      ...base,
      load_lb: load,
      decision: "hold",
      because: clip(`Did ${sets.length} of ${input.prescription.sets} sets. Same ${lb(load)} next time.`),
    };
  }
  const limit = rule.miss_limit ?? 2;
  const streak = missStreak(input, load, assisted);
  const action = rule.miss_action ?? "hold";
  if (streak < limit || action === "hold") {
    const because =
      streak >= 2
        ? `Under ${reps?.min ?? 0} ${times(streak)} at ${lb(load)}. Holding ${lb(load)}.`
        : `Hit ${hit}, under ${reps?.min ?? 0}. Same ${lb(load)} next time.`;
    return { ...base, load_lb: load, decision: "hold", because: clip(because) };
  }
  const pct = action === "drop_5" ? 0.05 : 0.1;
  const gym = input.gym ?? DEFAULT_GYM;
  const target = assisted ? load * (1 + pct) : load * (1 - pct);
  const dropped = snapLoad(target, input.exercise.loading_type, gym, assisted ? "up" : "down");
  const what = assisted ? `Assist up to ${lb(dropped)}.` : `Dropping to ${lb(dropped)}.`;
  return {
    ...base,
    load_lb: dropped,
    decision: "drop",
    because: clip(`Under ${reps?.min ?? 0} ${times(streak)} at ${lb(load)}. ${what}`),
  };
}
