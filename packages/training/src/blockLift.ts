// What a finished block says about one lift: its own pace over the block,
// whether it got harder at the same weight (tired), whether it is stalled,
// and whether a lighter restart was already tried inside the block.
import type { Experience } from "./calibration/priors.ts";
import { judgedSets, liftedLoad, ratedRpe } from "./progression/judged.ts";
import { ownPace, priorPace } from "./progression/pace.ts";
import { bestE1rm, stallCount } from "./progression/stall.ts";
import type { Exposure, NextTargetInput } from "./progression/types.ts";
import type { ExerciseInput, Range } from "./types.ts";
import type { MuscleGroup } from "./muscles.ts";

/** One slot of the program that just ended. */
export interface ReviewSlot {
  readonly day_key: string;
  readonly slot_key: string;
  readonly exercise_id: string;
  readonly sets: number;
  readonly reps: Range | null;
  readonly rpe: Range | null;
  readonly scheme?: "straight" | "top_backoff" | "rest_pause" | "myo_reps" | "drop";
  /** The exercise's primary muscle group, or null when it has none. */
  readonly group: MuscleGroup | null;
  readonly mechanic: "compound" | "isolation";
  readonly exercise: Pick<ExerciseInput, "loading_type" | "tracking">;
  /** The lift's sessions, most recent first, back past the block's start so stalls see their lookback. */
  readonly history: readonly Exposure[];
  /** Blocks in a row at this rep range, the one that just ended included. */
  readonly blocks_at_range: number;
  /** The top swap candidate for this slot, when the caller has one. */
  readonly swap_to?: { readonly exercise_id: string; readonly start_load_lb: number | null } | null;
}

export interface LiftSignals {
  /** Own pace over the block, percent a week; null under 3 sessions. */
  readonly pct: number | null;
  /** Own pace over the prior for the lift; null under 3 sessions. */
  readonly ratio: number | null;
  readonly tired: boolean;
  readonly stalls: number;
  readonly dropped: boolean;
}

function asInput(slot: ReviewSlot): NextTargetInput {
  return {
    rule: { kind: "double" },
    prescription: {
      sets: slot.sets,
      reps: slot.reps,
      rpe: slot.rpe,
      target: { kind: "rpe" },
      scheme: slot.scheme ?? "straight",
    },
    exercise: slot.exercise,
    history: slot.history,
  };
}

/** The first judged set: load, reps and rating, for comparing sessions at the same weight. */
function firstSet(
  input: NextTargetInput,
  exposure: Exposure,
): { load: number; reps: number; rpe: number | null } | null {
  const set = judgedSets(exposure, input.prescription.scheme ?? "straight")[0];
  return set === undefined ? null : { load: set.load_lb ?? 0, reps: set.reps ?? 0, rpe: ratedRpe(set) };
}

/** A later session at the same load and reps rated 1 or more higher: the lift is getting harder, not stronger. */
function ratingRose(input: NextTargetInput, block: readonly Exposure[]): boolean {
  const firsts = block.map((e) => firstSet(input, e)).filter((s) => s !== null && s.rpe !== null);
  return firsts.some((newer, i) =>
    firsts
      .slice(i + 1)
      .some(
        (older) =>
          newer !== null &&
          older !== null &&
          older.load === newer.load &&
          older.reps === newer.reps &&
          (newer.rpe ?? 0) >= (older.rpe ?? 0) + 1,
      ),
  );
}

/** The working load went down at some point inside the block. */
function droppedInBlock(slot: ReviewSlot, block: readonly Exposure[]): boolean {
  const assisted = slot.exercise.tracking === "assisted_reps";
  const loads = block.flatMap((e) => {
    const sets = judgedSets(e, slot.scheme ?? "straight");
    return sets.length === 0 ? [] : [liftedLoad(sets, assisted)];
  });
  return loads.some((newer, i) => loads.slice(i + 1).some((older) => (assisted ? newer > older : newer < older)));
}

/** The signals for one slot over the block that started on `start`. */
export function liftSignals(slot: ReviewSlot, start: string, experience: Experience): LiftSignals {
  const input = asInput(slot);
  const block = slot.history.filter((e) => e.local_date >= start && e.deload !== true);
  const points = block.flatMap((e) => {
    const best = bestE1rm(input, e);
    return best === null ? [] : [{ local_date: e.local_date, e1rm_lb: best }];
  });
  const pct = ownPace(points);
  const prior = priorPace(experience, slot.mechanic);
  return {
    pct,
    ratio: pct === null ? null : pct / prior,
    tired: ratingRose(input, block) || (pct !== null && pct < 0),
    stalls: stallCount(input),
    dropped: droppedInBlock(slot, block),
  };
}
