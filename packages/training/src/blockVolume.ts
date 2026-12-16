// Sets per muscle at a block's end. A muscle whose lifts climbed keeps its
// sets; one that went flat gets 2 more a week, or 2 fewer when it also got
// harder at the same weights, always inside its band. Flat is under a quarter
// of the lift's prior pace, so a slow but real climb counts for any lifter.
import type { LiftSignals, ReviewSlot } from "./blockLift.ts";
import { MUSCLE_GROUPS } from "./muscles.ts";
import type { MuscleGroup } from "./muscles.ts";
import { GROUP_TARGETS } from "./periodVolume.ts";

/** Under this share of the prior pace, a muscle's lifts are flat. */
export const FLAT_SHARE = 0.25;
/** A muscle's weekly sets move this many at a time. */
export const VOLUME_STEP = 2;
/** At most this many sets of one muscle in a session, and in a slot. */
export const SESSION_MAX_SETS = 10;

export type MuscleAnswer = "keep" | "add" | "remove";

export interface SlotEdit {
  readonly op: "update_prescription";
  readonly slot_key: string;
  readonly set: {
    readonly sets?: number;
    readonly reps?: { min: number; max: number };
    readonly rpe?: { min: number; max: number };
  };
}

export interface VolumeChange {
  readonly group: MuscleGroup;
  readonly answer: "add" | "remove";
  readonly from: number;
  readonly to: number;
  readonly edits: readonly SlotEdit[];
}

function median(values: readonly number[]): number {
  const sorted = values.toSorted((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  const hi = sorted[mid] ?? 0;
  return sorted.length % 2 === 1 ? hi : ((sorted[mid - 1] ?? 0) + hi) / 2;
}

/** Keep, add or remove for one muscle from its lifts' signals; keep under 3 sessions. */
export function muscleAnswer(signals: readonly LiftSignals[]): MuscleAnswer {
  const read = signals.filter((s) => s.ratio !== null);
  if (read.length === 0 || median(read.map((s) => s.ratio ?? 0)) >= FLAT_SHARE) {
    return "keep";
  }
  return read.some((s) => s.tired) ? "remove" : "add";
}

/** Sets of `group` in each day, from its primary slots. */
function daySets(slots: readonly ReviewSlot[], group: MuscleGroup): Map<string, number> {
  const days = new Map<string, number>();
  for (const slot of slots.filter((s) => s.group === group)) {
    days.set(slot.day_key, (days.get(slot.day_key) ?? 0) + slot.sets);
  }
  return days;
}

/** One set at a time, each to the slot moved least so far, then fewest sets when adding and most when removing. */
function spread(slots: readonly ReviewSlot[], group: MuscleGroup, wanted: number): SlotEdit[] {
  const sign = wanted > 0 ? 1 : -1;
  const count = Math.abs(wanted);
  const days = daySets(slots, group);
  const sets = new Map(slots.map((s) => [s.slot_key, s.sets]));
  const own = slots.filter((s) => s.group === group);
  for (let left = count; left > 0; left -= 1) {
    const open = own.filter((s) => {
      const now = sets.get(s.slot_key) ?? s.sets;
      return sign > 0 ? now < SESSION_MAX_SETS && (days.get(s.day_key) ?? 0) < SESSION_MAX_SETS : now > 1;
    });
    const now = (s: ReviewSlot): number => sets.get(s.slot_key) ?? s.sets;
    const moved = (s: ReviewSlot): number => Math.abs(now(s) - s.sets);
    const pick = open.toSorted((a, b) => moved(a) - moved(b) || sign * (now(a) - now(b)))[0];
    if (pick === undefined) {
      break;
    }
    sets.set(pick.slot_key, (sets.get(pick.slot_key) ?? pick.sets) + sign);
    days.set(pick.day_key, (days.get(pick.day_key) ?? 0) + sign);
  }
  return own.flatMap((s) => {
    const now = sets.get(s.slot_key) ?? s.sets;
    return now === s.sets ? [] : [{ op: "update_prescription", slot_key: s.slot_key, set: { sets: now } }];
  });
}

/** How many sets the answer moves the muscle, inside its band; 0 for none. */
function step(answer: MuscleAnswer, from: number, group: MuscleGroup): number {
  const band = GROUP_TARGETS[group];
  if (answer === "add") {
    return Math.max(0, Math.min(VOLUME_STEP, Math.floor(band.max - from)));
  }
  return answer === "remove" ? -Math.max(0, Math.min(VOLUME_STEP, Math.floor(from - band.min))) : 0;
}

/** The sets changes for every muscle with lifts in the program, in MUSCLE_GROUPS order. */
export function volumeChanges(
  slots: readonly ReviewSlot[],
  signals: ReadonlyMap<string, LiftSignals>,
  weekly: Readonly<Partial<Record<MuscleGroup, number>>>,
): VolumeChange[] {
  return MUSCLE_GROUPS.flatMap((group) => {
    const own = slots.filter((s) => s.group === group);
    const answer = muscleAnswer(own.flatMap((s) => signals.get(s.slot_key) ?? []));
    const from = weekly[group] ?? own.reduce((sum, s) => sum + s.sets, 0);
    const wanted = own.length === 0 ? 0 : step(answer, from, group);
    const edits = wanted === 0 ? [] : spread(slots, group, wanted);
    const moved = edits.reduce(
      (sum, e) => sum + (e.set.sets ?? 0) - (own.find((s) => s.slot_key === e.slot_key)?.sets ?? 0),
      0,
    );
    if (moved === 0 || answer === "keep") {
      return [];
    }
    return [{ group, answer, from, to: from + moved, edits }];
  });
}
