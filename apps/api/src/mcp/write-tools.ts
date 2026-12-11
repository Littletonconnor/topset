// The write tools and the two history reads that come with them. Each handler
// is one service call; idempotency, limits, linting and the change log live in
// services/, shared with the app's routes.
import * as history from "@topset/schema/mcp/read-history.ts";
import * as log from "@topset/schema/mcp/write-log.ts";
import * as program from "@topset/schema/mcp/write-program.ts";
import { addAiNote } from "../services/add-note.ts";
import { listChanges } from "../services/change-log.ts";
import { logWorkout } from "../services/log-workout.ts";
import { validateProgram } from "../services/program-validate.ts";
import { proposeSessionAdjustment } from "../services/propose-adjustment.ts";
import { proposeProgramChange } from "../services/propose-change.ts";
import { proposeProgram } from "../services/propose-program.ts";
import { listReports } from "../services/report-list.ts";
import { revertChange } from "../services/revert-change.ts";
import { saveReport } from "../services/save-report.ts";
import { withdrawProposal } from "../services/withdraw-proposal.ts";
import { bind, type BoundTool } from "./calls.ts";

export const WRITE_TOOLS: readonly BoundTool[] = [
  bind(
    { name: "list_changes", input: history.ListChangesInput, output: history.ListChangesOutput },
    async ({ deps, caller }, input) => listChanges(deps, caller, input),
  ),
  bind(
    { name: "list_reports", input: history.ListReportsInput, output: history.ListReportsOutput },
    async ({ deps, caller }, input) => listReports(deps, caller, input),
  ),
  bind(
    { name: "validate_program", input: program.ValidateProgramInput, output: program.ValidateProgramOutput },
    async ({ deps, caller }, input) => (await validateProgram(deps, caller, input.program)).output,
  ),
  bind(
    { name: "propose_program", input: program.ProposeProgramInput, output: program.ProposeProgramOutput },
    async ({ deps, caller }, input) => proposeProgram(deps, caller, input),
  ),
  bind(
    {
      name: "propose_program_change",
      input: program.ProposeProgramChangeInput,
      output: program.ProposeProgramChangeOutput,
    },
    async ({ deps, caller }, input) => proposeProgramChange(deps, caller, input),
  ),
  bind(
    {
      name: "propose_session_adjustment",
      input: program.ProposeSessionAdjustmentInput,
      output: program.ProposeSessionAdjustmentOutput,
    },
    async ({ deps, caller }, input) => proposeSessionAdjustment(deps, caller, input),
  ),
  bind(
    { name: "withdraw_proposal", input: program.WithdrawProposalInput, output: program.WithdrawProposalOutput },
    async ({ deps, caller }, input) => withdrawProposal(deps, caller, input),
  ),
  bind(
    { name: "log_session", input: log.LogSessionInput, output: log.LogSessionOutput },
    async ({ deps, caller }, input) => logWorkout(deps, caller, input),
  ),
  bind({ name: "add_note", input: log.AddNoteInput, output: log.AddNoteOutput }, async ({ deps, caller }, input) =>
    addAiNote(deps, caller, input),
  ),
  bind(
    { name: "save_report", input: log.SaveReportInput, output: log.SaveReportOutput },
    async ({ deps, caller }, input) => saveReport(deps, caller, input),
  ),
  bind(
    { name: "revert_change", input: log.RevertChangeInput, output: log.RevertChangeOutput },
    async ({ deps, caller }, input) => revertChange(deps, caller, input),
  ),
];
