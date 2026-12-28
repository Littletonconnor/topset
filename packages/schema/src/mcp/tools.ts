// The 25 MCP tools: name, scope, and the input and output each one promises.
// The server registers tools from this list, and `pnpm gen` writes their JSON
// Schemas, so the contract and the server cannot list different tools.
import { BODY_TOOLS } from "./bodyTools.ts";
import * as feedback from "./readFeedback.ts";
import * as history from "./readHistory.ts";
import { HOME_TOOLS } from "./homeTools.ts";
import * as plan from "./readPlan.ts";
import * as search from "./searchExercises.ts";
import * as summary from "./readSummary.ts";
import * as training from "./readTraining.ts";
import * as log from "./writeLog.ts";
import * as program from "./writeProgram.ts";
import { developerRead, read, write, replacingWrite } from "./toolContract.ts";
import type { ToolContract } from "./toolContract.ts";

export const TOOLS: readonly ToolContract[] = [
  read({
    name: "get_athlete",
    title: "Lifter profile",
    scope: "training:read",
    description:
      "Who the lifter is: goal, experience, schedule, injuries and limits to respect, the gym's bar, plates and equipment, and what this connection may do. Useful before planning or changing training, since it names the limits to respect.",
    input: plan.GetAthleteInput,
    output: plan.GetAthleteOutput,
  }),
  read({
    name: "get_training_summary",
    title: "Training summary",
    scope: "training:read",
    description:
      'How training is going. One period against another: sessions and sets done vs planned, top sets, e1RM changes, PRs, hard sets per muscle group, stall and RPE-drift flags, and whether a deload is due. Start here for "how is my training going"; mid-week, ask for last_week too, since this_week counts only what is logged so far.',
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
  ...BODY_TOOLS,
  read({
    name: "get_program",
    title: "Current program",
    scope: "training:read",
    description:
      "The program: its days and slots with stable day_key and slot_key, each slot's next target and why, which week the lifter is in, adherence, recent proposals, and the programs run before it. A change to the program is addressed by the keys and version it returns.",
    input: plan.GetProgramInput,
    output: plan.GetProgramOutput,
  }),
  read({
    name: "search_exercises",
    title: "Search exercises",
    scope: "training:read",
    description:
      "Finds exercise ids by name, alias, movement pattern, muscle or equipment, limited by default to the exercises the lifter keeps in their gym; or looks up every lift of a program at once with names. Its ids are the ones the program and log tools take.",
    input: search.SearchExercisesInput,
    output: search.SearchExercisesOutput,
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
  replacingWrite({
    name: "propose_program",
    title: "Propose a program",
    scope: "program:propose",
    description:
      "A whole new program as a draft. The lifter accepts, edits or rejects it in the app; accepting starts it on start_on and ends the program they run now. A program whose lifts or days change part of the way carries every phase in later_phases: accepted once, each starts when the one before it ends. validate_program checks the same draft without saving it. One pending proposal per connection: a new one replaces your earlier pending one.",
    input: program.ProposeProgramInput,
    output: program.ProposeProgramOutput,
  }),
  replacingWrite({
    name: "propose_program_change",
    title: "Propose a program change",
    scope: "program:propose",
    description:
      "Edits to the active program, addressed by the keys and version get_program returns. Accepting writes the next version from effective_from_week. Put every edit for one request in one call: a new proposal replaces your earlier pending one. Warnings list only what the change makes new or worse.",
    input: program.ProposeProgramChangeInput,
    output: program.ProposeProgramChangeOutput,
  }),
  replacingWrite({
    name: "propose_session_adjustment",
    title: "Propose a session tweak",
    scope: "program:propose",
    description:
      "A one-off change to one planned session, today or later: lighter (scale_load and change_sets with no slot_key), a rest day (skip_day), moved to another date that week (move_day), one exercise changed, or a lift from a missed day joining it (add_from_day). Use it when the lifter says they slept badly, are sick, sore or short on time: one dated day, their words as the reason, never a program change. No new version; next targets are unaffected.",
    input: program.ProposeSessionAdjustmentInput,
    output: program.ProposeSessionAdjustmentOutput,
  }),
  write({
    name: "log_session",
    title: "Log a workout",
    scope: "log:write",
    description:
      "Logs a workout done away from the app, such as at a hotel or a friend's gym. Lands at once, attributed to this connection, with undo. Loads go in pounds; cardio takes time, distance, heart rate and effort. It can't change sets the lifter logged in the app.",
    input: log.LogSessionInput,
    output: log.LogSessionOutput,
  }),
  write({
    name: "add_note",
    title: "Add a note",
    scope: "notes:write",
    description:
      "A note the lifter sees in the app, on a session, exercise, day, program or the athlete. Use it for what they tell you that should outlast the chat, such as a joint that felt off. Pin exercise notes they need every time.",
    input: log.AddNoteInput,
    output: log.AddNoteOutput,
  }),
  replacingWrite({
    name: "save_report",
    title: "Save a progress report",
    scope: "notes:write",
    description:
      "Saves the recap of a week or a program once its period has ended: your words and lift ids, with Topset's figures and charts for the period frozen beside them.",
    input: log.SaveReportInput,
    output: log.SaveReportOutput,
  }),
  write({
    name: "add_exercise",
    title: "Add an exercise",
    scope: "program:propose",
    description:
      "Adds a lift the catalog doesn't have to the lifter's own exercises, at once, so a program can name its id. 1,807 lifts are already in the catalog under many names, which search_exercises finds. It shows in the app's exercise list on the next sync.",
    input: program.AddExerciseInput,
    output: program.AddExerciseOutput,
  }),
  replacingWrite({
    name: "withdraw_proposal",
    title: "Withdraw a proposal",
    scope: "program:propose",
    description: "Pulls back this connection's own pending proposal.",
    input: program.WithdrawProposalInput,
    output: program.WithdrawProposalOutput,
  }),
  replacingWrite({
    name: "revert_change",
    title: "Undo a change",
    scope: "original",
    description:
      "Undoes a change this connection made. For a program version, writes a new version with the earlier content.",
    input: log.RevertChangeInput,
    output: log.RevertChangeOutput,
  }),
  ...HOME_TOOLS,
  developerRead({
    name: "list_feedback",
    title: "Lifter feedback",
    scope: "training:read",
    description:
      "Developer only. Feedback lifters sent from Settings › Send feedback, newest first, with app version, device and screen. Pass since to see only what arrived after your last look. Pages with next_cursor.",
    input: feedback.ListFeedbackInput,
    output: feedback.ListFeedbackOutput,
  }),
];
