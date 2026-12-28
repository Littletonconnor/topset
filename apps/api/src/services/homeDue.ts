// What is due for one connection on Home, worked out with plain rules from the
// lifter's log, never a model: a look back once a week and at the end of a
// program. One daily run in the AI's own app asks; an empty list ends the run.
import type { LifterStage } from "@topset/schema/home.ts";
import type { InsightSeries } from "@topset/schema/insight.ts";
import type { DueItem } from "@topset/schema/mcp/writeHome.ts";
import { addDays } from "@topset/training/weeks.ts";
import { blockEnd, weekOf } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";
import type { z } from "zod";
import type { InsightRow } from "./insightRows.ts";

type Due = z.infer<typeof DueItem>;

export interface DueFacts {
  readonly today: string;
  readonly block: BlockInput | null;
  /** Local date of the lifter's first finished workout, or null before it. */
  readonly firstTrained: string | null;
  /** This connection's insights, any status, for when each series last moved. */
  readonly mine: readonly Pick<InsightRow, "series" | "updatedAt">[];
  /** The lifter's local date of an instant. */
  readonly localDateOf: (at: Date) => string;
}

/** The local date this connection last updated a series, or null. */
function lastUpdate(facts: DueFacts, series: InsightSeries): string | null {
  const dates = facts.mine.filter((row) => row.series === series).map((row) => facts.localDateOf(row.updatedAt));
  return dates.length === 0 ? null : (dates.toSorted().at(-1) ?? null);
}

const since = (facts: DueFacts, series: InsightSeries, day: string) => (lastUpdate(facts, series) ?? "") >= day;

/** Last week, once it is over: nothing for a week that ended before the lifter's first workout. */
function weekly(facts: DueFacts): Due[] {
  const first = weekOf(facts.block, facts.today);
  const trained = facts.firstTrained !== null && facts.firstTrained < first;
  return !trained || since(facts, "weekly_check_in", first)
    ? []
    : [
        {
          cadence: "weekly",
          series: "weekly_check_in",
          why: `Last week ended ${addDays(first, -1)} and has no recap.`,
        },
      ];
}

function endOfProgram(facts: DueFacts): Due[] {
  const end = facts.block === null ? null : blockEnd(facts.block);
  return end === null || end >= facts.today || since(facts, "end_of_block", end)
    ? []
    : [{ cadence: "end_of_block", series: "end_of_block", why: `The program ended ${end}.` }];
}

/** Each look back whose moment has come and that has no update yet. */
export const dueItems = (facts: DueFacts): Due[] => [...weekly(facts), ...endOfProgram(facts)];

/** Beginner until 12 workouts (or by the lifter's own word); advanced with the experience and 36 workouts. */
export function stageOf(experience: "new" | "intermediate" | "advanced", workouts: number): LifterStage {
  if (experience === "new" || workouts < 12) {
    return "beginner";
  }
  return experience === "advanced" && workouts >= 36 ? "advanced" : "building";
}
