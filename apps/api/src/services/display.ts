// House notation for every string an AI or the app shows: loads in the lifter's
// unit (stored in pounds), `load × reps @ RPE`, ranges with an en dash, numbers
// with thousands commas.
import type { Range } from "@topset/schema/primitives.ts";
import { formatLb, formatSet } from "@topset/training/display.ts";
import { partsLine } from "@topset/training/setStyle.ts";
import type { SetType } from "@topset/training/types.ts";
import { displayUnit, fromPounds } from "@topset/training/units.ts";

const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

/** 21640 → "21,640"; 2.5 → "2.5". */
export function num(value: number): string {
  return value.toLocaleString("en-US", { maximumFractionDigits: 2 });
}

/** "185 lb", or "84 kg" for a lifter in kilograms. Takes pounds. */
export function loadText(pounds: number): string {
  const unit = displayUnit();
  return `${num(fromPounds(pounds, unit))} ${unit}`;
}

/** "6–8", or "8" when min = max. */
export function range(value: Range): string {
  return value.min === value.max ? num(value.min) : `${num(value.min)}–${num(value.max)}`;
}

/** "315 × 5 @ 8", "315 × 5", "× 12" with no load: packages/training's notation. */
export const setLine = formatSet;

/** A held load for setsLine: none, "BW" for bodyweight, or the load in the lifter's unit. */
function headLoad(loadLb: number | null): string {
  if (loadLb === null) {
    return "";
  }
  return loadLb === 0 ? "BW" : formatLb(loadLb);
}

/**
 * Working sets in one line: "185 × 8, 8, 7 @ 8–9" when the load holds, else
 * each set. Load 0 is bodyweight: "BW × 8, 8, 7". Sets with minis or drops
 * read each with its parts: "50 × 12+4+3 @ 9, 50 × 11+3 @ 10".
 */
export function setsLine(
  sets: readonly { type?: SetType; load_lb: number | null; reps: number | null; rpe: number | null }[],
): string {
  if (sets.some((set) => set.type === "mini" || set.type === "drop")) {
    return partsLine(sets.map((set) => ({ ...set, type: set.type ?? "working" })));
  }
  const first = sets[0];
  if (first === undefined) {
    return "No working sets";
  }
  const sameLoad = sets.every((set) => set.load_lb === first.load_lb);
  if (!sameLoad) {
    return sets.map(setLine).join(", ");
  }
  const rpes = sets.flatMap((set) => (set.rpe === null ? [] : [set.rpe]));
  const reps = sets.map((set) => (set.reps === null ? "?" : String(set.reps))).join(", ");
  const head = headLoad(first.load_lb);
  const rpe = rpes.length === 0 ? "" : ` @ ${range({ min: Math.min(...rpes), max: Math.max(...rpes) })}`;
  return `${head} × ${reps}${rpe}`.trim();
}

/** "+6", "−9", "=". Uses a real minus sign. */
export function signed(value: number): string {
  if (value === 0) {
    return "=";
  }
  return value > 0 ? `+${num(value)}` : `−${num(-value)}`;
}

/** "2026-11-30" → "30 Nov". */
export function shortDate(localDate: string): string {
  const [, month, day] = localDate.split("-").map(Number);
  return `${day ?? ""} ${MONTHS[(month ?? 1) - 1] ?? ""}`;
}

/** "2:30" from 150 seconds. */
export function clock(seconds: number): string {
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
}

/** "1 session", "3 sessions". */
export function plural(count: number, word: string): string {
  return `${num(count)} ${word}${count === 1 ? "" : "s"}`;
}

/** "1 person", "4 people". */
export const peopleText = (count: number): string => (count === 1 ? "1 person" : `${num(count)} people`);

/** "today", "yesterday", "3 days ago". */
export function daysAgo(days: number): string {
  if (days === 0) {
    return "today";
  }
  return days === 1 ? "yesterday" : `${days} days ago`;
}

/** "+5 lb", "Same", or null when either side is missing. */
export function changeOf(value: number | null, prior: number | null, unit: string): string | null {
  if (value === null || prior === null) {
    return null;
  }
  const delta = Math.round((value - prior) * 10) / 10;
  return delta === 0 ? "Same" : `${signed(delta)} ${unit}`;
}
