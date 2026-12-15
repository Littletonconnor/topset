// save_report: the AI's words for a finished week or block, saved with
// Topset's figures for that period frozen beside them, so the report reads
// the same later. The AI sends words and lift ids, never chart numbers.
import { and, eq, gte, isNull, lte } from "drizzle-orm";
import type { ProposalCard } from "@topset/report-app/figures.ts";
import { ReportID } from "@topset/schema/ids.ts";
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
import { loadTrainingSummary, summaryOutput } from "./trainingSummary.ts";
import { reportFigures } from "./reportFigures.ts";
import { guardedWrite } from "./writeGuard.ts";
import { hasScope, writer } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { getActiveProgram } from "./programs.ts";
import { checkInFigures, updateCheckIn } from "./reportSeries.ts";
import { lifterName } from "./athletes.ts";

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

const PROPOSAL_KINDS = {
  new_program: "New program",
  program_change: "Proposed change",
  session_adjustment: "Session adjustment",
} as const;

/** The attached proposal as the report's card, or why it can't be attached. */
async function attachedProposal(
  deps: Deps,
  caller: Caller,
  request: { readonly id: ProposalID | undefined; readonly athleteName: string },
): Promise<ProposalCard | Failure | null> {
  const { id } = request;
  if (id === undefined) {
    return null;
  }
  const [row] = await deps.db
    .select({
      connectionId: proposals.connectionId,
      status: proposals.status,
      kind: proposals.kind,
      title: proposals.title,
    })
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
  if (row.status !== "pending") {
    return failure("not_allowed", {
      message: `That proposal is ${row.status}.`,
      fix: "Attach a pending proposal, or leave proposal_id out.",
    });
  }
  const context = `${PROPOSAL_KINDS[row.kind]} · waiting for ${request.athleteName}`;
  return { id, title: row.title, context, status: "pending" };
}

const NO_HEALTH = "Recovery is hidden: this connection wasn't granted health:read.";

async function figuresFor(deps: Deps, caller: Caller, input: Input) {
  const query = { period: input.period, compare_to: "prior_period", volume_by: "group", series: true } as const;
  const loaded = await loadTrainingSummary(deps, caller, query);
  if (isFailure(loaded)) {
    return loaded;
  }
  const span = loaded.summary.period;
  if (span.to >= loaded.context.today) {
    const fix =
      input.kind === "weekly" ? 'Use period "last_week".' : "Save the block review once its last week has ended.";
    return failure("period_open", { message: `${span.label} hasn't ended (it runs to ${span.to}).`, fix });
  }
  const athleteName = lifterName(loaded.context.athlete);
  const proposal = await attachedProposal(deps, caller, { id: input.proposal_id, athleteName });
  if (isFailure(proposal)) {
    return proposal;
  }
  const figures = reportFigures(loaded, {
    kind: input.kind,
    liftIds: input.lifts.map((lift) => lift.exercise_id),
    author: caller.actor.name,
    proposal,
    recoveryHidden: hasScope(caller, "health:read") ? null : NO_HEALTH,
  });
  // The words may quote anything get_training_summary showed for the period, or the figures.
  const quotable = { summary: summaryOutput(loaded, query), figures };
  return { span, figures, quotable, athleteName };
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
    checkReportText(input, found.quotable) ??
    (await liftProblem(deps, caller, { lifts: input.lifts, span: found.span }));
  if (problem !== null) {
    return problem;
  }
  const program = await getActiveProgram(deps, caller);
  const report = { input, span: found.span, figures: found.figures, program, athleteName: found.athleteName };
  const card = await checkInFigures(deps, caller, input.kind);
  return guardedWrite(deps, caller, {
    output: SaveReportOutput,
    tool: "save_report",
    idempotencyKey: input.idempotency_key,
    input,
    run: async (write): Promise<Output | Failure> => {
      const stored = await storeReport(write, report);
      const onHome = card !== null && stored.note_id !== null;
      if (onHome) {
        await updateCheckIn(write, {
          reportId: ReportID.parse(stored.report.id),
          headline: input.headline,
          figures: card,
        });
      }
      return { ...stored, home_updated: onHome };
    },
  });
}
