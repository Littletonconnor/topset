// What "better" means for a type measured in time or distance, which the
// exercise screen and get_exercise_progress chart in place of an e1RM: the
// longest hold, the heaviest carry, the farthest piece of cardio. Lifts in
// reps, assisted ones included, keep their e1RM.
import { formatLb } from "./display.ts";
import { distanceText, setSeconds, timeText } from "./measures.ts";
import type { DistanceUnit } from "./measures.ts";
import type { SetInput, Tracking } from "./types.ts";
import { displayUnit } from "./units.ts";
import type { WeightUnit } from "./units.ts";

export type MeasureBestKind = "longest_hold" | "heaviest_carry" | "farthest";

type MeasuredSet = Pick<SetInput, "type" | "reps" | "load_lb" | "duration_s" | "distance_m">;

/** The best a type is charted by, or null for lifts in reps. */
export function measureBestKind(tracking: Tracking): MeasureBestKind | null {
  switch (tracking) {
    case "time":
    case "weight_time":
      return "longest_hold";
    case "weight_distance":
      return "heaviest_carry";
    case "distance_time":
      return "farthest";
    default:
      return null;
  }
}

/** "Longest hold", "Heaviest carry", "Farthest". */
export function measureBestTitle(kind: MeasureBestKind): string {
  return { longest_hold: "Longest hold", heaviest_carry: "Heaviest carry", farthest: "Farthest" }[kind];
}

/** One session's best working set: seconds, pounds or metres; null when none has it. */
export function measureBestValue(
  kind: MeasureBestKind,
  sets: readonly MeasuredSet[],
  tracking: Tracking,
): number | null {
  const work = sets.filter((set) => set.type !== "warmup");
  const values = work.map((set) => {
    if (kind === "longest_hold") {
      return setSeconds(set, tracking);
    }
    return kind === "heaviest_carry" ? set.load_lb : (set.distance_m ?? null);
  });
  const shown = values.filter((value): value is number => value !== null && value > 0);
  return shown.length === 0 ? null : Math.max(...shown);
}

/** "1:05", "70 lb", "2,000 m" or "1.5 mi". */
export function measureBestText(
  kind: MeasureBestKind,
  value: number,
  scale: DistanceUnit,
  unit: WeightUnit = displayUnit(),
): string {
  if (kind === "longest_hold") {
    return timeText(value);
  }
  return kind === "heaviest_carry" ? `${formatLb(value)} ${unit}` : distanceText(value, scale, unit);
}
