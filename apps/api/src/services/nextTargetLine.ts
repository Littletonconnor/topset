// A next target in house notation: the load and reps, or the time or distance.
import type { Range } from "@topset/schema/primitives.ts";
import type { DistanceUnit } from "@topset/schema/vocab.ts";
import { formatLb } from "@topset/training/display.ts";
import { distanceText, distanceValue, timeText } from "@topset/training/measures.ts";
import type { NextTargetResult } from "@topset/training/progression/types.ts";
import { range } from "./display.ts";

/** "190" in the lifter's unit, "BW" for bodyweight, or "?" when there is no load yet. */
function loadText(loadLb: number | null): string {
  if (loadLb === null) {
    return "?";
  }
  return loadLb === 0 ? "BW" : formatLb(loadLb);
}

function rangeText(value: Range, text: (n: number) => string, bare: (n: number) => string): string {
  return value.min === value.max ? text(value.min) : `${bare(value.min)}–${text(value.max)}`;
}

/** A next target in time or distance: "0:45–1:00", "70 × 50–60 yd", "500 m in 1:58"; null for reps. */
function measuredTargetLine(result: NextTargetResult, scale: DistanceUnit): string | null {
  const seconds = result.seconds ?? null;
  const metres = result.distance_m ?? null;
  const load = result.load_lb === null ? "" : `${loadText(result.load_lb)} × `;
  if (metres !== null) {
    const distance = rangeText(
      metres,
      (m) => distanceText(m, scale),
      (m) => String(distanceValue(m, scale)),
    );
    const goal = seconds === null || result.load_lb !== null ? "" : ` in ${timeText(seconds.min)}`;
    return `${load}${distance}${goal}`;
  }
  return seconds === null ? null : `${load}${rangeText(seconds, timeText, timeText)}`;
}

/** "190 × 6–8", "BW × 8–12", "20 × 5–8 on set 1, then 15 × 8–12", or a time or distance target. */
export function nextTargetLine(result: NextTargetResult, scale: DistanceUnit): string {
  const measured = measuredTargetLine(result, scale);
  if (measured !== null) {
    return measured;
  }
  const load = loadText(result.load_lb);
  const every = result.reps === null ? load : `${load} × ${range(result.reps)}`;
  const first = result.first_sets;
  if (first === undefined) {
    return every;
  }
  const sets = first.sets === 1 ? "set 1" : `sets 1 to ${first.sets}`;
  return `${loadText(first.load_lb)} × ${range(first.reps)} on ${sets}, then ${every}`;
}
