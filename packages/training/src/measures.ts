// Time and distance: how a set's seconds and metres are read and written.
// Distance is stored in metres and shown in the unit the exercise's equipment
// uses, in the lifter's system: yards or metres for carries, miles or
// kilometres for runs and bikes, metres for rowers. Time reads as m:ss.
import { displayUnit } from "./units.ts";
import type { WeightUnit } from "./units.ts";
import type { SetInput, Tracking } from "./types.ts";

/** Catalog `distance_unit`: which scale an exercise's distance is shown on. */
export type DistanceUnit = "short" | "long" | "metres";

export const METRES_PER_YARD = 0.9144;
export const METRES_PER_MILE = 1609.344;

/** The unit a distance shows in, for this scale and the lifter's weight unit. */
export function distanceSymbol(scale: DistanceUnit, unit: WeightUnit = displayUnit()): "yd" | "m" | "mi" | "km" {
  if (scale === "metres") {
    return "m";
  }
  if (scale === "short") {
    return unit === "lb" ? "yd" : "m";
  }
  return unit === "lb" ? "mi" : "km";
}

const METRES_PER: Record<"yd" | "m" | "mi" | "km", number> = {
  yd: METRES_PER_YARD,
  m: 1,
  mi: METRES_PER_MILE,
  km: 1000,
};

/** Metres in the shown unit, rounded as a person reads it: whole yards and metres, hundredths of a mile or km. */
export function distanceValue(metres: number, scale: DistanceUnit, unit: WeightUnit = displayUnit()): number {
  const symbol = distanceSymbol(scale, unit);
  const value = metres / METRES_PER[symbol];
  return symbol === "mi" || symbol === "km" ? Math.round(value * 100) / 100 : Math.round(value);
}

/** A typed value in the shown unit, as metres. */
export function distanceMetres(value: number, scale: DistanceUnit, unit: WeightUnit = displayUnit()): number {
  return value * METRES_PER[distanceSymbol(scale, unit)];
}

/** "40 yd", "1.6 mi", "500 m". */
export function distanceText(metres: number, scale: DistanceUnit, unit: WeightUnit = displayUnit()): string {
  return `${distanceValue(metres, scale, unit).toLocaleString("en-US")} ${distanceSymbol(scale, unit)}`;
}

/** Seconds as m:ss, or h:mm:ss from an hour: 45 → "0:45", 90 → "1:30", 3600 → "1:00:00". */
export function timeText(seconds: number): string {
  const whole = Math.max(0, Math.round(seconds));
  const h = Math.floor(whole / 3600);
  const m = Math.floor((whole % 3600) / 60);
  const s = String(whole % 60).padStart(2, "0");
  return h > 0 ? `${h}:${String(m).padStart(2, "0")}:${s}` : `${m}:${s}`;
}

/** A piece of cardio, for its pace. */
export interface Piece {
  readonly metres: number;
  readonly seconds: number;
  readonly scale: DistanceUnit;
}

/** Pace: per 500 m on the metres scale (rowers), else per mile or km. "1:58 /500 m". */
export function paceText(piece: Piece, unit: WeightUnit = displayUnit()): string | null {
  const { metres, seconds, scale } = piece;
  if (metres <= 0 || seconds <= 0) {
    return null;
  }
  if (scale === "metres") {
    return `${timeText((seconds / metres) * 500)} /500 m`;
  }
  const symbol = unit === "lb" ? "mi" : "km";
  return `${timeText((seconds / metres) * METRES_PER[symbol])} /${symbol}`;
}

/** True for the types that record time. */
export function hasTime(tracking: Tracking): boolean {
  return tracking === "time" || tracking === "weight_time" || tracking === "distance_time";
}

/** True for the types that record distance. */
export function hasDistance(tracking: Tracking): boolean {
  return tracking === "weight_distance" || tracking === "distance_time";
}

/**
 * The seconds a set held. A timed set logged before duration had its own
 * field holds them in `reps`; it is read the same way.
 */
export function setSeconds(set: Pick<SetInput, "reps" | "duration_s">, tracking: Tracking): number | null {
  if (!hasTime(tracking)) {
    return null;
  }
  if (set.duration_s !== undefined && set.duration_s !== null) {
    return set.duration_s;
  }
  return tracking === "distance_time" ? null : set.reps;
}

/** How to write a measured set: the exercise's tracking and distance scale, and the load formatter. */
export interface SetWords {
  readonly tracking: Tracking;
  readonly scale: DistanceUnit;
  readonly loadText: (pounds: number) => string;
}

type Measured = Pick<SetInput, "load_lb" | "reps" | "duration_s" | "distance_m">;

function withLoad(set: Measured, what: string, words: SetWords): string {
  return set.load_lb === null ? what : `${words.loadText(set.load_lb)} × ${what}`;
}

function cardioText(metres: number | null, seconds: number | null, scale: DistanceUnit): string | null {
  if (metres === null) {
    return seconds === null ? null : timeText(seconds);
  }
  return seconds === null ? distanceText(metres, scale) : `${distanceText(metres, scale)} in ${timeText(seconds)}`;
}

/** One set as a person reads it, for types measured in time or distance; null for rep-based types. */
export function measuredSetText(set: Measured, words: SetWords): string | null {
  const seconds = setSeconds(set, words.tracking);
  const metres = set.distance_m ?? null;
  switch (words.tracking) {
    case "time": {
      return seconds === null ? null : timeText(seconds);
    }
    case "weight_time": {
      return seconds === null ? null : withLoad(set, timeText(seconds), words);
    }
    case "weight_distance": {
      return metres === null ? null : withLoad(set, distanceText(metres, words.scale), words);
    }
    case "distance_time": {
      return cardioText(metres, seconds, words.scale);
    }
    case "weight_reps":
    case "reps":
    case "assisted_reps": {
      return null;
    }
  }
}
