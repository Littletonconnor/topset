// How a prescription's sets are done (rest-pause, myo-reps, drop sets) and how
// a set with mini sets or drops reads: "50 × 12+4+3 @ 9", "60 × 9 ↓ 45 × 6".
import { formatLb, formatSet } from "./display.ts";
import type { SetType } from "./types.ts";

export type SetScheme = "straight" | "top_backoff" | "rest_pause" | "myo_reps" | "drop";

/** The prescription fields a set style reads. */
export interface SchemeInput {
  readonly scheme: SetScheme;
  readonly mini_sets: number | null;
  readonly pause_s: number | null;
  readonly drop_pct: number | null;
}

/** A style with its defaults filled in. minis null: myo-reps go on until one comes in under MYO_LAST_REPS. */
export interface SetStyle {
  readonly kind: "rest_pause" | "myo_reps" | "drop";
  readonly minis: number | null;
  readonly pause_s: number;
  readonly drop_pct: number | null;
}

/** Myo-reps stop once a mini set comes in under this many reps. */
export const MYO_LAST_REPS = 3;

/** The style a prescription asks for, or null for straight sets and top + back-offs. */
export function setStyle(input: SchemeInput): SetStyle | null {
  switch (input.scheme) {
    case "rest_pause": {
      return { kind: "rest_pause", minis: input.mini_sets ?? 2, pause_s: input.pause_s ?? 15, drop_pct: null };
    }
    case "myo_reps": {
      return { kind: "myo_reps", minis: input.mini_sets, pause_s: input.pause_s ?? 5, drop_pct: null };
    }
    case "drop": {
      return { kind: "drop", minis: input.mini_sets ?? 2, pause_s: 0, drop_pct: input.drop_pct ?? 20 };
    }
    case "straight":
    case "top_backoff": {
      return null;
    }
  }
}

/** "rest-pause ×2", "myo-reps", "drop set ×2": a prescription line's style part, or null. */
export function styleText(input: SchemeInput): string | null {
  const style = setStyle(input);
  if (style === null) {
    return null;
  }
  const times = style.minis === null ? "" : ` ×${style.minis}`;
  const name = { rest_pause: "rest-pause", myo_reps: "myo-reps", drop: "drop set" }[style.kind];
  return style.kind === "myo_reps" ? name : `${name}${times}`;
}

/** A set's next part is due: a mini while it's still a myo-rep set worth doing, or while minis remain. */
export function wantsAnotherPart(style: SetStyle, partReps: readonly number[]): boolean {
  if (style.minis !== null) {
    return partReps.length < style.minis;
  }
  const last = partReps.at(-1);
  return last === undefined || last >= MYO_LAST_REPS;
}

interface PartSet {
  readonly type: SetType;
  readonly load_lb: number | null;
  readonly reps: number | null;
  readonly rpe: number | null;
}

/** One set and the minis or drops after it: "50 × 12+4+3 @ 9", "60 × 9 ↓ 45 × 6 ↓ 35 × 4". */
function groupText(head: PartSet, parts: readonly PartSet[]): string {
  if (parts.length === 0) {
    return formatSet(head);
  }
  const rpe = [head, ...parts].findLast((set) => set.rpe !== null)?.rpe ?? null;
  const effort = rpe === null ? "" : ` @ ${rpe}`;
  const sameLoad = parts.every((part) => part.load_lb === head.load_lb && part.type === "mini");
  if (sameLoad) {
    const load = head.load_lb === null ? "" : `${formatLb(head.load_lb)} `;
    const reps = [head, ...parts].map((set) => set.reps ?? 0).join("+");
    return `${load}× ${reps}${effort}`;
  }
  return `${[head, ...parts].map((set) => formatSet({ ...set, rpe: null })).join(" ↓ ")}${effort}`;
}

/** Non-warm-up sets as one line, each set with its minis or drops: "50 × 12+4+3 @ 9, 50 × 11+3 @ 10". */
export function partsLine(sets: readonly PartSet[]): string {
  const groups: { head: PartSet; parts: PartSet[] }[] = [];
  for (const set of sets) {
    const open = groups.at(-1);
    if ((set.type === "mini" || set.type === "drop") && open !== undefined) {
      open.parts.push(set);
    } else if (set.type !== "warmup") {
      groups.push({ head: set, parts: [] });
    }
  }
  return groups.map((group) => groupText(group.head, group.parts)).join(", ");
}
