// Untimed setup for sweep cases that need a fresh row on every call, such as a
// pending draft to accept. Each row comes from a new AI connection, so the
// per-connection write limits never stop the sweep.
import { randomBytes } from "node:crypto";
import { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import { AddNoteInput } from "@topset/schema/mcp/writeLog.ts";
import { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import { addAiNote } from "../src/services/addNote.ts";
import { isFailure } from "../src/services/failures.ts";
import { proposeSessionAdjustment } from "../src/services/proposeAdjustment.ts";
import { connectAi } from "./aiConnection.ts";
import { SEED_NOW } from "./database.ts";
import type { SweepContext } from "./sweepCases.ts";

const write = () => ({ reason: "Sweep: every endpoint answers", idempotency_key: randomBytes(8).toString("hex") });

/**
 * A pending session adjustment for the seed's planned day, drafted by a new connection. It is drafted on that day
 * however far the sweep has moved its clock, because a day that has passed can't be adjusted.
 */
export async function pendingAdjustment(ctx: SweepContext): Promise<ProposalID> {
  const caller = await connectAi(ctx.deps, ctx.athleteId);
  const input = ProposeSessionAdjustmentInput.parse({
    date: "2026-12-15",
    changes: [{ op: "scale_load", pct: -10 }],
    ...write(),
  });
  const out = await proposeSessionAdjustment({ ...ctx.deps, now: () => SEED_NOW }, caller, input);
  if (isFailure(out)) {
    throw new Error(`Sweep setup could not draft an adjustment: ${out.error.message}`);
  }
  return ProposalID.parse(out.proposal.id);
}

/** An undoable change: a note a new connection just added. */
export async function aiNoteChange(ctx: SweepContext): Promise<ChangeID> {
  const caller = await connectAi(ctx.deps, ctx.athleteId);
  const input = AddNoteInput.parse({
    target: { type: "exercise", id: "back-squat" },
    kind: "note",
    body: "Brace before the descent.",
    ...write(),
  });
  const out = await addAiNote(ctx.deps, caller, input);
  if (isFailure(out) || out.change_id === null) {
    throw new Error("Sweep setup could not add a note to undo");
  }
  return ChangeID.parse(out.change_id);
}
