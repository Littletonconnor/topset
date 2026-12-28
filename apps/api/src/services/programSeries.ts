// The phases of a longer program, each a program of its own joined by a series
// id: get_program's list of them, and what undoing the first does to the rest.
import { and, asc, eq, isNull, ne, sql } from "drizzle-orm";
import type { ProgramID } from "@topset/schema/ids.ts";
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import { programs, programVersions } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import type { ActiveProgram } from "./programs.ts";
import type { Write } from "./writes.ts";

type Phases = z.input<typeof GetProgramOutput>["phases"];

/** The programs that are phases of one series. */
const inSeries = (seriesId: ProgramID) => sql`${programs.phase}->>'series_id' = ${seriesId}`;

export async function phaseList(deps: Deps, caller: Caller, { program }: ActiveProgram): Promise<Phases> {
  if (program.phase === null) {
    return [];
  }
  const rows = await deps.db
    .select({ program: programs, weeks: programVersions.weeks })
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(
      and(
        eq(programs.athleteId, caller.athleteId),
        inSeries(program.phase.series_id),
        ne(programs.status, "draft"),
        isNull(programs.deletedAt),
      ),
    )
    .orderBy(asc(programs.startedOn), asc(programs.id));
  return rows.flatMap((row) => {
    const { id, phase, startedOn, endedOn } = row.program;
    return phase === null
      ? []
      : [{ id, number: phase.number, name: phase.name, weeks: row.weeks, starts_on: startedOn, ended_on: endedOn }];
  });
}

/** The later phases of a program the lifter took back never start: given an end, no phone waits for them. */
export async function endLaterPhases({ tx, caller, now, today }: Write & { readonly today: string }, first: ProgramID) {
  await tx
    .update(programs)
    .set({ endedOn: today, updatedAt: now, updatedBy: caller.actor, rev: sql`${programs.rev} + 1` })
    .where(
      and(eq(programs.athleteId, caller.athleteId), inSeries(first), ne(programs.id, first), isNull(programs.endedOn)),
    );
}
