// propose_session_adjustment: a one-off tweak to one planned session, today or
// later. With auto-accept on for this connection it is accepted at once, and
// the lifter gets a notice instead of a card.
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { and, eq } from "drizzle-orm";
import type { z } from "zod";
import { proposals } from "../db/proposals.ts";
import type { Write } from "./writes.ts";
import { SYSTEM_ACTOR } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { shortDate } from "./display.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { getActiveProgram } from "./programs.ts";
import type { ActiveProgram } from "./programs.ts";
import { appLink, insertProposal } from "./proposals.ts";
import type { ProposalRow } from "./proposals.ts";
import { overrideFromAdjustment } from "./sessionOverrides.ts";
import { readContext } from "./readContext.ts";
import { adjustmentItems } from "./sessionAdjust.ts";
import { getSetup } from "./setup.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";
import { currentWeek } from "./proposeChange.ts";

type Input = z.infer<typeof ProposeSessionAdjustmentInput>;
type Output = z.input<typeof ProposeSessionAdjustmentOutput>;

const WEEKDAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"] as const;
const DAY_NAMES = { sun: "Sun", mon: "Mon", tue: "Tue", wed: "Wed", thu: "Thu", fri: "Fri", sat: "Sat" } as const;

export const weekdayOf = (date: string): (typeof WEEKDAYS)[number] =>
  WEEKDAYS[new Date(`${date}T12:00:00Z`).getUTCDay()] ?? "mon";

/** The instant a local date ends in a time zone: the next local midnight. */
export function endOfLocalDay(date: string, tz: string): Date {
  const guess = new Date(`${addDays(date, 1)}T00:00:00Z`);
  const local = new Date(guess.toLocaleString("en-US", { timeZone: tz }));
  const utc = new Date(guess.toLocaleString("en-US", { timeZone: "UTC" }));
  return new Date(guess.getTime() + (utc.getTime() - local.getTime()));
}

function dayFor(found: ActiveProgram, input: Input): ProgramDay | Failure {
  const days = found.version.days;
  const day =
    input.day_key === undefined
      ? days.find((d) => d.weekday === weekdayOf(input.date))
      : days.find((d) => d.day_key === input.day_key);
  if (day !== undefined) {
    return day;
  }
  const known = days.map((d) => `${d.day_key} (${d.weekday ?? "any day"})`).join(", ");
  const what =
    input.day_key === undefined ? `No day is planned on ${input.date}` : `No day ${input.day_key} in the program`;
  return failure("invalid_input", { message: `${what}.`, fix: `Pass day_key, one of: ${known}.` });
}

function dateProblem(found: ActiveProgram | null, input: Input, today: string): Failure | null {
  if (found === null) {
    return failure("not_found", {
      message: "There is no active program to adjust.",
      fix: "Propose a program first, or use add_note.",
    });
  }
  if (daysBetween(today, input.date) < 0) {
    return failure("invalid_input", {
      message: `${input.date} has passed.`,
      fix: "Adjust today's session or a later one.",
    });
  }
  const week = currentWeek(found, input.date);
  if (week !== null && week > found.version.weeks) {
    return failure("invalid_input", {
      message: `${input.date} is after the program ends.`,
      fix: "Pick a date inside the program.",
    });
  }
  return null;
}

function titleFor(day: ProgramDay, date: string, items: { from: string | null; to: string | null }[]): string {
  const first = items[0];
  const what =
    items.length === 1 && first !== undefined
      ? `${first.from ?? ""} → ${first.to ?? "skipped"}`
      : `${items.length} changes`;
  return `${day.name} on ${DAY_NAMES[weekdayOf(date)]} ${shortDate(date)}: ${what}`.slice(0, 80);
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
  const day = dayFor(found, input);
  if (isFailure(day)) {
    return day;
  }
  const items = adjustmentItems(day, input.changes, setup.gym);
  return isFailure(items) ? items : { found, context, day, items };
}

export async function proposeSessionAdjustment(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const planned = await planAdjustment(deps, caller, input);
  if (isFailure(planned)) {
    return planned;
  }
  const { found, context, day, items } = planned;
  const title = titleFor(day, input.date, items);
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
      const payload = { date: input.date, day_key: day.day_key, changes: input.changes };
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
      const name = context.athlete.display_name;
      return {
        status: autoAccept ? "accepted" : "pending",
        change_id: changeId,
        app_link: appLink(row.id),
        message: autoAccept
          ? `Applied to ${day.name} on ${shortDate(input.date)}; auto-accept is on. ${name} gets a notice and can undo it.`
          : `Sent to the app. If ${name} doesn't answer before ${day.name} on ${shortDate(input.date)}, it expires.`,
        warnings,
        proposal: { id: row.id, kind: "session_adjustment", title },
        diff,
        expires_at: expiresAt.toISOString(),
      };
    },
  });
}
