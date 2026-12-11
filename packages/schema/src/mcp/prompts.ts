// The five MCP prompts: one-click starting points a client shows as slash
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

export const WhyStuckArgs = {
  lift: z.string().min(1).max(80).describe('The lift that has stopped moving: "Bench Press" or "barbell-bench-press".'),
};

export const PROMPTS: readonly PromptContract[] = [
  {
    name: "build_program",
    title: "Build me a program",
    description: "Reads your profile and recent training, drafts a program, checks it, and sends it to the app.",
    args: BuildProgramArgs,
    scopes: ["training:read", "program:propose"],
  },
  {
    name: "weekly_check_in",
    title: "Weekly check-in",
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
    title: "Review my block",
    description: "The block that just ended, start to end: what worked and what to carry forward.",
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
];
