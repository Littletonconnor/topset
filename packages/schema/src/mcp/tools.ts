// The 18 MCP tools: name, scope, and the input and output each one promises.
// The server registers tools from this list, and `pnpm gen` writes their JSON
// Schemas, so the contract and the server cannot list different tools.
import type { z } from "zod";
import type { Scope } from "../audit.ts";
import * as history from "./readHistory.ts";
import * as plan from "./readPlan.ts";
import * as summary from "./readSummary.ts";
import * as training from "./readTraining.ts";
import * as log from "./writeLog.ts";
import * as program from "./writeProgram.ts";

export interface ToolContract {
  readonly name: string;
  /** Shown to people in the client's tool list. */
  readonly title: string;
  /** health:read also gates readiness fields inside other reads; revert_change takes the original write's scope. */
  readonly scope: Scope | "original";
  /** Reads carry readOnlyHint; writes carry destructiveHint false and idempotentHint true. */
  readonly readOnly: boolean;
  readonly description: string;
  readonly input: z.ZodType;
  readonly output: z.ZodType;
}

type ToolFields = Omit<ToolContract, "readOnly">;

/**
 * MCP tool annotations. Every tool works only on the lifter's Topset data
 * (closed world). Reads change nothing; writes are reviewed proposals or
 * undoable entries keyed by idempotency_key, so none is destructive and a
 * retry with the same key writes nothing new.
 */
export function annotationsOf(tool: ToolContract) {
  return tool.readOnly
    ? { title: tool.title, readOnlyHint: true, idempotentHint: true, openWorldHint: false }
    : { title: tool.title, readOnlyHint: false, destructiveHint: false, idempotentHint: true, openWorldHint: false };
}

const read = (tool: ToolFields & { readonly scope: Scope }): ToolContract => ({ ...tool, readOnly: true });
const write = (tool: ToolFields): ToolContract => ({ ...tool, readOnly: false });

