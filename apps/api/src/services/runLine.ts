// A run or a walk as get_sessions reads it: pace over the whole of it, heart
// rate, and each split on request, in the lifter's unit. Every other exercise gets null.
import type { RunDetail } from "@topset/schema/log.ts";
import { timeText } from "@topset/training/measures.ts";
import { isRun, isWalk, runPace } from "@topset/training/runRecords.ts";
import type { RunUnit } from "@topset/training/runRecords.ts";
import { displayUnit } from "@topset/training/units.ts";

export interface RunLine {
  readonly pace: string | null;
  readonly avg_bpm: number | null;
  readonly max_bpm: number | null;
  readonly splits?: string[];
}

/** "Mile 1 · 8:58 · 141 bpm", "0.2 mi · 1:41". */
function splitText(split: { meters: number; seconds: number; avg_bpm: number | null }, index: number, unit: RunUnit) {
  const unitMetres = unit === "mi" ? 1609.344 : 1000;
  const whole = split.meters >= unitMetres * 0.99;
  const name = whole
    ? `${unit === "mi" ? "Mile" : "Km"} ${index + 1}`
    : `${Math.round((split.meters / unitMetres) * 100) / 100} ${unit}`;
  const parts = [name, timeText(split.seconds), split.avg_bpm === null ? null : `${split.avg_bpm} bpm`];
  return parts.filter((part) => part !== null).join(" · ");
}

/** What runLine reads from a session's exercise. */
export interface RunEntry {
  readonly exercise_id: string;
  readonly sets: readonly { type: string; distance_m: number | null; duration_s: number | null }[];
  readonly run: RunDetail | null;
}

/** The run's whole distance and time; time is null unless every set has one. */
function totals(sets: RunEntry["sets"]): { metres: number; seconds: number | null } {
  const work = sets.filter((set) => set.type !== "warmup");
  const metres = work.reduce((total, set) => total + (set.distance_m ?? 0), 0);
  const timed = work.every((set) => set.duration_s !== null);
  return { metres, seconds: timed ? work.reduce((total, set) => total + (set.duration_s ?? 0), 0) : null };
}

/** A run's or walk's pace and heart rate, with splits when `withSplits`; null for anything else. */
export function runLine(entry: RunEntry, withSplits: boolean): RunLine | null {
  if (!isRun(entry.exercise_id) && !isWalk(entry.exercise_id)) {
    return null;
  }
  const unit: RunUnit = displayUnit() === "lb" ? "mi" : "km";
  const pace = runPace(totals(entry.sets), unit);
  const detail = entry.run ?? { avg_bpm: null, max_bpm: null, splits: [] };
  return {
    pace: pace === null ? null : `${timeText(pace)} /${unit}`,
    avg_bpm: detail.avg_bpm,
    max_bpm: detail.max_bpm,
    ...(withSplits ? { splits: detail.splits.map((split, i) => splitText(split, i, unit)) } : {}),
  };
}
