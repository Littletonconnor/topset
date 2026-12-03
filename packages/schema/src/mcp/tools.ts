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

function read(name: string, scope: Scope, description: string, input: z.ZodType, output: z.ZodType): ToolContract {
  return { name, scope, readOnly: true, description, input, output };
}

function write(name: string, scope: Scope | "original", description: string, input: z.ZodType, output: z.ZodType) {
  return { name, scope, readOnly: false, description, input, output } satisfies ToolContract;
}

export const TOOLS: readonly ToolContract[] = [
  read(
    "get_athlete",
    "training:read",
    "Who the lifter is: goal, schedule, constraints, equipment and how this connection is set up. Call it first.",
    plan.GetAthleteInput,
    plan.GetAthleteOutput,
  ),
  read(
    "get_training_summary",
    "training:read",
    "A period against a comparison: sessions, adherence, top sets, e1RM change, PRs, hard sets per muscle, flags.",
    training.GetTrainingSummaryInput,
    training.GetTrainingSummaryOutput,
  ),
  read(
    "get_sessions",
    "training:read",
    'Workouts in a window, newest first. Summary lines by default; every set with detail "sets".',
    training.GetSessionsInput,
    training.GetSessionsOutput,
  ),
  read(
    "get_exercise_progress",
    "training:read",
    "One exercise over time: weekly best e1RM, rep maxes, PRs, RPE at the loads used most, and the trend.",
    training.GetExerciseProgressInput,
    training.GetExerciseProgressOutput,
  ),
  read(
    "get_readiness",
    "health:read",
    "Daily readiness with its inputs against the 30-day baseline.",
    plan.GetReadinessInput,
    plan.GetReadinessOutput,
  ),
  read(
    "get_program",
    "training:read",
    "The program, where the lifter is in it, its stable keys, next targets and recent proposals. Read it before any change.",
    plan.GetProgramInput,
    plan.GetProgramOutput,
  ),
  read(
    "search_exercises",
    "training:read",
    "The exercise catalog plus the lifter's own, by name or alias. Filters to what the default gym can load.",
    plan.SearchExercisesInput,
    plan.SearchExercisesOutput,
  ),
  read(
    "list_changes",
    "training:read",
    "The change log, newest first. Rows with yours: true are the ones this connection may revert.",
    history.ListChangesInput,
    history.ListChangesOutput,
  ),
  read(
    "list_reports",
    "training:read",
    "Earlier progress reports, newest first. Ask for one by report_id to get its sections.",
    history.ListReportsInput,
    history.ListReportsOutput,
  ),
  read(
    "validate_program",
    "program:propose",
    "Checks a program without saving it: errors, warnings, hard sets per muscle group, minutes per day, constraints.",
    program.ValidateProgramInput,
    program.ValidateProgramOutput,
  ),
  write(
    "propose_program",
    "program:propose",
    "A whole new program as a draft. The lifter accepts, edits or rejects it in the app.",
    program.ProposeProgramInput,
    program.ProposeProgramOutput,
  ),
  write(
    "propose_program_change",
    "program:propose",
    "Edits to the current version, addressed by keys from get_program. Accepting writes the next version.",
    program.ProposeProgramChangeInput,
    program.ProposeProgramChangeOutput,
  ),
  write(
    "propose_session_adjustment",
    "program:propose",
    "A one-off tweak to one planned session, today or later. No new version; next targets are unaffected.",
    program.ProposeSessionAdjustmentInput,
    program.ProposeSessionAdjustmentOutput,
  ),
  write(
    "log_session",
    "log:write",
    "Logs a workout done away from the app. Lands at once, attributed to this connection, with undo.",
    log.LogSessionInput,
    log.LogSessionOutput,
  ),
  write(
    "add_note",
    "notes:write",
    "A note the lifter sees in the app, on a session, exercise, day, program or the athlete.",
    log.AddNoteInput,
    log.AddNoteOutput,
  ),
  write(
    "save_report",
    "notes:write",
    "Saves a weekly or block report: your words, with Topset's figures for the period frozen beside them.",
    log.SaveReportInput,
    log.SaveReportOutput,
  ),
  write(
    "withdraw_proposal",
    "program:propose",
    "Pulls back this connection's own pending proposal.",
    program.WithdrawProposalInput,
    program.WithdrawProposalOutput,
  ),
  write(
    "revert_change",
    "original",
    "Undoes a change this connection made. For a program version, writes a new version with the earlier content.",
    log.RevertChangeInput,
    log.RevertChangeOutput,
  ),
];
