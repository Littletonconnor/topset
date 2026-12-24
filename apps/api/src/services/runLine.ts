// Cardio as get_sessions reads it: heart rate, time in its zones and how hard
// it felt, and for a run or a walk the pace over the whole of it and each split
// on request, in the lifter's unit. A lift gets null.
import type { CardioEffort, RunDetail } from "@topset/schema/log.ts";
import { isCardio } from "@topset/training/cardio.ts";
import { timeText } from "@topset/training/measures.ts";
import { isRun, isWalk, runPace } from "@topset/training/runRecords.ts";
import type { RunUnit } from "@topset/training/runRecords.ts";
import { displayUnit } from "@topset/training/units.ts";

export interface RunLine {
  readonly pace: string | null;
  readonly avg_bpm: number | null;
  readonly max_bpm: number | null;
  readonly effort: CardioEffort | null;
  readonly zone_seconds?: number[];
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

/** What was measured and said about cardio of any kind; zones are left out when nothing measured them. */
function heartAndEffort(run: RunDetail | null): Omit<RunLine, "pace" | "splits"> {
  if (run === null) {
    return { avg_bpm: null, max_bpm: null, effort: null };
  }
  const { avg_bpm, max_bpm, effort, zone_seconds } = run;
  return { avg_bpm, max_bpm, effort: effort ?? null, ...(zone_seconds ? { zone_seconds } : {}) };
}

/** Cardio's heart rate and effort, with pace and splits (when `withSplits`) on foot; null for a lift. */
export function runLine(entry: RunEntry, withSplits: boolean): RunLine | null {
  if (!isCardio(entry.exercise_id)) {
    return null;
  }
  const onFoot = isRun(entry.exercise_id) || isWalk(entry.exercise_id);
  const unit: RunUnit = displayUnit() === "lb" ? "mi" : "km";
  const pace = onFoot ? runPace(totals(entry.sets), unit) : null;
  const splits = entry.run?.splits ?? [];
  return {
    pace: pace === null ? null : `${timeText(pace)} /${unit}`,
    ...heartAndEffort(entry.run),
    ...(withSplits ? { splits: splits.map((split, i) => splitText(split, i, unit)) } : {}),
  };
}
