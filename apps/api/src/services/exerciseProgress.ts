// get_exercise_progress: one exercise over time. Weekly best e1RM and its
// trend, records for 1 to 10 reps, all-time PRs, RPE at familiar loads, stall and drift
// flags, and how sure Topset is of the lift's strength (its calibration).
// The figures are packages/training's, so the app and every AI agree.
import { ExerciseID } from "@topset/schema/ids.ts";
import type { GetExerciseProgressInput, GetExerciseProgressOutput } from "@topset/schema/mcp/readTraining.ts";
import { formatDay, formatLb, formatSet } from "@topset/training/display.ts";
import { within } from "@topset/training/exposures.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { liftFlags } from "@topset/training/flags.ts";
import { rpeCheck } from "@topset/training/rpeCheck.ts";
import type { RpeCheck } from "@topset/training/rpeCheck.ts";
import { e1rmByWeek } from "@topset/training/liftSummary.ts";
import { measureBestKind, measureBestText, measureBestTitle, measureBestValue } from "@topset/training/measureBest.ts";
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
import type { LoggedSession } from "./history.ts";
import { calibrationChain, calibrationDisplay, countNearFailure, liftCalibrations } from "./liftCalibration.ts";
import type { CalibrationScope } from "./liftCalibration.ts";
import { records, rpeAtLoad } from "./liftRatings.ts";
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
    ...(recent.length < 3 ? [`${plural(recent.length, "workout")} in ${weeks} weeks; a trend needs 3.`] : []),
    ...(unrated > 0 ? [`RPE missing on ${plural(unrated, "set")}; their e1RMs assume no reps were left.`] : []),
  ];
}

/** A hold's, carry's or cardio's best per session, oldest first; null for lifts in reps. */
function measureOf(exercise: CatalogRow, sessions: readonly LoggedSession[]): Output["measure"] {
  const kind = measureBestKind(exercise.tracking);
  if (kind === null) {
    return null;
  }
  const scale = exercise.distance_unit ?? "short";
  const bySession = sessions.flatMap((session) => {
    const sets = session.exercises.filter((entry) => entry.exercise_id === exercise.id).flatMap((entry) => entry.sets);
    const value = measureBestValue(kind, sets, exercise.tracking);
    return value === null ? [] : [{ date: session.local_date, value, display: measureBestText(kind, value, scale) }];
  });
  bySession.sort((a, b) => a.date.localeCompare(b.date));
  const best = bySession.reduce<(typeof bySession)[number] | null>(
    (top, row) => (top === null || row.value > top.value ? row : top),
    null,
  );
  return { kind, title: measureBestTitle(kind), best, by_session: bySession };
}

/** "Plank longest hold 1:02 on 12 Dec. 1 session so far."; null for lifts in reps. */
function measureHeadline(exercise: CatalogRow, measure: Output["measure"]): string | null {
  const last = measure?.by_session.at(-1);
  if (measure === null || last === undefined) {
    return null;
  }
  const count = plural(measure.by_session.length, "workout");
  return `${exercise.name} ${measure.title.toLowerCase()} ${last.display} on ${formatDay(last.date)}. ${count} so far.`;
}

function headlineFor(exercise: CatalogRow, all: readonly Exposure[], trend: Trend | null): string {
  const latest = all.at(-1);
  if (latest === undefined) {
    return `No ${exercise.name} logged yet.`;
  }
  const e1rm = latest.e1rm_lb === null ? "has no est. max" : `Est. max ${formatLb(latest.e1rm_lb, true)}`;
  const pr = latest.prs.some((hit) => hit.kind === "e1rm") ? ", a new best" : "";
  const tail = trend === null ? `${plural(all.length, "workout")} so far.` : `${trend.display}.`;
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

function calibrationOf(exercise: CatalogRow, scope: CalibrationScope): Output["calibration"] {
  const found =
    exercise.tracking === "weight_reps" ? liftCalibrations([exercise.id], scope).get(exercise.id) : undefined;
  if (found === undefined) {
    return null;
  }
  return {
    state: found.state,
    source: found.source,
    from_exercise_id: found.from_exercise_id,
    e1rm_lb: found.e1rm_lb,
    low_lb: Math.round(found.e1rm_lb * (1 - found.spread)),
    high_lb: Math.round(found.e1rm_lb * (1 + found.spread)),
    display: calibrationDisplay(found),
  };
}

/** The check in words: how many hard ratings a later set beat, and which. */
function rpeCheckOf(check: RpeCheck | null) {
  if (check === null) {
    return null;
  }
  const { checked, beaten } = check;
  const display =
    beaten.length === 0
      ? `No later set has beaten any of the ${checked} sets rated 8 or harder in the last 8 weeks, so none ran hard. Only a set to failure shows whether one ran easy.`
      : `${beaten.length} of ${checked} sets rated 8 or harder were beaten later at the same or a heavier load, so those ratings ran hard: more reps were left than logged.`;
  return {
    checked,
    beaten: beaten.slice(0, 10).map((row) => ({
      date: row.date,
      display: `${formatSet(row)} said ${row.reps + 10 - row.rpe} were possible; ${formatSet({ load_lb: row.beaten_load_lb, reps: row.beaten_reps, rpe: null })} on ${formatDay(row.beaten_on)}`,
      by_reps: row.by,
    })),
    display,
  };
}

export async function exerciseProgress(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const exercise = exerciseById(input.exercise_id);
  if (exercise === undefined) {
    return unknownExercise(input.exercise_id);
  }
  const context = await readContext(deps, caller);
  const chain = ExerciseID.array().parse(calibrationChain(input.exercise_id));
  const [loaded, nearFailure] = await Promise.all([
    loadSessions(deps, caller, { exerciseIds: chain, to: context.today }),
    countNearFailure(deps, caller, context.today),
  ]);
  const all = historyOf(loaded).get(input.exercise_id) ?? [];
  const recent = within(all, addDays(weekStart(context.today), -7 * (input.weeks - 1)), context.today);
  const weeks = e1rmByWeek(recent);
  const trend = e1rmTrend(weeks, recent.length);
  const e1rm = bestOf(all, (e) => e.e1rm_lb);
  const load = bestOf(all, (e) => e.top_set?.load_lb ?? null);
  const measure = measureOf(exercise, loaded);
  return {
    ...envelope(context, {
      headline: measureHeadline(exercise, measure) ?? headlineFor(exercise, all, trend),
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
    records: records(all),
    prs: {
      e1rm: e1rm === null ? null : { ...e1rm, display: `Est. max ${formatLb(e1rm.value_lb, true)}` },
      load: load === null ? null : { ...load, display: `New best load: ${formatLb(load.value_lb)}` },
    },
    rpe_at_load: rpeAtLoad(recent),
    flags: liftFlags(all, context.today),
    rpe_check: rpeCheckOf(rpeCheck(all, context.today)),
    calibration: calibrationOf(exercise, {
      athlete: context.athlete,
      sessions: loaded,
      nearFailure,
      asOf: context.today,
    }),
    measure,
  };
}
