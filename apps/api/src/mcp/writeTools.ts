// The write tools and the two history reads that come with them. Each handler
// is one service call; idempotency, limits, linting and the change log live in
// services/, shared with the app's routes.
import * as history from "@topset/schema/mcp/readHistory.ts";
import * as log from "@topset/schema/mcp/writeLog.ts";
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { addAiNote } from "../services/addNote.ts";
import { listChanges } from "../services/changeLog.ts";
import { logWorkout } from "../services/logWorkout.ts";
import { validateProgram } from "../services/programValidate.ts";
import { proposeSessionAdjustment } from "../services/proposeAdjustment.ts";
import { proposeProgramChange } from "../services/proposeChange.ts";
import { proposeProgram } from "../services/proposeProgram.ts";
import { listReports } from "../services/reportList.ts";
import { revertChange } from "../services/revertChange.ts";
import { saveReport } from "../services/saveReport.ts";
import { withdrawProposal } from "../services/withdrawProposal.ts";
import { bind } from "./calls.ts";
import type { BoundTool } from "./calls.ts";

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
