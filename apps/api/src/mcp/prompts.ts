// The ten prompts, as the lifter starts them from Claude's or ChatGPT's
// prompt menu. Each is one user message that names the tools to read, in
// order, and the shape of the answer. A prompt is listed only when the
// connection has the scopes its tools need, and its words adapt to the
// scopes that are optional (saving a report, reading recovery).
import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { completable } from "@modelcontextprotocol/sdk/server/completable.js";
import type { GetPromptResult } from "@modelcontextprotocol/sdk/types.js";
import { BringInProgramArgs, BuildProgramArgs, EditArgs, PROMPTS, WhyStuckArgs } from "@topset/schema/mcp/prompts.ts";
import type { PromptContract } from "@topset/schema/mcp/prompts.ts";
import { hasScope } from "../services/caller.ts";
import type { Caller } from "../services/caller.ts";
import type { MuscleGroup } from "@topset/schema/vocab.ts";
import { formatRange, GROUP_TARGETS } from "@topset/training/periodVolume.ts";
import { exerciseById, searchCatalog } from "../services/catalog.ts";
import { adjustToday, changeExercise, changeProgram } from "./editPrompts.ts";
import { bringInProgram } from "./bringInProgram.ts";
import { homeCheck } from "./homeCheck.ts";
import type { EditPromptArgs } from "./editPrompts.ts";

const SUGGESTIONS = 10;

function message(text: string, description: string): GetPromptResult {
  return { description, messages: [{ role: "user", content: { type: "text", text } }] };
}

const band = (group: MuscleGroup): string => formatRange(GROUP_TARGETS[group]);

/** The weekly ranges a new program reaches, from the bands validate_program checks. */
function weeklyRanges(): string {
  return `- Chest, back, quads and hamstrings ${band("chest")} each.
- Shoulders ${band("shoulders")}: side and rear delts 8 or more each, from raises and rear-delt work, not more pressing.
- Arms ${band("arms")}: biceps and triceps 8 or more each.
- Calves ${band("calves")}. Glutes and core need no direct work.`;
}

function buildProgram(focus: string | undefined): string {
  const aim = focus === undefined || focus.trim() === "" ? "" : ` for this: ${focus.trim()}`;
  return `Build me a training program${aim}.

1. Read get_athlete and respect every constraint, injury and piece of equipment it lists. Fit my schedule's days and session_minutes, and my goal and experience. If my goal or schedule isn't clear from it, ask me before drafting.
2. Read get_program and get_training_summary for last_28_days, so the plan starts from where I am, and topset://methodology for the rules.
3. Pick exercises with search_exercises and use their ids.
4. Reach every weekly range, in hard sets with a helper set counting half:
${weeklyRanges()}
   Start each muscle near 8 sets if I'm new, 10 intermediate, 12 advanced; never over 20, at most 10 for one muscle in a session, each muscle on 2 days or more.
5. Draft the program, check it with validate_program, and fix what it flags until it's valid.
6. Send it with propose_program and a reason I'll read on my phone.

Then explain it in a few lines: the split, how each main lift progresses, and where hard sets per muscle group sit against their ranges. Tell me to review it in the Topset app; nothing changes until I accept it.`;
}

function weeklyCheckIn(caller: Caller): string {
  const save = hasScope(caller, "notes:write")
    ? 'Then call save_report with kind "weekly" and period "last_week": a headline, 1–3 lifts that mattered, volume, recovery, and next. Attach a proposal you made with proposal_id.'
    : "This connection can't save reports, so write the report in the chat only.";
  const propose = hasScope(caller, "program:propose")
    ? "Propose at most 2 changes, with propose_program_change or propose_session_adjustment."
    : "Suggest at most 2 changes; this connection can't propose them, so I'll make them in the app.";
  return `How did last week go?

Read get_athlete, then get_training_summary for last_week with series: true, then anything it flags. ${propose}

${save}

Your reply in the chat follows the same order: headline, lifts, volume, recovery, next. Lead with the numbers, quote them as the tools give them, and end with what happens next.`;
}

function debrief(caller: Caller): string {
  const save = hasScope(caller, "notes:write")
    ? ' Then ask whether to save it. If I say yes, save it with add_note, kind "debrief", on that session.'
    : "";
  return `Debrief my last session.

Read get_sessions with limit 1 and detail "sets". If its main lift needs context, read get_exercise_progress for it.

Write a short coach's note, 5 lines at most: what stood out, with the numbers the tools return, and what happens next time.${save}`;
}

