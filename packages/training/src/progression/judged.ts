// What double progression reads from a session: the sets it judges, the load
// lifted, how the sets compare with the prescription, and the next load up.
import { snapLoad, stepFor } from "../loads.ts";
import { correctedRpe } from "../ratingOffset.ts";
import { DEFAULT_GYM } from "../types.ts";
import type { SetInput } from "../types.ts";
import type { Exposure, NextTargetInput, NextTargetResult, PrescriptionInput } from "./types.ts";

/** Sets of more reps than this are judged by reps alone: RPE is unreliable that far from failure. */
export const RPE_MAX_REPS = 15;

/** The sets double progression judges: work sets, or just the top set for top + back-off. */
export function judgedSets(exposure: Exposure, scheme: NonNullable<PrescriptionInput["scheme"]>): SetInput[] {
  const work = exposure.sets.filter((s) => (s.type === "working" || s.type === "failure") && s.reps !== null);
  if (scheme !== "top_backoff" || work.length === 0) {
    return work;
  }
  const top = work.reduce((a, b) => ((b.load_lb ?? 0) > (a.load_lb ?? 0) ? b : a));
  return [top];
}

/** The load lifted. For assisted sets that is the least assistance used (the hardest set). */
export function liftedLoad(sets: readonly SetInput[], assisted: boolean): number {
  const loads = sets.map((s) => s.load_lb ?? 0);
  return assisted ? Math.min(...loads) : Math.max(...loads);
}

/** A set's RPE when it says something: rated, and not a long set judged by reps. */
export function ratedRpe(set: SetInput): number | null {
  return set.rpe === null || (set.reps ?? 0) > RPE_MAX_REPS ? null : set.rpe;
}

/**
 * A set's RPE net of reps past the top of the range: each extra rep is a rep
 * the target didn't ask for, so 12 reps at RPE 10 against 8–10 @ 8 reads as
 * RPE 8, the effort the target asks for. The rating is read through the
 * lifter's rating offset first. Null when the set has no rating that counts.
 */
export function rpeForTarget(set: SetInput, input: NextTargetInput): number | null {
  const logged = ratedRpe(set);
  const rated = logged === null ? null : correctedRpe(logged, input.rating_offset ?? 0);
  const top = input.prescription.reps?.max ?? null;
  return rated === null || top === null ? rated : rated - Math.max(0, (set.reps ?? 0) - top);
}

/** top: every set at the top of the range, effort in range. heavy: top reps but above the RPE range. */
export type Outcome = "top" | "heavy" | "in_range" | "short" | "miss";

export function outcome(sets: readonly SetInput[], input: NextTargetInput): Outcome {
  const { reps, rpe, sets: planned, scheme } = input.prescription;
  if (reps === null || sets.length === 0) {
    return "short";
  }
  if (sets.some((s) => (s.reps ?? 0) < reps.min)) {
    return "miss";
  }
  if (scheme !== "top_backoff" && sets.length < planned) {
    return "short";
  }
  if (!sets.every((s) => (s.reps ?? 0) >= reps.max)) {
    return "in_range";
  }
  const effortOk = rpe === null || sets.every((s) => (rpeForTarget(s, input) ?? 0) <= rpe.max);
  return effortOk ? "top" : "heavy";
}

/** What the last exposure showed, shared by every outcome. */
export interface Judged {
  readonly input: NextTargetInput;
  readonly sets: readonly SetInput[];
  readonly load: number;
  readonly assisted: boolean;
  /** The reps hit, as the voice writes them: "8, 8, 7". */
  readonly hit: string;
}

export function result(
  judged: Judged,
  fields: Pick<NextTargetResult, "load_lb" | "decision" | "because">,
): NextTargetResult {
  return { reps: judged.input.prescription.reps, sets_delta: 0, rule_applied: "double", ...fields };
}

/** The next load up that this gym can load, or null when there is none (top of the rack). */
export function nextLoadUp(load: number, input: NextTargetInput, assisted: boolean): number | null {
  const gym = input.gym ?? DEFAULT_GYM;
  const { loading_type } = input.exercise;
  const step = stepFor(loading_type, input.steps, input.prescription.step_lb ?? null);
  if (assisted) {
    const next = Math.max(0, snapLoad(load - step, { loadingType: loading_type, gym }));
    return next < load ? next : null;
  }
  let next = snapLoad(load + step, { loadingType: loading_type, gym });
  if (next <= load) {
    next = snapLoad(load + step, { loadingType: loading_type, gym, mode: "up" });
  }
  return next > load ? next : null;
}

/** Same-load, non-deload exposures from the most recent back, while the load holds. */
export function atThisLoad(judged: Judged, limit: number): (readonly SetInput[])[] {
  const scheme = judged.input.prescription.scheme ?? "straight";
  const found: (readonly SetInput[])[] = [];
  for (const exposure of judged.input.history) {
    if (exposure.deload === true) {
      continue;
    }
    const sets = judgedSets(exposure, scheme);
    if (sets.length === 0 || liftedLoad(sets, judged.assisted) !== judged.load || found.length >= limit) {
      break;
    }
    found.push(sets);
  }
  return found;
}
