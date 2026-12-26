// The ten MCP prompts: one-click starting points a client shows as slash
// commands or a menu. Each names its arguments here; the server writes the
// message text. Prompt arguments are strings in MCP, so every one is a string.
import { z } from "zod";
import type { Scope } from "../audit.ts";

export interface PromptContract {
  readonly name: string;
  /** Shown to people in the client's prompt menu. */
  readonly title: string;
  readonly description: string;
  /** Raw shape: MCP lists each key as one argument. */
  readonly args: Readonly<Record<string, z.ZodType<string | undefined>>>;
  /** Left out of prompts/list without these, like the tools they lead to. */
  readonly scopes: readonly Scope[];
}

export const BuildProgramArgs = {
  focus: z
    .string()
    .max(280)
    .optional()
    .describe('What the program is for, in your words: "bigger bench, 4 days a week".'),
};

export const BringInProgramArgs = {
  program: z
    .string()
    .max(12_000)
    .optional()
    .describe("The program, pasted as your coach wrote it. Leave it out to attach a photo or file instead."),
};

export const WhyStuckArgs = {
  lift: z.string().min(1).max(80).describe('The lift that has stopped moving: "Bench Press" or "barbell-bench-press".'),
};

/**
 * The scope prompts all take the same arguments, so the app's "Ask your AI"
 * link and the chat's prompt menu name a change the same way. Every one is
 * optional: from the menu the lifter types only `note`.
 */
export const EditArgs = {
  note: z.string().max(280).optional().describe('What happened, in your words: "zero sleep, keep it light".'),
  date: z.string().max(10).optional().describe("The day to change, 2026-12-15. Leave out for today."),
  program_id: z.string().max(40).optional().describe("The program, prg_…. Leave out for the active program."),
  day_key: z.string().max(40).optional().describe("The program day, as get_program names it: lower-a."),
  exercise_id: z.string().max(80).optional().describe("The exercise, as the catalog names it: back-squat."),
};

const EDIT_SCOPES: readonly Scope[] = ["training:read", "program:propose"];

export const PROMPTS: readonly PromptContract[] = [
  {
    name: "build_program",
    title: "Build me a program",
    description: "Reads your profile and recent training, drafts a program, checks it, and sends it to the app.",
    args: BuildProgramArgs,
    scopes: ["training:read", "program:propose"],
  },
  {
    name: "bring_in_program",
    title: "Bring in a coach's program",
    description:
      "Paste a program or attach a photo of one. It goes to the app as your coach wrote it, for you to review.",
    args: BringInProgramArgs,
    scopes: ["training:read", "program:propose"],
  },
  {
    name: "weekly_check_in",
    title: "How last week went",
    description:
      "Last week against the plan: lifts, hard sets, recovery, at most 2 proposed changes, saved as a report.",
    args: {},
    scopes: ["training:read"],
  },
  {
    name: "debrief",
    title: "Debrief my last session",
    description: "A short coach's note on your last workout and what happens next time.",
    args: {},
    scopes: ["training:read"],
  },
  {
    name: "review_block",
    title: "How my program went",
    description: "The program that just ended, start to end: what worked and what to carry forward.",
    args: {},
    scopes: ["training:read"],
  },
  {
    name: "why_stuck",
    title: "Why am I stuck on…",
    description: "Likely causes from your data for a lift that has stopped moving, and one change to try.",
    args: WhyStuckArgs,
    scopes: ["training:read"],
  },
  {
    name: "adjust_today",
    title: "Adjust today",
    description: "One day only: lighter, a rest day, or moved to another day that week. The program stays as it is.",
    args: EditArgs,
    scopes: EDIT_SCOPES,
  },
  {
    name: "change_exercise",
    title: "Change this exercise",
    description: "One exercise on one day: its load, sets, a swap, or skip it. The program stays as it is.",
    args: EditArgs,
    scopes: EDIT_SCOPES,
  },
  {
    name: "change_program",
    title: "Change my program",
    description: "A change from next week on, as a new version of the program you review in the app.",
    args: EditArgs,
    scopes: EDIT_SCOPES,
  },
  {
    name: "home_check",
    title: "Topset home check",
    description:
      "One run of the daily check your AI app schedules: asks Topset what is due on Home, posts at most what is due, and ends at once when nothing is.",
    args: {},
    scopes: ["training:read"],
  },
];
