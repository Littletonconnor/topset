// The limits a model must repeat when it quotes a summary, in the house voice.
import type { LiftHistory } from "./exposures.ts";
import type { PeriodVolume } from "./periodVolume.ts";
import type { MetricInput } from "./readiness.ts";
import type { Span } from "./periods.ts";
import type { Recovery } from "./recovery.ts";

interface CaveatInput {
  readonly input: {
    readonly period: Span;
    readonly volume_by: "group" | "muscle";
    readonly metrics: readonly MetricInput[] | null;
  };
  readonly history: LiftHistory;
  readonly volume: PeriodVolume;
  readonly recovery: Recovery | null;
}

const plural = (n: number, one: string, many: string): string => `${n} ${n === 1 ? one : many}`;

export const TARGETS_CAVEAT = "Targets are typical hypertrophy ranges, not the lifter's own.";
export const READINESS_CAVEAT = "Readiness needs 14 days of HRV, resting HR or sleep.";

function unratedCaveat(history: LiftHistory, period: Span): string | null {
  let sets = 0;
  let unrated = 0;
  for (const exposures of history.values()) {
    for (const e of exposures) {
      if (e.local_date < period.from || e.local_date > period.to) {
        continue;
      }
      sets += e.sets.length;
      unrated += e.unrated_sets;
    }
  }
  if (unrated === 0) {
    return null;
  }
  return `${unrated} of ${plural(sets, "set has", "sets have")} no RPE; their est. maxes assume a set to failure.`;
}

export function summaryCaveats({ input, history, volume, recovery }: CaveatInput): string[] {
  const caveats: string[] = [];
  const unrated = unratedCaveat(history, input.period);
  if (unrated !== null) {
    caveats.push(unrated);
  }
  if (input.volume_by === "group" && volume.rows.length > 0) {
    caveats.push(TARGETS_CAVEAT);
  }
  const unknown = volume.unknown_exercises.length;
  if (unknown > 0) {
    caveats.push(
      `${plural(unknown, "logged exercise isn't", "logged exercises aren't")} in the catalog, so not counted.`,
    );
  }
  if (input.metrics !== null && recovery === null) {
    caveats.push(READINESS_CAVEAT);
  }
  return caveats;
}
