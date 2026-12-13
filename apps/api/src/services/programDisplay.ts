// House-notation lines for plans: what a review card and a diff show.
// "Bench Press · 3 × 6–8 @ 8 · 185 lb".
import type { Deload, Prescription, ProgressionRule, Target } from "@topset/schema/program.ts";
import { exerciseById } from "./catalog.ts";
import { clock, loadText, num, plural, range } from "./display.ts";

export function exerciseName(id: string): string {
  return exerciseById(id)?.name ?? id;
}

export function targetLine(target: Target): string {
  switch (target.kind) {
    case "load": {
      return loadText(target.load_lb);
    }
    case "pct_e1rm": {
      return `${num(target.pct)}% of e1RM`;
    }
    case "rpe": {
      return "load by RPE";
    }
    case "bodyweight": {
      return target.added_lb === null || target.added_lb === 0 ? "BW" : `BW + ${loadText(target.added_lb)}`;
    }
    case "time": {
      return clock(target.seconds);
    }
  }
}

/** "3 × 6–8 @ 8 · 185 lb". */
export function doseLine(item: Pick<Prescription, "sets" | "reps" | "rpe" | "target">): string {
  const reps = item.reps === null ? "" : ` × ${range(item.reps)}`;
  const rpe = item.rpe === null ? "" : ` @ ${range(item.rpe)}`;
  return `${item.sets}${reps}${rpe} · ${targetLine(item.target)}`;
}

/** "Bench Press · 3 × 6–8 @ 8 · 185 lb". */
export function prescriptionLine(item: Prescription): string {
  return `${exerciseName(item.exercise_id)} · ${doseLine(item)}`;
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

/** "weeks 4–8", "week 8". */
export function weeksSpan(from: number, to: number): string {
  return from >= to ? `week ${to}` : `weeks ${from}–${to}`;
}