function reviewBlock(caller: Caller): string {
  const next = hasScope(caller, "program:propose")
    ? " If running it again or a new program would help, draft it, check it with validate_program, and propose it with propose_program."
    : "";
  const save = hasScope(caller, "notes:write")
    ? 'Then call save_report with kind "block" and period "last_block", with up to 6 lifts and at most 3 carry_forward lines. Attach the proposal with proposal_id.'
    : "This connection can't save reports, so write the review in the chat only.";
  return `Look back on the program that just ended.

Read get_athlete, get_training_summary for last_block with series: true, and list_reports for the weekly recaps written during it. Say what worked, what didn't, and at most 3 things to carry forward.${next}

${save}

Your reply in the chat follows the report's order: headline, lifts, volume, recovery, carry forward, next.`;
}

/** "Bench Press (barbell-bench-press)" for an id or a name the catalog knows; the words as typed otherwise. */
function liftNamed(lift: string): string {
  const row = exerciseById(lift.trim()) ?? searchCatalog({ query: lift })[0];
  return row === undefined ? `"${lift.trim()}"` : `${row.name} (${row.id})`;
}

function whyStuck(caller: Caller, lift: string): string {
  const recovery = hasScope(caller, "health:read") ? ", and get_readiness for the last 28 days" : "";
  const change = hasScope(caller, "program:propose") ? " If I want it, propose it with propose_program_change." : "";
  return `Why am I stuck on ${liftNamed(lift)}?

If that isn't a catalog id, find the lift with search_exercises. Read get_exercise_progress for it over 12 weeks, get_training_summary for last_28_days with volume_by "muscle"${recovery}.

Name the likely causes the data supports, most likely first, with the numbers behind each, and say which ones the data can't rule out. Fewer than 3 sessions is not a trend. Then suggest one change.${change}`;
}

function contractOf(name: string): PromptContract {
  const found = PROMPTS.find((prompt) => prompt.name === name);
  if (found === undefined) {
    throw new Error(`No prompt named ${name} in @topset/schema`);
  }
  return found;
}

/** Lift names for the why_stuck argument, as the lifter types. */
function completeLift(value: string | undefined): string[] {
  return value === undefined || value.trim() === ""
    ? []
    : searchCatalog({ query: value })
        .slice(0, SUGGESTIONS)
        .map((row) => row.name);
}

/** Marked once: completable() tags the schema itself, and the server is built per request. */
const WHY_STUCK_ARGS = { lift: completable(WhyStuckArgs.lift, completeLift) };

/** In contract order, so prompts/list matches the menu on the canvas. */
export function registerPrompts(server: McpServer, caller: Caller): void {
  const listed = (name: string) => {
    const contract = contractOf(name);
    const shown = contract.scopes.every((scope) => hasScope(caller, scope));
    return { shown, config: { title: contract.title, description: contract.description } };
  };
  const register = (name: string, text: () => string) => {
    const { shown, config } = listed(name);
    if (shown) {
      server.registerPrompt(name, config, () => message(text(), config.description));
    }
  };
  const build = listed("build_program");
  if (build.shown) {
    server.registerPrompt("build_program", { ...build.config, argsSchema: BuildProgramArgs }, ({ focus }) =>
      message(buildProgram(focus), build.config.description),
    );
  }
  const bring = listed("bring_in_program");
  if (bring.shown) {
    server.registerPrompt("bring_in_program", { ...bring.config, argsSchema: BringInProgramArgs }, ({ program }) =>
      message(bringInProgram(program), bring.config.description),
    );
  }
  register("weekly_check_in", () => weeklyCheckIn(caller));
  register("debrief", () => debrief(caller));
  register("review_block", () => reviewBlock(caller));
  const stuck = listed("why_stuck");
  if (stuck.shown) {
    server.registerPrompt("why_stuck", { ...stuck.config, argsSchema: WHY_STUCK_ARGS }, ({ lift }) =>
      message(whyStuck(caller, lift), stuck.config.description),
    );
  }
  registerEditPrompts(server, caller, listed);
  register("home_check", () => homeCheck(caller));
}

type Listed = (name: string) => { shown: boolean; config: { title: string; description: string } };

/** The three scope prompts, after the rest, each with the same arguments. */
function registerEditPrompts(server: McpServer, caller: Caller, listed: Listed): void {
  const edits: readonly [string, (caller: Caller, args: EditPromptArgs) => string][] = [
    ["adjust_today", adjustToday],
    ["change_exercise", changeExercise],
    ["change_program", changeProgram],
  ];
  for (const [name, text] of edits) {
    const { shown, config } = listed(name);
    if (shown) {
      server.registerPrompt(name, { ...config, argsSchema: EditArgs }, (args) =>
        message(text(caller, args), config.description),
      );
    }
  }
}
