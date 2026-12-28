// The programs the lifter ran before: stopped, replaced or finished, with at
// least one workout logged on them. "last_block" reads the newest, and
// get_program lists them.
import { and, desc, eq, exists, inArray, isNull, lte } from "drizzle-orm";
import { addDays } from "@topset/training/weeks.ts";
import { blockEnd } from "@topset/training/periods.ts";
import type { PeriodInput } from "@topset/training/periods.ts";
import { programs, programVersions } from "../db/programs.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { isFailure } from "./failures.ts";
import { blockOf, localDate, spanOf } from "./periods.ts";
import { toProgram, toVersion } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import type { ReadContext } from "./readContext.ts";

/** Newest first; more than a year of 6-week programs. */
const SHOWN = 10;

/** The day a past program ended: the day before the one running now, when that took over the same day. */
function endedOn(stopped: string, started: string, active: ActiveProgram | null): string {
  const next = active?.program.started_on ?? null;
  return next !== null && next > started && next <= stopped ? addDays(next, -1) : stopped;
}

const lastDay = (found: ActiveProgram): string => {
  const block = blockOf(found);
  return block === null ? "" : blockEnd(block);
};

/** Past programs, the last to end first, each with the day it ended. The active one counts once its weeks are over. */
export async function pastPrograms(
  deps: Deps,
  caller: Caller,
  { context, active }: { readonly context: ReadContext; readonly active: ActiveProgram | null },
): Promise<ActiveProgram[]> {
  const trained = deps.db
    .select({ id: sessions.id })
    .from(sessions)
    .where(
      and(
        eq(sessions.athleteId, caller.athleteId),
        eq(sessions.programId, programs.id),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
      ),
    );
  const rows = await deps.db
    .select()
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(
      and(
        eq(programs.athleteId, caller.athleteId),
        inArray(programs.status, ["inactive", "ended"]),
        lte(programs.startedOn, context.today),
        isNull(programs.deletedAt),
        exists(trained),
      ),
    )
    .orderBy(desc(programs.startedOn), desc(programs.id))
    .limit(SHOWN);
  const past = rows.map((row): ActiveProgram => {
    const program = toProgram(row.programs);
    // Until the phone says which day it stopped, the day the server stopped it.
    const stopped = program.ended_on ?? localDate(row.programs.updatedAt, context.athlete.tz);
    const ended = endedOn(stopped, program.started_on ?? stopped, active);
    return { program: { ...program, ended_on: ended }, version: toVersion(row.program_versions) };
  });
  const finished = active !== null && blockOf(active) !== null && lastDay(active) < context.today ? [active] : [];
  return [...finished, ...past].toSorted((a, b) => lastDay(b).localeCompare(lastDay(a)));
}

/** A period resolved, with the program it is about: the one that ended last for last_block, else the active one. */
export async function periodScope(
  deps: Deps,
  caller: Caller,
  asked: { readonly period: PeriodInput; readonly context: ReadContext; readonly active: ActiveProgram | null },
) {
  const { period, context, active } = asked;
  const found = period === "last_block" ? ((await pastPrograms(deps, caller, asked))[0] ?? null) : active;
  const block = blockOf(found);
  const span = spanOf(period, context.today, block);
  return isFailure(span) ? span : { found, block, span };
}
