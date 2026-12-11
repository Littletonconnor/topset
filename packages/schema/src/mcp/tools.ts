// The 18 MCP tools: name, scope, and the input and output each one promises.
// The server registers tools from this list, and `pnpm gen` writes their JSON
// Schemas, so the contract and the server cannot list different tools.
import type { z } from "zod";
import type { Scope } from "../audit.ts";
import * as history from "./read-history.ts";
import * as plan from "./read-plan.ts";
import * as training from "./read-training.ts";
import * as log from "./write-log.ts";
import * as program from "./write-program.ts";

export interface ToolContract {
  readonly name: string;
  /** health:read also gates readiness fields inside other reads; revert_change takes the original write's scope. */
  readonly scope: Scope | "original";
  /** Reads carry readOnlyHint; writes carry destructiveHint false and idempotentHint true. */
  readonly readOnly: boolean;
  readonly description: string;
  readonly input: z.ZodType;
  readonly output: z.ZodType;
}

type ToolFields = Omit<ToolContract, "readOnly">;

function read(tool: ToolFields & { readonly scope: Scope }): ToolContract {
  return { ...tool, readOnly: true };
}

function write(tool: ToolFields): ToolContract {
  return { ...tool, readOnly: false };
}

export const TOOLS: readonly ToolContract[] = [
  read({
    name: "get_athlete",
    scope: "training:read",
    description:
      "Who the lifter is: goal, schedule, constraints, equipment and how this connection is set up. Call it first.",
    input: plan.GetAthleteInput,
    output: plan.GetAthleteOutput,
  }),
  read({
    name: "get_training_summary",
    scope: "training:read",
    description:
      "A period against a comparison: sessions, adherence, top sets, e1RM change, PRs, hard sets per muscle, flags.",
    input: training.GetTrainingSummaryInput,
    output: training.GetTrainingSummaryOutput,
  }),
  read({
    name: "get_sessions",
    scope: "training:read",
    description: 'Workouts in a window, newest first. Summary lines by default; every set with detail "sets".',
    input: training.GetSessionsInput,
    output: training.GetSessionsOutput,
  }),
  read({
    name: "get_exercise_progress",
    scope: "training:read",
    description: "One exercise over time: weekly best e1RM, rep maxes, PRs, RPE at the loads used most, and the trend.",
    input: training.GetExerciseProgressInput,
    output: training.GetExerciseProgressOutput,
  }),
  read({
    name: "get_readiness",
    scope: "health:read",
    description: "Daily readiness with its inputs against the 30-day baseline.",
    input: plan.GetReadinessInput,
    output: plan.GetReadinessOutput,
  }),
  read({
    name: "get_program",
    scope: "training:read",
    description:
      "The program, where the lifter is in it, its stable keys, next targets and recent proposals. Read it before any change.",
    input: plan.GetProgramInput,
    output: plan.GetProgramOutput,
  }),
  read({
    name: "search_exercises",
    scope: "training:read",
    description:
      "The exercise catalog plus the lifter's own, by name or alias. Filters to what the default gym can load.",
    input: plan.SearchExercisesInput,
    output: plan.SearchExercisesOutput,
  }),
  read({
    name: "list_changes",
    scope: "training:read",
    description: "The change log, newest first. Rows with yours: true are the ones this connection may revert.",
    input: history.ListChangesInput,
    output: history.ListChangesOutput,
  }),
  read({
    name: "list_reports",
    scope: "training:read",
    description: "Earlier progress reports, newest first. Ask for one by report_id to get its sections.",
    input: history.ListReportsInput,
    output: history.ListReportsOutput,
  }),
  read({
    name: "validate_program",
    scope: "program:propose",
    description:
      "Checks a program without saving it: errors, warnings, hard sets per muscle group, minutes per day, constraints.",
    input: program.ValidateProgramInput,
    output: program.ValidateProgramOutput,
  }),
  write({
    name: "propose_program",
    scope: "program:propose",
    description: "A whole new program as a draft. The lifter accepts, edits or rejects it in the app.",
    input: program.ProposeProgramInput,
    output: program.ProposeProgramOutput,
  }),
  write({
    name: "propose_program_change",
    scope: "program:propose",
    description: "Edits to the current version, addressed by keys from get_program. Accepting writes the next version.",
    input: program.ProposeProgramChangeInput,
    output: program.ProposeProgramChangeOutput,
  }),
  write({
    name: "propose_session_adjustment",
    scope: "program:propose",
    description: "A one-off tweak to one planned session, today or later. No new version; next targets are unaffected.",
    input: program.ProposeSessionAdjustmentInput,
    output: program.ProposeSessionAdjustmentOutput,
  }),
  write({
    name: "log_session",
    scope: "log:write",
    description: "Logs a workout done away from the app. Lands at once, attributed to this connection, with undo.",
    input: log.LogSessionInput,
    output: log.LogSessionOutput,
  }),
  write({
    name: "add_note",
    scope: "notes:write",
    description: "A note the lifter sees in the app, on a session, exercise, day, program or the athlete.",
    input: log.AddNoteInput,
    output: log.AddNoteOutput,
  }),
  write({
    name: "save_report",
    scope: "notes:write",
    description: "Saves a weekly or block report: your words, with Topset's figures for the period frozen beside them.",
    input: log.SaveReportInput,
    output: log.SaveReportOutput,
  }),
  write({
    name: "withdraw_proposal",
    scope: "program:propose",
    description: "Pulls back this connection's own pending proposal.",
    input: program.WithdrawProposalInput,
    output: program.WithdrawProposalOutput,
  }),
  write({
    name: "revert_change",
    scope: "original",
    description:
      "Undoes a change this connection made. For a program version, writes a new version with the earlier content.",
    input: log.RevertChangeInput,
    output: log.RevertChangeOutput,
  }),
];
