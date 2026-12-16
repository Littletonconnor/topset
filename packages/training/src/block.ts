// A block review's "sets by week": each program week's sessions and sets,
// done against planned, with deload weeks and missed sessions named.
import { adherence } from "./adherence.ts";
import type { PlannedSessionInput } from "./adherence.ts";
import { blockRuns, weekFirstDay } from "./blockRuns.ts";
import { blockEnd } from "./periods.ts";
import type { BlockInput } from "./periods.ts";
import type { SessionInput } from "./types.ts";
import { addDays } from "./weeks.ts";

export interface BlockWeek {
  readonly week: number;
  /** The week's first day: the program's start day plus whole weeks, from the day it resumed for a resumed week. */
  readonly from: string;
  readonly sessions_done: number;
  readonly sessions_planned: number;
  readonly sets_done: number;
  readonly sets_planned: number;
  readonly deload: boolean;
  readonly missed: readonly string[];
}

export interface BlockWeeksInput {
  readonly block: BlockInput;
  readonly planned: readonly PlannedSessionInput[];
  readonly sessions: readonly SessionInput[];
  /** Weeks that start after this date aren't listed yet. */
  /** Today: weeks that start later aren't listed, and today's planned day isn't missed yet. */
  readonly as_of: string;
}

/** One row per block week that has started by `as_of`, week 1 first. */
export function blockWeeks({ block, planned, sessions, as_of }: BlockWeeksInput): BlockWeek[] {
  const runs = blockRuns(block.start, block.resumes);
  const last = as_of < blockEnd(block) ? as_of : blockEnd(block);
  const rows: BlockWeek[] = [];
  for (let week = 1; week <= block.weeks; week += 1) {
    const from = weekFirstDay(runs, week);
    if (from > last) {
      break;
    }
    const a = adherence({ planned, sessions, from, to: addDays(from, 6), as_of, block });
    rows.push({
      week,
      from,
      sessions_done: a.sessions_done,
      sessions_planned: a.sessions_planned,
      sets_done: a.sets_done,
      sets_planned: a.sets_planned,
      deload: block.deload_weeks.includes(week),
      missed: a.missed,
    });
  }
  return rows;
}
