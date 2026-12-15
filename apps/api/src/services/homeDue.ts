// What is due for one connection on Home, worked out with plain rules from the
// lifter's cadences and log, never a model. One daily run
// in the AI's own app asks; an empty list ends the run.
import type { Cadence, LifterStage } from "@topset/schema/home.ts";
import type { InsightSeries } from "@topset/schema/insight.ts";
import type { DueItem } from "@topset/schema/mcp/writeHome.ts";
import { addDays } from "@topset/training/weeks.ts";
import { blockEnd, weekOf } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import type { z } from "zod";
import type { InsightRow } from "./insightRows.ts";

type Due = z.infer<typeof DueItem>;

const WEEKDAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"] as const;

export interface DueFacts {
  readonly today: string;
  readonly cadences: readonly Cadence[];
  /** Weekdays the active program trains, "mon"… */
  readonly plannedDays: readonly string[];
  readonly block: BlockInput | null;
  /** Local date of the lifter's first finished workout, or null before it. */
  readonly firstTrained: string | null;
  /** Local dates of today's sessions, started or finished. */
  readonly startedToday: boolean;
  /** A workout finished since this connection last asked. */
  readonly finishedSinceLastAsk: boolean;
  /** This connection's insights, any status, for when each series last moved. */
  readonly mine: readonly Pick<InsightRow, "series" | "updatedAt">[];
  /** The lifter's local date of an instant. */
  readonly localDateOf: (at: Date) => string;
}

export const weekdayOf = (day: string): string => WEEKDAYS[new Date(`${day}T12:00:00Z`).getUTCDay()] ?? "mon";

/** The local date this connection last updated a series, or null. */
function lastUpdate(facts: DueFacts, series: InsightSeries): string | null {
  const dates = facts.mine.filter((row) => row.series === series).map((row) => facts.localDateOf(row.updatedAt));
  return dates.length === 0 ? null : (dates.toSorted().at(-1) ?? null);
}

const since = (facts: DueFacts, series: InsightSeries, day: string) => (lastUpdate(facts, series) ?? "") >= day;

/** Whether the lifter trained before `day`: a week or month that ended with nothing logged has no check-in to write. */
const trainedBefore = (facts: DueFacts, day: string) => facts.firstTrained !== null && facts.firstTrained < day;

type Check = (facts: DueFacts) => Due | null;

const CHECKS: Readonly<Record<Cadence, Check>> = {
  before_training: (facts) =>
    facts.plannedDays.includes(weekdayOf(facts.today)) &&
    !facts.startedToday &&
    !since(facts, "before_training", facts.today)
      ? { cadence: "before_training", series: "before_training", why: "A session is planned today and hasn't started." }
      : null,
  after_training: (facts) =>
    facts.finishedSinceLastAsk
      ? { cadence: "after_training", series: "after_training", why: "A workout finished since you last looked." }
      : null,
  weekly: (facts) => {
    const first = weekOf(facts.block, facts.today);
    return !trainedBefore(facts, first) || since(facts, "weekly_check_in", first)
      ? null
      : {
          cadence: "weekly",
          series: "weekly_check_in",
          why: `Last week ended ${addDays(first, -1)} and has no check-in.`,
        };
  },
  monthly: (facts) => {
    const first = `${facts.today.slice(0, 8)}01`;
    return !trainedBefore(facts, first) || since(facts, "monthly", first)
      ? null
      : { cadence: "monthly", series: "monthly", why: `Last month ended ${addDays(first, -1)} and has no review.` };
  },
  end_of_block: (facts) => {
    const end = facts.block === null ? null : blockEnd(facts.block);
    return end === null || end >= facts.today || since(facts, "end_of_block", end)
      ? null
      : { cadence: "end_of_block", series: "end_of_block", why: `The block ended ${end}.` };
  },
};

const ORDER: readonly Cadence[] = ["before_training", "after_training", "weekly", "monthly", "end_of_block"];

/** Each cadence the lifter turned on whose moment has come and has no update yet. */
export function dueItems(facts: DueFacts): Due[] {
  return ORDER.filter((cadence) => facts.cadences.includes(cadence)).flatMap((cadence) => CHECKS[cadence](facts) ?? []);
}

/** Beginner until 12 workouts (or by the lifter's own word); advanced with the experience and 36 workouts. */
export function stageOf(experience: "new" | "intermediate" | "advanced", workouts: number): LifterStage {
  if (experience === "new" || workouts < 12) {
    return "beginner";
  }
  return experience === "advanced" && workouts >= 36 ? "advanced" : "building";
}
