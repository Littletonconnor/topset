// get_exercise_progress: one exercise over time. Weekly best e1RM and its
// trend, rep maxes, all-time PRs, RPE at familiar loads, stall and drift flags.
// The figures are packages/training's, so the app and every AI agree.
import type { GetExerciseProgressInput, GetExerciseProgressOutput } from "@topset/schema/mcp/readTraining.ts";
import { formatDay, formatLb, formatSet } from "@topset/training/display.ts";
import { within } from "@topset/training/exposures.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { liftFlags } from "@topset/training/flags.ts";
import { e1rmByWeek } from "@topset/training/liftSummary.ts";
import { e1rmTrend } from "@topset/training/trend.ts";
import type { Trend } from "@topset/training/trend.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById, unknownExercise } from "./catalog.ts";
import type { CatalogRow } from "./catalog.ts";
import { plural } from "./display.ts";
import type { Failure } from "./failures.ts";
import { historyOf, loadSessions } from "./history.ts";
import { repMaxes, rpeAtLoad } from "./liftRatings.ts";
import { envelope, readContext } from "./readContext.ts";

type Input = z.output<typeof GetExerciseProgressInput>;
type Output = z.input<typeof GetExerciseProgressOutput>;

interface Best {
  readonly value_lb: number;
  readonly date: string;
}

function bestOf(exposures: readonly Exposure[], pick: (e: Exposure) => number | null): Best | null {
  let best: Best | null = null;
  for (const exposure of exposures) {
    const value = pick(exposure);
    if (value !== null && (best === null || value > best.value_lb)) {
      best = { value_lb: value, date: exposure.local_date };
    }
  }
  return best;
}

function caveatsFor(all: readonly Exposure[], recent: readonly Exposure[], weeks: number): string[] {
  const unrated = all.reduce((total, e) => total + e.unrated_sets, 0);
  return [
    ...(recent.length < 3 ? [`${plural(recent.length, "session")} in ${weeks} weeks; a trend needs 3.`] : []),
    ...(unrated > 0 ? [`RPE missing on ${plural(unrated, "set")}; their e1RMs assume no reps were left.`] : []),
  ];
}

function headlineFor(exercise: CatalogRow, all: readonly Exposure[], trend: Trend | null): string {
  const latest = all.at(-1);
  if (latest === undefined) {
    return `No ${exercise.name} logged yet.`;
  }
  const e1rm = latest.e1rm_lb === null ? "has no e1RM" : `e1RM ${formatLb(latest.e1rm_lb, true)}`;
  const pr = latest.prs.some((hit) => hit.kind === "e1rm") ? ", a PR" : "";
  const tail = trend === null ? `${plural(all.length, "session")} so far.` : `${trend.display}.`;
  return `${exercise.name} ${e1rm}${pr} on ${formatDay(latest.local_date)}. ${tail}`;
}

function currentOf(latest: Exposure | undefined) {
  const e1rm = latest?.e1rm_lb ?? null;
  const set = latest?.e1rm_set ?? null;
  if (latest === undefined || e1rm === null || set === null) {
    return null;
  }
  return { e1rm_lb: e1rm, from: formatSet(set), date: latest.local_date };
}

export async function exerciseProgress(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const exercise = exerciseById(input.exercise_id);
  if (exercise === undefined) {
    return unknownExercise(input.exercise_id);
  }
  const context = await readContext(deps, caller);
  const loaded = await loadSessions(deps, caller, { exerciseIds: [input.exercise_id], to: context.today });
  const all = historyOf(loaded).get(input.exercise_id) ?? [];
  const recent = within(all, addDays(weekStart(context.today), -7 * (input.weeks - 1)), context.today);
  const weeks = e1rmByWeek(recent);
  const trend = e1rmTrend(weeks, recent.length);
  const e1rm = bestOf(all, (e) => e.e1rm_lb);
  const load = bestOf(all, (e) => e.top_set?.load_lb ?? null);
  return {
    ...envelope(context, {
      headline: headlineFor(exercise, all, trend),
      caveats: caveatsFor(all, recent, input.weeks),
    }),
    exercise: {
      id: exercise.id,
      name: exercise.name,
      muscles: [...exercise.primary_muscles, ...exercise.secondary_muscles],
    },
    sessions_total: all.length,
    current: currentOf(all.at(-1)),
    e1rm_by_week: weeks,
    trend,
    rep_maxes: repMaxes(all),
    prs: {
      e1rm: e1rm === null ? null : { ...e1rm, display: `e1RM ${formatLb(e1rm.value_lb, true)}` },
      load: load === null ? null : { ...load, display: `Load PR: ${formatLb(load.value_lb)}` },
    },
    rpe_at_load: rpeAtLoad(recent),
    flags: liftFlags(all, context.today),
  };
}
