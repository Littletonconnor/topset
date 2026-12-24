// The block check-in: at a block's end, the next block's purpose and the
// program changes it proposes, each with its reason. Loads and reps already
// move every session; these are the changes that wait for the lifter's OK:
// sets per muscle, rep ranges, swaps. Every change carries the edits that
// apply it to the program, so one switch covers one change.
import type { Experience } from "./calibration/priors.ts";
import { liftSignals } from "./blockLift.ts";
import type { LiftSignals, ReviewSlot } from "./blockLift.ts";
import { blockPurposeName, nextPurpose, PURPOSE_REPS, PURPOSE_WHY, TEST_WEEKS } from "./blockPurpose.ts";
import type { BlockPurpose, TrainingGoal } from "./blockPurpose.ts";
import type { SlotEdit } from "./blockVolume.ts";
import { volumeChanges } from "./blockVolume.ts";
import { MUSCLE_GROUPS } from "./muscles.ts";
import type { MuscleGroup } from "./muscles.ts";
import { clip } from "./progression/voice.ts";
import type { Range } from "./types.ts";

export interface BlockReviewInput {
  readonly goal: TrainingGoal;
  readonly experience: Experience;
  /** The block that just ended: its purpose, first day and length in weeks. */
  readonly finished: { readonly purpose: BlockPurpose; readonly start: string };
  /** The lifter's block length in weeks, for every block but a test. */
  readonly weeks: number;
  readonly slots: readonly ReviewSlot[];
  /** Weekly hard sets per group in the program, half sets for helpers; a group left out counts its primary slots' sets. */
  readonly weekly_sets: Readonly<Partial<Record<MuscleGroup, number>>>;
}

export interface SwapEdit {
  readonly op: "swap_exercise";
  readonly slot_key: string;
  readonly exercise_id: string;
}

export type ReviewEdit = SlotEdit | SwapEdit;

export type BlockChange =
  | {
      readonly id: string;
      readonly kind: "sets";
      readonly group: MuscleGroup;
      readonly from: number;
      readonly to: number;
      readonly reason: string;
      readonly edits: readonly ReviewEdit[];
    }
  | {
      readonly id: string;
      readonly kind: "reps";
      readonly slot_key: string;
      readonly from: Range | null;
      readonly to: Range;
      readonly reason: string;
      readonly edits: readonly ReviewEdit[];
    }
  | {
      readonly id: string;
      readonly kind: "swap";
      readonly slot_key: string;
      readonly from_id: string;
      readonly to_id: string | null;
      readonly start_load_lb: number | null;
      readonly reason: string;
      readonly edits: readonly ReviewEdit[];
    };

export interface NextBlock {
  readonly purpose: BlockPurpose;
  readonly weeks: number;
  readonly changes: readonly BlockChange[];
  /** Groups with lifts in the program whose sets stay as they are. */
  readonly kept: readonly MuscleGroup[];
}

const NAMES: Readonly<Record<MuscleGroup, string>> = {
  chest: "Chest",
  back: "Back",
  shoulders: "Shoulders",
  quads: "Quads",
  hamstrings: "Hamstrings",
  glutes: "Glutes",
  arms: "Arms",
  calves: "Calves",
  core: "Core",
};

const span = (r: Range): string => (r.min === r.max ? `${r.min}` : `${r.min}–${r.max}`);
const same = (a: Range | null, b: Range | null): boolean => a?.min === b?.min && a?.max === b?.max;

function setsReason(group: MuscleGroup, from: number, to: number): string {
  const n = Math.abs(to - from);
  const sets = n === 1 ? "set" : "sets";
  return to > from
    ? `No progress on ${NAMES[group].toLowerCase()} with reps to spare: ${n} more hard ${sets} a week.`
    : `${NAMES[group]} got harder at the same loads, a sign of fatigue: ${n} fewer ${sets}.`;
}

