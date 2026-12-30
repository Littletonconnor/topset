// propose_session_adjustment: a one-off tweak to one planned session, today or
// later. With auto-accept on for this connection it is accepted at once, and
// the lifter gets a notice instead of a card.
import type { DiffItem } from "@topset/schema/audit.ts";
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import type { AdjustOp } from "@topset/schema/changes.ts";
import { addDays } from "@topset/training/weeks.ts";
import { and, eq } from "drizzle-orm";
import type { z } from "zod";
import { proposals } from "../db/proposals.ts";
import type { Write } from "./writes.ts";
import { SYSTEM_ACTOR } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { shortDate } from "./display.ts";
import { dateProblem, dayFor } from "./adjustmentChecks.ts";
import { dayDate } from "./programAdjustments.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { getActiveProgram } from "./programs.ts";
import { writtenDay } from "./programWeeks.ts";
import { blockWeek } from "@topset/training/periods.ts";
import { blockOf } from "./periods.ts";
import { appLink, insertProposal } from "./proposals.ts";
import type { ProposalRow } from "./proposals.ts";
import { overrideFromAdjustment } from "./sessionOverrides.ts";
import { readContext } from "./readContext.ts";
import { adjustmentItems, snappedOps } from "./sessionAdjust.ts";
import { liftGym } from "./liftGym.ts";
import { plannedLoads } from "./plannedLoads.ts";
import { getSetup } from "./setup.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";
import { lifterName } from "./athletes.ts";

type Input = z.infer<typeof ProposeSessionAdjustmentInput>;
type Output = z.input<typeof ProposeSessionAdjustmentOutput>;
type DiffLine = Pick<z.infer<typeof DiffItem>, "kind" | "slot_key" | "from" | "to">;

/** The instant a local date ends in a time zone: the next local midnight. */
export function endOfLocalDay(date: string, tz: string): Date {
  const guess = new Date(`${addDays(date, 1)}T00:00:00Z`);
  const local = new Date(guess.toLocaleString("en-US", { timeZone: tz }));
  const utc = new Date(guess.toLocaleString("en-US", { timeZone: "UTC" }));
  return new Date(guess.getTime() + (utc.getTime() - local.getTime()));
}

/** "185 lb → 165 lb", "add Barbell Bench Press, 2 sets". */
function oneLine({ kind, from, to }: DiffLine): string {
  return kind === "added" ? `add ${to ?? "a lift"}` : `${from ?? ""} → ${to ?? "skipped"}`;
}

/** "rest day", "185 lb → 165 lb", "lighter weights", "3 changes": one per change asked for. */
function headOf(items: readonly DiffLine[], ops: readonly AdjustOp[]): string {
  const first = items[0];
  if (first?.kind === "skipped" && first.slot_key === null) {
    return "rest day";
  }
  if (first !== undefined && items.length === 1) {
    return oneLine(first);
  }
  return scaledHead(ops) ?? `${ops.length} changes`;
}

/** "lighter weights" when the one change scales every load on the day. */
function scaledHead(ops: readonly AdjustOp[]): string | null {
  const op = ops[0];
  if (ops.length !== 1 || op?.op !== "scale_load") {
    return null;
  }
  return op.pct > 0 ? "heavier weights" : "lighter weights";
}

function titleFor(
  day: ProgramDay,
  date: string,
  diff: { items: readonly DiffLine[]; ops: readonly AdjustOp[] },
): string {
  const what = headOf(diff.items, diff.ops);
  return `${day.name} on ${dayDate(date)}: ${what}`.slice(0, 80);
}