export const TOOLS: readonly ToolContract[] = [
  read({
    name: "get_athlete",
    title: "Lifter profile",
    scope: "training:read",
    description:
      "Who the lifter is: goal, experience, schedule, injuries and limits to respect, the gym's bar, plates and equipment, and what this connection may do. Call it first in every conversation.",
    input: plan.GetAthleteInput,
    output: plan.GetAthleteOutput,
  }),
  read({
    name: "get_training_summary",
    title: "Training summary",
    scope: "training:read",
    description:
      'The check-in tool. One period against another: sessions and sets done vs planned, top sets, e1RM changes, PRs, hard sets per muscle group, stall and RPE-drift flags. Start here for "how is my training going".',
    input: summary.GetTrainingSummaryInput,
    output: summary.GetTrainingSummaryOutput,
  }),
  read({
    name: "get_sessions",
    title: "Workouts",
    scope: "training:read",
    description:
      'Logged workouts in a period, newest first, one line per exercise. Ask for detail "sets" to see every set, or filter to one exercise or muscle. Pages with next_cursor.',
    input: training.GetSessionsInput,
    output: training.GetSessionsOutput,
  }),
  read({
    name: "get_exercise_progress",
    title: "Exercise progress",
    scope: "training:read",
    description:
      'One exercise over time: best e1RM each week, its trend, rep maxes, all-time PRs, how RPE at familiar loads has moved, and stall flags. Use for "is my bench going up".',
    input: training.GetExerciseProgressInput,
    output: training.GetExerciseProgressOutput,
  }),
  read({
    name: "get_readiness",
    title: "Readiness",
    scope: "health:read",
    description:
      "Today's readiness band and score with each input (HRV, resting heart rate, sleep) against the lifter's 30-day baseline, plus recent days. Needs health:read.",
    input: plan.GetReadinessInput,
    output: plan.GetReadinessOutput,
  }),
  read({
    name: "get_program",
    title: "Current program",
    scope: "training:read",
    description:
      "The program: its days and slots with stable day_key and slot_key, each slot's next target and why, where the lifter is in the block, adherence, and recent proposals. Read it before proposing any change.",
    input: plan.GetProgramInput,
    output: plan.GetProgramOutput,
  }),
  read({
    name: "search_exercises",
    title: "Search exercises",
    scope: "training:read",
    description:
      "Finds exercise ids by name, alias, movement pattern, muscle or equipment, limited by default to what the lifter's gym can load. Use the ids it returns in every other tool.",
    input: plan.SearchExercisesInput,
    output: plan.SearchExercisesOutput,
  }),
  read({
    name: "list_changes",
    title: "Change log",
    scope: "training:read",
    description: "The change log, newest first. Rows with yours: true are the ones this connection may revert.",
    input: history.ListChangesInput,
    output: history.ListChangesOutput,
  }),
  read({
    name: "list_reports",
    title: "Progress reports",
    scope: "training:read",
    description: "Earlier progress reports, newest first. Ask for one by report_id to get its sections.",
    input: history.ListReportsInput,
    output: history.ListReportsOutput,
  }),
  read({
    name: "validate_program",
    title: "Check a program",
    scope: "program:propose",
    description:
      "Checks a program without saving it: errors, warnings, hard sets per muscle group, minutes per day, constraints.",
    input: program.ValidateProgramInput,
    output: program.ValidateProgramOutput,
  }),
  write({
    name: "propose_program",
    title: "Propose a program",
    scope: "program:propose",
    description: "A whole new program as a draft. The lifter accepts, edits or rejects it in the app.",
    input: program.ProposeProgramInput,
    output: program.ProposeProgramOutput,
  }),
  write({
    name: "propose_program_change",
    title: "Propose a program change",
    scope: "program:propose",
    description: "Edits to the current version, addressed by keys from get_program. Accepting writes the next version.",
    input: program.ProposeProgramChangeInput,
    output: program.ProposeProgramChangeOutput,
  }),
  write({
    name: "propose_session_adjustment",
    title: "Propose a session tweak",
    scope: "program:propose",
    description:
      "A one-off change to one planned session, today or later: lighter (scale_load and change_sets with no slot_key), a rest day (skip_day), moved to another date that week (move_day), or one exercise changed. Use it when the lifter says they slept badly, are sick, sore or short on time: one dated day, their words as the reason, never a program change. No new version; next targets are unaffected.",
    input: program.ProposeSessionAdjustmentInput,
    output: program.ProposeSessionAdjustmentOutput,
  }),
  write({
    name: "log_session",
    title: "Log a workout",
    scope: "log:write",
    description: "Logs a workout done away from the app. Lands at once, attributed to this connection, with undo.",
    input: log.LogSessionInput,
    output: log.LogSessionOutput,
  }),
  write({
    name: "add_note",
    title: "Add a note",
    scope: "notes:write",
    description: "A note the lifter sees in the app, on a session, exercise, day, program or the athlete.",
    input: log.AddNoteInput,
    output: log.AddNoteOutput,
  }),
  write({
    name: "save_report",
    title: "Save a progress report",
    scope: "notes:write",
    description:
      "Saves a weekly check-in or block review once its period has ended: your words and lift ids, with Topset's figures and charts for the period frozen beside them. Chats with MCP Apps draw the result as a report.",
    input: log.SaveReportInput,
    output: log.SaveReportOutput,
  }),
  write({
    name: "withdraw_proposal",
    title: "Withdraw a proposal",
    scope: "program:propose",
    description: "Pulls back this connection's own pending proposal.",
    input: program.WithdrawProposalInput,
    output: program.WithdrawProposalOutput,
  }),
  write({
    name: "revert_change",
    title: "Undo a change",
    scope: "original",
    description:
      "Undoes a change this connection made. For a program version, writes a new version with the earlier content.",
    input: log.RevertChangeInput,
    output: log.RevertChangeOutput,
  }),
];
