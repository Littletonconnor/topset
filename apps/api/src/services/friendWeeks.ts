// The weeks each lifter finished their plan, for the leaderboard. A week is
// held to the program that ran in it, not the one running now; with none, to
// the days a week they usually train, and with neither to two.
import { and, eq, gte, inArray, isNotNull, isNull, or } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import { programVersions, programs } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import type { Lifter } from "./friendFigures.ts";
import { programmedIn } from "./friendPlan.ts";
import { toProgram, toVersion } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";

/** What a week takes from someone with no program and no usual days: the least that keeps strength. */
const NO_PLAN_DAYS = 2;

/** Every program each lifter has run since a day, the latest started first. */
export async function programsSince(
  deps: Deps,
  caller: Caller,
  scope: { friendIds: readonly AthleteID[]; from: string },
): Promise<Map<AthleteID, ActiveProgram[]>> {
  const rows = await deps.db
    .select()
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(
      and(
        inArray(programs.athleteId, [caller.athleteId, ...scope.friendIds]),
        isNotNull(programs.startedOn),
        or(isNull(programs.endedOn), gte(programs.endedOn, scope.from)),
        isNull(programs.deletedAt),
      ),
    );
  const byLifter = new Map<AthleteID, ActiveProgram[]>();
  for (const row of rows) {
    const own = byLifter.get(row.programs.athleteId) ?? [];
    byLifter.set(row.programs.athleteId, own);
    own.push({ program: toProgram(row.programs), version: toVersion(row.program_versions) });
  }
  for (const own of byLifter.values()) {
    own.sort((a, b) => (b.program.started_on ?? "").localeCompare(a.program.started_on ?? ""));
  }
  return byLifter;
}

/** Lifting days the program that ran in a week planned for it; null when none did. */
function plannedThen(ran: readonly ActiveProgram[], week: { from: string; to: string }): number | null {
  for (const active of ran.filter(({ program }) => (program.ended_on ?? week.to) >= week.from)) {
    const days = programmedIn({ active, usualDays: 0 }, week);
    if (days !== null) {
      return days;
    }
  }
  return null;
}

/** Whether the lifter finished each week from `from`, a Monday. A program's days need a lift; any other day counts whatever it was. */
export function weeksFinished(
  lifter: Pick<Lifter, "days" | "liftDays" | "plan">,
  ran: readonly ActiveProgram[],
  span: { from: string; weeks: number },
): boolean[] {
  return Array.from({ length: span.weeks }, (_, i) => {
    const week = { from: addDays(span.from, 7 * i), to: addDays(span.from, 7 * i + 6) };
    const planned = plannedThen(ran, week);
    const days = planned === null ? lifter.days : lifter.liftDays;
    const trained = days.filter((day) => day >= week.from && day <= week.to).length;
    return trained >= (planned ?? (lifter.plan.usualDays || NO_PLAN_DAYS));
  });
}
