// The parts of a report's figures that read the whole period: the stat tiles
// across the top and the hard-sets chart. Every string is house notation, so
// the report app only lays them out.
import type { Lift, Tile, Volume } from "@topset/report-app/figures.ts";
import { formatCount, formatCountDelta, formatDelta, formatLb, unitSymbol } from "@topset/training/display.ts";
import { displayUnit, fromPounds } from "@topset/training/units.ts";
import { GROUP_TARGETS, periodVolume } from "@topset/training/periodVolume.ts";
import type { BandStatus } from "@topset/training/periodVolume.ts";
import type { TrainingSummary } from "@topset/training/summary.ts";
import type { SessionInput } from "@topset/training/types.ts";
import { MuscleGroup } from "@topset/schema/vocab.ts";
import { trainingCatalog } from "./catalog.ts";
import { exerciseRef } from "./summaryShape.ts";

const PR_WORDS = { e1rm: "e1RM", load: "load", rep: "rep", volume: "volume" } as const;

/** 84213 → "84.2k"; under 10,000 in full: "8,450". In the lifter's unit. */
function compactLb(pounds: number): string {
  const value = fromPounds(pounds, displayUnit());
  return value < 10_000 ? formatCount(value) : `${(Math.round(value / 100) / 10).toFixed(1)}k`;
}

function sessionsTile(summary: TrainingSummary, kind: "weekly" | "block"): Tile {
  const { sessions_done: done, sessions_planned: planned } = summary.adherence;
  if (planned === 0) {
    return { label: "Sessions", value: String(summary.sessions), suffix: null, detail: null };
  }
  const missed = planned - done;
  const weekly = missed > 0 ? `${missed} missed` : "as planned";
  const detail = kind === "weekly" ? weekly : `${Math.round((100 * done) / planned)}%`;
  return { label: "Sessions", value: String(done), suffix: `of ${planned}`, detail };
}

function setsTile(summary: TrainingSummary): Tile {
  const { sets_done: done, sets_planned: planned, pct } = summary.adherence;
  return {
    label: "Sets",
    value: formatCount(done),
    suffix: planned === 0 ? null : `of ${formatCount(planned)}`,
    detail: pct === null ? null : `${pct}%`,
  };
}

/** Tonnage against the comparison period, worked out over the same sessions. */
function tonnageTile(summary: TrainingSummary, sessions: readonly SessionInput[]): Tile {
  const { compare } = summary;
  const prior =
    compare === null
      ? 0
      : periodVolume({ sessions, catalog: trainingCatalog(), period: compare, compare: null, by: "group" }).tonnage_lb;
  const change = prior > 0 ? Math.round((100 * (summary.tonnage_lb - prior)) / prior) : null;
  const vs = compare === null ? "" : ` vs ${compare.label.toLowerCase()}`;
  return {
    label: "Tonnage",
    value: compactLb(summary.tonnage_lb),
    suffix: unitSymbol(),
    detail: change === null ? null : `${formatCountDelta(change)}%${vs}`,
  };
}

function bestsTile(summary: TrainingSummary): Tile {
  const [first] = summary.prs;
  const e1rmPrs = summary.prs.filter((pr) => pr.kind === "e1rm").length;
  const weekly = first === undefined ? null : `${exerciseRef(first.exercise_id).name} ${PR_WORDS[first.kind]}`;
  const detail = summary.prs.length > 1 && e1rmPrs > 0 ? `${e1rmPrs} e1RM PR${e1rmPrs === 1 ? "" : "s"}` : weekly;
  return { label: "Bests", value: String(summary.prs.length), suffix: null, detail };
}

/** The first picked lift with a block change, as a tile: "Back Squat e1RM 402 lb +26". */
function strengthTile(lifts: readonly Lift[]): Tile | null {
  for (const lift of lifts) {
    if (lift.block !== null) {
      const { end_lb: end, change_lb: change } = lift.block;
      return {
        label: `${lift.exercise.name} e1RM`,
        value: formatLb(end, true),
        suffix: unitSymbol(),
        detail: formatDelta(change, true),
      };
    }
  }
  return null;
}

export function reportTiles(
  loaded: { readonly summary: TrainingSummary; readonly sessions: readonly SessionInput[] },
  report: { readonly kind: "weekly" | "block"; readonly lifts: readonly Lift[] },
): Tile[] {
  const { summary, sessions } = loaded;
  if (report.kind === "weekly") {
    return [sessionsTile(summary, "weekly"), setsTile(summary), tonnageTile(summary, sessions), bestsTile(summary)];
  }
  const strength = strengthTile(report.lifts);
  const fourth = strength ?? tonnageTile(summary, sessions);
  return [sessionsTile(summary, "block"), setsTile(summary), bestsTile(summary), fourth];
}

const FLAGS: Readonly<Record<BandStatus, "under" | "low" | "over" | null>> = {
  low: "under",
  low_edge: "low",
  ok: null,
  high_edge: null,
  high: "over",
};

const labelOf = (group: string): string => `${group.charAt(0).toUpperCase()}${group.slice(1)}`;

/** Hard sets per muscle group that was trained, now or in the comparison, against its typical band. */
export function reportVolume(summary: TrainingSummary, kind: "weekly" | "block"): Volume | null {
  const groups = summary.volume.flatMap((row) => {
    const group = MuscleGroup.safeParse(row.key);
    if (!group.success || (row.hard_sets === 0 && (row.prior ?? 0) === 0)) {
      return [];
    }
    const target = GROUP_TARGETS[group.data];
    const flag = row.status === null ? null : FLAGS[row.status];
    return [
      {
        label: labelOf(group.data),
        sets: row.hard_sets,
        target_min: target.min,
        target_max: target.max,
        prior: row.prior,
        flag,
      },
    ];
  });
  if (groups.length === 0) {
    return null;
  }
  const compareLabel = summary.compare === null ? null : summary.compare.label.toLowerCase();
  return { compare_label: compareLabel, per_week: kind === "block", groups };
}
