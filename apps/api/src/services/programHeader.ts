// The program line get_program opens with: what it is, who built it, its
// deload weeks and progression.
import type { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import { signed } from "./display.ts";
import { scheduleLine } from "./programDisplay.ts";
import type { ActiveProgram } from "./programs.ts";

function originOf({ program }: ActiveProgram): string {
  if (program.origin === "import") {
    return "Imported";
  }
  return program.origin === "ai" ? `Built by ${program.created_by.name}` : "Built in Topset";
}

function deloadOf({ version }: ActiveProgram) {
  const deload = version.deload;
  if (deload === null) {
    return null;
  }
  const weeks = deload.weeks.join(", ");
  const parts = [
    deload.sets_delta === 0
      ? null
      : `${signed(deload.sets_delta)} ${Math.abs(deload.sets_delta) === 1 ? "set" : "sets"}`,
    deload.load_pct === 0 ? null : `${signed(deload.load_pct)}% load`,
  ].filter((part) => part !== null);
  return { weeks: deload.weeks, display: `Week ${weeks}: ${parts.join(", ") || "lighter"}` };
}

function phaseOf({ program: { phase } }: ActiveProgram) {
  return phase === null ? null : { number: phase.number, of: phase.of, name: phase.name };
}

export function programHeader(found: ActiveProgram): z.input<typeof GetProgramOutput>["program"] {
  return {
    id: found.program.id,
    name: found.program.name,
    goal: found.program.goal,
    status: found.program.status,
    version: found.version.number,
    weeks: found.version.weeks,
    started_on: found.program.started_on,
    ended_on: found.program.ended_on,
    deload: deloadOf(found),
    progression: found.version.progression.kind,
    schedule: {
      kind: found.version.schedule,
      display: scheduleLine(found.version.schedule, found.version.days.length),
    },
    phase: phaseOf(found),
    origin: originOf(found),
  };
}