/** The neighbouring rep range for a lift stalled at one range for 2 or more blocks: 10–15 from a range centred at 10 or under, else 6–10. */
export function neighbourRange(reps: Range): Range {
  return reps.min + reps.max <= 20 ? { min: 10, max: 15 } : { min: 6, max: 10 };
}

/** A swap for a lift still stalled after a lighter restart in the block. */
function swapChange(slot: ReviewSlot): BlockChange {
  const to = slot.swap_to ?? null;
  const edits: ReviewEdit[] =
    to === null ? [] : [{ op: "swap_exercise", slot_key: slot.slot_key, exercise_id: to.exercise_id }];
  return {
    id: `swap:${slot.slot_key}`,
    kind: "swap",
    slot_key: slot.slot_key,
    from_id: slot.exercise_id,
    to_id: to?.exercise_id ?? null,
    start_load_lb: to?.start_load_lb ?? null,
    reason: "Still stalled after a reset: a new lift for the same muscle.",
    edits,
  };
}

function repsChange(slot: ReviewSlot, set: { reps: Range; rpe?: Range }, reason: string): BlockChange {
  const to = set.reps;
  const edits: ReviewEdit[] = [{ op: "update_prescription", slot_key: slot.slot_key, set }];
  return { id: `reps:${slot.slot_key}`, kind: "reps", slot_key: slot.slot_key, from: slot.reps, to, reason, edits };
}

/** A main lift's rep range for the next block's purpose, when a strength goal moves it. */
function purposeChange(slot: ReviewSlot, next: BlockPurpose): BlockChange[] {
  const plan = PURPOSE_REPS[next];
  if (same(slot.reps, plan.reps)) {
    return [];
  }
  const reason = clip(
    `${blockPurposeName(next)} weeks: ${span(plan.reps)} reps at RPE ${span(plan.rpe)}, ${PURPOSE_WHY[next]}.`,
  );
  return [repsChange(slot, { reps: plan.reps, rpe: plan.rpe }, reason)];
}

/** The rep range, purpose or swap change for one slot, or none. */
function slotChange(
  slot: ReviewSlot,
  signals: LiftSignals,
  plan: { next: BlockPurpose; goal: TrainingGoal },
): BlockChange[] {
  if (signals.stalls > 0 && signals.dropped) {
    return [swapChange(slot)];
  }
  if (plan.goal !== "muscle" && slot.mechanic === "compound") {
    return purposeChange(slot, plan.next);
  }
  if (slot.reps === null || signals.stalls === 0 || slot.blocks_at_range < 2) {
    return [];
  }
  const to = neighbourRange(slot.reps);
  return [
    repsChange(
      slot,
      { reps: to },
      clip(`No new est. max at ${span(slot.reps)} in 2 runs of the program. ${span(to)} reps for a new stimulus.`),
    ),
  ];
}

/** The next block and the changes proposed for it. */
export function blockReview(input: BlockReviewInput): NextBlock {
  const purpose = nextPurpose(input.goal, input.finished.purpose);
  const signals = new Map(input.slots.map((s) => [s.slot_key, liftSignals(s, input.finished.start, input.experience)]));
  // A one-week test keeps its sets: volume moves with the blocks either side of it.
  const volume = purpose === "test" ? [] : volumeChanges(input.slots, signals, input.weekly_sets);
  const sets: BlockChange[] = volume.map((v) => ({
    id: `sets:${v.group}`,
    kind: "sets",
    group: v.group,
    from: v.from,
    to: v.to,
    reason: setsReason(v.group, v.from, v.to),
    edits: v.edits,
  }));
  const slots = input.slots.flatMap((s) => {
    const found = signals.get(s.slot_key);
    return found === undefined ? [] : slotChange(s, found, { next: purpose, goal: input.goal });
  });
  const changed = new Set(volume.map((v) => v.group));
  const kept = MUSCLE_GROUPS.filter((g) => !changed.has(g) && input.slots.some((s) => s.group === g));
  return { purpose, weeks: purpose === "test" ? TEST_WEEKS : input.weeks, changes: [...sets, ...slots], kept };
}
