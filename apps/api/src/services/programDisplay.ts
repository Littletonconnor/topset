// House-notation lines for plans: what a review card and a diff show.
// "Bench Press · 3 × 6–8 @ 8 · 185 lb".
import type { Deload, Prescription, ProgressionRule, Schedule } from "@topset/schema/program.ts";
import type { Target } from "@topset/schema/target.ts";
import { exerciseById } from "./catalog.ts";
import type { DistanceUnit } from "@topset/schema/vocab.ts";
import { distanceText, distanceValue, timeText } from "@topset/training/measures.ts";
import { setsLine } from "./programSets.ts";
import { clock, loadText, num, plural, range } from "./display.ts";

export function exerciseName(id: string): string {
  return exerciseById(id)?.name ?? id;
}

function timeRange(min: number, max: number | null): string {
  return max === null || max === min ? timeText(min) : `${timeText(min)}–${timeText(max)}`;
}

function distanceRange(min: number, max: number | null, scale: DistanceUnit): string {
  if (max === null || max === min) {
    return distanceText(min, scale);
  }
  return `${distanceValue(min, scale)}–${distanceText(max, scale)}`;
}

function withLoad(what: string, loadLb: number | null): string {
  return loadLb === null ? what : `${what} · ${loadText(loadLb)}`;
}

/** "185 lb", "0:30–1:00 · 25 lb", "40–60 yd · 70 lb", "500 m in 1:58", "−40 lb help". */
export function targetLine(target: Target, scale: DistanceUnit = "short"): string {
  switch (target.kind) {
    case "load": {
      return loadText(target.load_lb);
    }
    case "pct_e1rm": {
      return target.max_lb === null
        ? `${num(target.pct)}% of max`
        : `${num(target.pct)}% of ${loadText(target.max_lb)}`;
    }
    case "rpe": {
      return "load by RPE";
    }
    case "bodyweight": {
      return target.added_lb === null || target.added_lb === 0 ? "BW" : `BW + ${loadText(target.added_lb)}`;
    }
    case "time": {
      return withLoad(timeRange(target.seconds, target.max_seconds), target.load_lb);
    }
    case "distance": {
      const goal = target.seconds === null ? "" : ` in ${timeText(target.seconds)}`;
      return withLoad(`${distanceRange(target.meters, target.max_meters, scale)}${goal}`, target.load_lb);
    }
    case "assisted": {
      return `−${loadText(target.assist_lb)} help`;
    }
  }
}

/** "3 × 6–8 @ 8 · 185 lb", "65% × 5, 75% × 5, 85% × 5+ · of 315 lb". */
export function doseLine(
  item: Pick<Prescription, "sets" | "reps" | "rpe" | "target" | "by_set" | "amrap_last">,
  scale: DistanceUnit = "short",
): string {
  const reps = item.reps === null ? "" : ` × ${range(item.reps)}`;
  const rpe = item.rpe === null ? "" : ` @ ${range(item.rpe)}`;
  if (item.by_set !== null) {
    const max = item.target.kind === "pct_e1rm" ? item.target.max_lb : null;
    return `${setsLine(item.by_set, item.amrap_last)}${rpe}${max === null ? "" : ` · of ${loadText(max)}`}`;
  }
  return `${item.sets}${reps}${rpe} · ${targetLine(item.target, scale)}`;
}

/** "Bench Press · 3 × 6–8 @ 8 · 185 lb". */
export function prescriptionLine(item: Prescription): string {
  const scale = exerciseById(item.exercise_id)?.distance_unit ?? "short";
  return `${exerciseName(item.exercise_id)} · ${doseLine(item, scale)}`;
}

const AMRAP_LINE = { true: "last set as many as possible", false: "last set like the rest" } as const;

/**
 * "week 2: 4 sets, 5 reps, 75%; week 3: 80%", "week 2: 70% × 3, 80% × 3, 90% × 3+", or "same every week".
 * A week that says nothing about its last set keeps the lift's own, `amrapLast`.
 */
export function weeksLine(byWeek: Prescription["by_week"], amrapLast = false): string {
  const weeks = (byWeek ?? []).map((dose) => {
    const parts = [
      dose.sets === undefined ? null : plural(dose.sets, "set"),
      dose.reps === undefined ? null : `${range(dose.reps)} reps`,
      dose.amrap_last === undefined || dose.by_set !== undefined ? null : AMRAP_LINE[`${dose.amrap_last}`],
      dose.rpe === undefined ? null : `RPE ${range(dose.rpe)}`,
      dose.pct === undefined ? null : `${num(dose.pct)}%`,
      dose.by_set === undefined ? null : setsLine(dose.by_set, dose.amrap_last ?? amrapLast),
    ];
    return `week ${dose.week}: ${parts.filter((part) => part !== null).join(", ")}`;
  });
  return weeks.length === 0 ? "same every week" : weeks.join("; ");
}

/** A diff line holds 140 characters. */
const cut = (line: string): string => (line.length <= 140 ? line : `${line.slice(0, 139)}…`);

const restLine = (restS: number | null): string => (restS === null ? "default rest" : `rest ${clock(restS)}`);

/**
 * A slot before and after a change. Rest, or the weeks' own numbers, join both
 * lines when they are all that changed, so "rest 2:30 → rest 1:30" never reads
 * as no change.
 */
export function changeLines(before: Prescription, after: Prescription): { from: string; to: string } {
  const from = prescriptionLine(before);
  const to = prescriptionLine(after);
  if (from !== to) {
    return { from, to };
  }
  const [weeksBefore, weeksAfter] = [
    weeksLine(before.by_week, before.amrap_last),
    weeksLine(after.by_week, after.amrap_last),
  ];
  if (weeksBefore !== weeksAfter) {
    return { from: cut(`${from} · ${weeksBefore}`), to: cut(`${to} · ${weeksAfter}`) };
  }
  if (before.rest_s === after.rest_s) {
    return { from, to };
  }
  return { from: `${from} · ${restLine(before.rest_s)}`, to: `${to} · ${restLine(after.rest_s)}` };
}

/** "−1 set · −10%", or "None". */
export function deloadLine(deload: Deload | null): string {
  if (deload === null) {
    return "None";
  }
  const parts = [`weeks ${deload.weeks.join(", ")}`];
  if (deload.sets_delta !== 0) {
    parts.push(`−${plural(-deload.sets_delta, "set")}`);
  }
  if (deload.load_pct !== 0) {
    parts.push(`−${num(-deload.load_pct)}%`);
  }
  return parts.join(" · ");
}

const MISS_ACTION = { hold: "hold", drop_5: "drop 5%", drop_10: "drop 10%" } as const;

export function progressionLine(rule: ProgressionRule): string {
  switch (rule.kind) {
    case "double": {
      return `Double progression · ${MISS_ACTION[rule.miss_action]} after ${rule.miss_limit} ${rule.miss_limit === 1 ? "miss" : "misses"}`;
    }
    case "fixed": {
      return "Fixed loads";
    }
    case "ai": {
      return `AI adjusts (falls back to ${rule.fallback})`;
    }
  }
}

/** "Set days" or "Any days · 4 a week". */
export function scheduleLine(schedule: Schedule, days: number): string {
  return schedule === "any_days" ? `Any days · ${days} a week` : "Set days";
}

/** "weeks 4–8", "week 8". */
export function weeksSpan(from: number, to: number): string {
  return from >= to ? `week ${to}` : `weeks ${from}–${to}`;
}
