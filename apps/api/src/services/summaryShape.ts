// packages/training's TrainingSummary in the get_training_summary contract:
// exercise ids become { id, name }, volume rows name their group or muscle,
// and a headline leads with what a check-in would say first.
import type { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import { Rpe } from "@topset/schema/primitives.ts";
import { Muscle, MuscleGroup } from "@topset/schema/vocab.ts";
import type { LiftFigures } from "@topset/training/liftSummary.ts";
import type { VolumeRow } from "@topset/training/periodVolume.ts";
import type { Recovery } from "@topset/training/recovery.ts";
import type { TrainingSummary } from "@topset/training/summary.ts";
import type { z } from "zod";
import { exerciseById } from "./catalog.ts";
import { plural } from "./display.ts";

type Output = z.input<typeof GetTrainingSummaryOutput>;
type Group = z.infer<typeof MuscleGroup>;

/** Lifts listed in full; the rest are counted in more_lifts. */
export const SHOWN_LIFTS = 6;

const flagged = (lift: LiftFigures): boolean => lift.flags.stall || lift.flags.rpe_drift;

/**
 * The lifts a check-in sees in full: stalled and drifting lifts first, since
 * they are what a coach acts on, then the rest in the summary's order. A week
 * of PRs must never push a stall into more_lifts.
 */
export function shownLifts(lifts: readonly LiftFigures[]): LiftFigures[] {
  return [...lifts.filter(flagged), ...lifts.filter((lift) => !flagged(lift))].slice(0, SHOWN_LIFTS);
}

export const exerciseRef = (id: string) => ({ id, name: exerciseById(id)?.name ?? id });

export function liftLine(lift: LiftFigures): Output["lifts"][number] {
  return {
    exercise: exerciseRef(lift.exercise_id),
    top_set: {
      load_lb: lift.top_set.load_lb,
      reps: lift.top_set.reps,
      rpe: Rpe.nullable().catch(null).parse(lift.top_set.rpe),
      display: lift.top_set.display,
      date: lift.top_set.date,
      days_ago: lift.top_set.days_ago,
    },
    e1rm: lift.e1rm,
    flags: { pr: [...lift.flags.pr], stall: lift.flags.stall, rpe_drift: lift.flags.rpe_drift },
    ...(lift.e1rm_by_week === undefined
      ? {}
      : { e1rm_by_week: lift.e1rm_by_week.map((w) => ({ week_of: w.week_of, e1rm_lb: w.e1rm_lb })) }),
    ...(lift.exposures === undefined ? {} : { exposures: lift.exposures }),
    ...(lift.block === undefined ? {} : { block: lift.block }),
  };
}

const isGroup = (key: string): key is Group => MuscleGroup.safeParse(key).success;
const isMuscle = (key: string): key is z.infer<typeof Muscle> => Muscle.safeParse(key).success;

const base = (row: VolumeRow) => ({
  hard_sets: row.hard_sets,
  prior: row.prior,
  target: row.target,
  status: row.status,
});

/**
 * Rows keyed by group or by muscle, as asked. Chest, quads, hamstrings, glutes
 * and calves name both a group and a muscle, so a muscle row is never told
 * apart by its key: the summary was built for one view only.
 */
export function volumeRows(rows: readonly VolumeRow[], by: "group" | "muscle"): Output["volume"] {
  if (by === "group") {
    return rows.flatMap((row) => (isGroup(row.key) ? [{ group: row.key, ...base(row) }] : []));
  }
  return rows.flatMap((row) => (isMuscle(row.key) ? [{ muscle: row.key, ...base(row) }] : []));
}

export function recoveryOf(recovery: Recovery | null, series: boolean): Output["recovery"] {
  if (recovery === null) {
    return null;
  }
  return {
    readiness_days: recovery.readiness_days,
    display: recovery.display,
    ...(series ? { days: recovery.days.map((d) => ({ date: d.date, band: d.band, word: d.word })) } : {}),
  };
}

const liftName = (lift: LiftFigures) => exerciseRef(lift.exercise_id).name;

/** Stalls first: they need a decision, PRs don't. */
function liftNews(lifts: readonly LiftFigures[]): string | null {
  const prs = lifts.filter((lift) => lift.prs.length > 0).map((lift) => `${liftName(lift)} new best`);
  const stalled = lifts.filter((lift) => lift.flags.stall).map((lift) => `${liftName(lift)} stalled`);
  const news = [...stalled, ...prs].slice(0, 3);
  return news.length === 0 ? null : news.join(", ");
}

/** "Week 3: 2 of 4 workouts, 31 of 33 sets (94%). Incline Press stalled, Back Squat new best. A deload is due." */
export function summaryHeadline(summary: TrainingSummary, deloadDue = false): string {
  const { adherence, period } = summary;
  if (summary.sessions === 0) {
    return `${period.label}: no workouts logged.`;
  }
  const sessions =
    adherence.sessions_planned === 0
      ? plural(summary.sessions, "workout")
      : `${adherence.sessions_done} of ${plural(adherence.sessions_planned, "workout")}`;
  const news = liftNews(summary.lifts);
  const deload = deloadDue ? " A deload is due." : "";
  return `${period.label}: ${sessions}, ${adherence.display}.${news === null ? "" : ` ${news}.`}${deload}`;
}