/** Auto-accept: Topset accepts the draft for the lifter, who can still undo it. */
/** Auto-accept: the draft is accepted as it lands, and becomes that week's override. */
async function acceptAtOnce(write: Write, draft: { row: ProposalRow; title: string; reason: string }) {
  const { tx, caller, now } = write;
  const overrideId = await overrideFromAdjustment(write, draft.row, undefined);
  await tx
    .update(proposals)
    .set({ status: "accepted", decidedAt: now, decidedBy: SYSTEM_ACTOR, updatedAt: now })
    .where(and(eq(proposals.athleteId, caller.athleteId), eq(proposals.id, draft.row.id)));
  await recordChange(
    { tx, caller: { ...caller, actor: SYSTEM_ACTOR }, now },
    {
      action: "proposal.decided",
      entity: { type: "proposal", id: draft.row.id },
      summary: `Auto-accepted: ${draft.title}`,
      reason: draft.reason,
      before: { status: "pending" },
      after: { status: "accepted", override_id: overrideId },
      undoable: true,
    },
  );
}

/** Checks the adjustment against the active program and the day: what it changes, or why it can't. */
async function planAdjustment(deps: Deps, caller: Caller, input: Input) {
  const lint = lintFields({ reason: input.reason });
  if (lint !== null) {
    return lint;
  }
  const [found, context, setup] = await Promise.all([
    getActiveProgram(deps, caller),
    readContext(deps, caller),
    getSetup(deps, caller),
  ]);
  const problem = dateProblem(found, input, context.today);
  if (problem !== null || found === null) {
    return problem ?? failure("not_found", { message: "No program.", fix: "Call get_program." });
  }
  const planned = dayFor(found, input);
  if (isFailure(planned)) {
    return planned;
  }
  const day = writtenDay(planned, blockWeek(blockOf(found), input.date));
  const plan = { found, day, date: input.date, athlete: context.athlete, today: context.today, setup };
  // Only a load op reads the planned loads, which cost a history read.
  const needsLoads = input.changes.some((op) => op.op === "scale_load" || op.op === "set_load");
  const read = needsLoads ? await plannedLoads(deps, caller, plan) : null;
  const loads = read?.loads ?? new Map<string, number>();
  const gymOf = (id: string) => liftGym(id, setup.gym, read?.lifts);
  const changes = snappedOps(day, input.changes, gymOf);
  const items = adjustmentItems(day, changes, { gymOf, date: input.date, loads, days: found.version.days });
  return isFailure(items) ? items : { found, context, day, items, changes };
}

export async function proposeSessionAdjustment(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const planned = await planAdjustment(deps, caller, input);
  if (isFailure(planned)) {
    return planned;
  }
  const { found, context, day, items, changes } = planned;
  const title = titleFor(day, input.date, { items, ops: changes });
  const diff = { from_version: null, to_version: null, effective_from_week: null, items, unchanged: null };
  const expiresAt = endOfLocalDay(input.date, context.athlete.tz);
  const autoAccept = caller.connection?.autoAccept === "session_adjustments";
  return guardedWrite(deps, caller, {
    output: ProposeSessionAdjustmentOutput,
    tool: "propose_session_adjustment",
    idempotencyKey: input.idempotency_key,
    input,
    proposal: true,
    run: async (write): Promise<Output | Failure> => {
      const payload = { date: input.date, day_key: day.day_key, changes };
      const draft = {
        kind: "session_adjustment" as const,
        subject: input.date,
        programId: found.program.id,
        baseVersionId: found.version.id,
        title,
        reason: input.reason,
        payload,
        diff,
        warnings: [],
        expiresAt,
        idempotencyKey: input.idempotency_key,
      };
      const { row, changeId, warnings } = await insertProposal(write, draft);
      if (autoAccept) {
        await acceptAtOnce(write, { row, title, reason: input.reason });
      }
      const name = lifterName(context.athlete);
      return {
        status: autoAccept ? "accepted" : "pending",
        change_id: changeId,
        app_link: appLink(row.id),
        message: autoAccept
          ? `Applied to ${day.name} on ${shortDate(input.date)}; auto-accept is on. ${lifterName(context.athlete, true)} gets a notice and can undo it.`
          : `Sent to the app. If ${name} doesn't answer before ${day.name} on ${shortDate(input.date)}, it expires.`,
        warnings,
        proposal: { id: row.id, kind: "session_adjustment", title },
        diff,
        expires_at: expiresAt.toISOString(),
      };
    },
  });
}
