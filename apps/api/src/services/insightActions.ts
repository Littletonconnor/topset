// An insight's one action row. The AI names what the tap opens; Topset
// checks it and writes the label, so every card's button reads the same way:
// "Review change", "Open Squat", "Ask Claude why".
import { and, eq } from "drizzle-orm";
import type { InsightTemplate } from "@topset/schema/insight.ts";
import type { InsightAction, InsightActionInput } from "@topset/schema/insightParts.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { writer } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

const LABEL_MAX = 32;

function clip(text: string): string {
  return text.length <= LABEL_MAX ? text : `${text.slice(0, LABEL_MAX - 1)}…`;
}

const blank = { aside: null, proposal_id: null, exercise_id: null, report_id: null, goal: null };

interface Ask {
  readonly deps: Deps;
  readonly caller: Caller;
  readonly input: InsightActionInput;
  readonly template: InsightTemplate;
}

async function proposalAction({ deps, caller, input, template }: Ask): Promise<InsightAction | Failure> {
  if (input.proposal_id === undefined) {
    return failure("invalid_input", {
      message: "review_proposal needs proposal_id.",
      fix: "Send the id propose_* returned.",
    });
  }
  const [row] = await deps.db
    .select({ connectionId: proposals.connectionId, status: proposals.status })
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.id, input.proposal_id)));
  if (row === undefined) {
    return failure("not_found", {
      message: `No proposal ${input.proposal_id}.`,
      fix: "Send the id propose_* returned.",
    });
  }
  if (row.connectionId !== writer(caller)) {
    return failure("not_owner", { message: "That proposal is another AI's.", fix: "Link only your own proposal." });
  }
  if (row.status === "pending") {
    return {
      ...blank,
      kind: "review_proposal",
      label: "Review change",
      aside: "Waiting for you",
      proposal_id: input.proposal_id,
    };
  }
  if (template === "experiment" && row.status === "accepted") {
    return { ...blank, kind: "review_proposal", label: "Keep or undo", proposal_id: input.proposal_id };
  }
  return failure("not_allowed", {
    message: `That proposal is ${row.status}.`,
    fix: "Link a pending proposal, or an accepted one from an experiment.",
  });
}

function exerciseAction({ input }: Ask): InsightAction | Failure {
  const exercise = input.exercise_id === undefined ? undefined : exerciseById(input.exercise_id);
  if (exercise === undefined) {
    return failure("unknown_exercise", {
      message: "open_exercise needs a known exercise_id.",
      fix: "Use an id from search_exercises.",
    });
  }
  return { ...blank, kind: "open_exercise", label: clip(`Open ${exercise.name}`), exercise_id: exercise.id };
}

function goalAction({ input }: Ask): InsightAction | Failure {
  if (input.goal === undefined) {
    return failure("invalid_input", {
      message: "track_goal needs goal.",
      fix: "Send the target the lifter can track.",
    });
  }
  return { ...blank, kind: "track_goal", label: "Track this goal", goal: input.goal };
}

function reportAction({ input }: Ask): InsightAction | Failure {
  if (input.report_id === undefined) {
    return failure("invalid_input", {
      message: "read_report needs report_id.",
      fix: "Send the id save_report returned.",
    });
  }
  return { ...blank, kind: "read_report", label: "Read check-in", report_id: input.report_id };
}

function askAction({ caller, template }: Ask): InsightAction {
  const why = template === "attention" ? " why" : "";
  return { ...blank, kind: "ask_ai", label: clip(`Ask ${caller.actor.name}${why}`) };
}

const BUILDERS: Readonly<
  Record<InsightActionInput["kind"], (ask: Ask) => Promise<InsightAction | Failure> | InsightAction | Failure>
> = {
  review_proposal: proposalAction,
  open_exercise: exerciseAction,
  track_goal: goalAction,
  read_report: reportAction,
  open_history: () => ({ ...blank, kind: "open_history", label: "See the sessions" }),
  ask_ai: askAction,
};

/** The stored action for what the AI asked, or why it can't be. A Recommendation must review a pending proposal. */
export async function resolveAction(
  deps: Deps,
  caller: Caller,
  request: { readonly input: InsightActionInput | undefined; readonly template: InsightTemplate },
): Promise<InsightAction | Failure | null> {
  const { input, template } = request;
  if (template === "question") {
    return null;
  }
  if (template === "recommendation" && input?.kind !== "review_proposal") {
    return failure("invalid_input", {
      message: "A recommendation needs your pending proposal.",
      fix: 'Propose the change first, then send action {kind: "review_proposal", proposal_id}.',
    });
  }
  const ask: Ask = { deps, caller, input: input ?? { kind: "ask_ai" }, template };
  return BUILDERS[ask.input.kind](ask);
}
