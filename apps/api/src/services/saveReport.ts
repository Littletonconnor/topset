// save_report: the AI's words for a finished week or block, saved with
// Topset's figures for that period frozen beside them, so the report reads
// the same later. The AI sends words and lift ids, never chart numbers.
import { and, eq, gte, isNull, lte } from "drizzle-orm";
import type { ProposalID } from "@topset/schema/ids.ts";
import { SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import type { SaveReportInput } from "@topset/schema/mcp/writeLog.ts";
import type { z } from "zod";
import { proposals } from "../db/proposals.ts";
import { sessionExercises, sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { checkReportText } from "./reportChecks.ts";
import { storeReport } from "./reportStore.ts";
import { summarizeTraining } from "./trainingSummary.ts";
import { readContext } from "./readContext.ts";
import { guardedWrite } from "./writeGuard.ts";
import { writer } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { getActiveProgram } from "./programs.ts";

type Input = z.infer<typeof SaveReportInput>;
type Output = z.input<typeof SaveReportOutput>;

/** Exercise ids with a completed session in the span. */
async function trainedIn(deps: Deps, caller: Caller, span: { from: string; to: string }): Promise<Set<string>> {
  const rows = await deps.db
    .selectDistinct({ id: sessionExercises.exerciseId })
    .from(sessionExercises)
    .innerJoin(
      sessions,
      and(eq(sessions.athleteId, sessionExercises.athleteId), eq(sessions.id, sessionExercises.sessionId)),
    )
    .where(
      and(
        eq(sessions.athleteId, caller.athleteId),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
        gte(sessions.localDate, span.from),
        lte(sessions.localDate, span.to),
      ),
    );
  return new Set(rows.map((row) => row.id));
}

async function proposalProblem(deps: Deps, caller: Caller, id: ProposalID | undefined): Promise<Failure | null> {
  if (id === undefined) {
    return null;
  }
  const [row] = await deps.db
    .select({ connectionId: proposals.connectionId, status: proposals.status })
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.id, id)));
  if (row === undefined) {
    return failure("not_found", {
      message: `No proposal with id ${id}.`,
      fix: "Attach the id propose_* returned, or leave proposal_id out.",
    });
  }
  if (row.connectionId !== writer(caller)) {
    return failure("not_owner", {
      message: "That proposal is another AI's.",
      fix: "Attach only your own pending proposal.",
    });
  }
  return row.status === "pending"
    ? null
    : failure("not_allowed", {
        message: `That proposal is ${row.status}.`,
        fix: "Attach a pending proposal, or leave proposal_id out.",
      });
}

async function figuresFor(deps: Deps, caller: Caller, input: Input) {
  const summary = await summarizeTraining(deps, caller, {
    period: input.period,
    compare_to: "prior_period",
    volume_by: "group",
    series: true,
  });
  if (isFailure(summary)) {
    return summary;
  }
  const context = await readContext(deps, caller);
  if (summary.period.to >= context.today) {
    const fix =
      input.kind === "weekly" ? 'Use period "last_week".' : "Save the block review once its last week has ended.";
    return failure("period_open", {
      message: `${summary.period.label} hasn't ended (it runs to ${summary.period.to}).`,
      fix,
    });
  }
  const { as_of: _asOf, tz: _tz, next_cursor: _cursor, ...figures } = summary;
  return { span: summary.period, figures, context };
}

async function liftProblem(
  deps: Deps,
  caller: Caller,
  { lifts, span }: { lifts: Input["lifts"]; span: { from: string; to: string } },
): Promise<Failure | null> {
  const trained = await trainedIn(deps, caller, span);
  const missing = lifts.find((lift) => !trained.has(lift.exercise_id));
  if (missing === undefined) {
    return null;
  }
  const list = [...trained].map((id) => ({ id, name: exerciseById(id)?.name ?? id }));
  return failure(
    "unknown_lift",
    {
      message: `${exerciseById(missing.exercise_id)?.name ?? missing.exercise_id} wasn't trained in the period.`,
      fix: "Pick lifts from details.trained.",
    },
    { trained: list },
  );
}

export async function saveReport(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const found = await figuresFor(deps, caller, input);
  if (isFailure(found)) {
    return found;
  }
  const problem =
    checkReportText(input, found.figures) ??
    (await liftProblem(deps, caller, { lifts: input.lifts, span: found.span })) ??
    (await proposalProblem(deps, caller, input.proposal_id));
  if (problem !== null) {
    return problem;
  }
  const program = await getActiveProgram(deps, caller);
  const request = {
    output: SaveReportOutput,
    tool: "save_report",
    idempotencyKey: input.idempotency_key,
    input,
  };
  const report = {
    input,
    span: found.span,
    figures: found.figures,
    program,
    athleteName: found.context.athlete.display_name,
  };
  return guardedWrite(deps, caller, {
    ...request,
    run: async (write): Promise<Output | Failure> => storeReport(write, report),
  });
}
