// Feedback from lifters. The lifter stores a message from Settings › Send
// feedback; only Topset's developer lists them, from every lifter, through
// list_feedback. The one read that crosses lifters, so it checks the caller
// is the developer itself as well as calls.ts hiding the tool.
import { and, count, desc, eq, gte, gt, lt, or } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { FeedbackSpec } from "@topset/schema/feedback.ts";
import { FeedbackID } from "@topset/schema/ids.ts";
import type { ListFeedbackInput, ListFeedbackOutput } from "@topset/schema/mcp/readFeedback.ts";
import type { z } from "zod";
import { feedback } from "../db/feedback.ts";
import type { Caller, Deps } from "./caller.ts";
import { decodeCursor, encodeCursor } from "./cursors.ts";
import type { Position } from "./cursors.ts";
import { plural } from "./display.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { envelope, readContext } from "./readContext.ts";
import { writeMeta } from "./rows.ts";

/** Enough for a lifter with a lot to say; a stuck retry loop stops here. */
export const FEEDBACK_PER_DAY = 20;

const DAY_MS = 24 * 60 * 60_000;

type Row = typeof feedback.$inferSelect;
type Output = z.input<typeof ListFeedbackOutput>;

/**
 * Stores one message as the caller's. Sending the same id again stores
 * nothing new, so the outbox can resend after a lost reply.
 */
export async function saveFeedback(deps: Deps, caller: Caller, spec: FeedbackSpec): Promise<Failure | null> {
  const now = deps.now();
  // A resend of a stored message answers as the first send did, even at the day's limit.
  const [stored] = await deps.db
    .select({ id: feedback.id })
    .from(feedback)
    .where(and(eq(feedback.athleteId, caller.athleteId), eq(feedback.id, spec.id)))
    .limit(1);
  if (stored !== undefined) {
    return null;
  }
  const [today] = await deps.db
    .select({ n: count() })
    .from(feedback)
    .where(and(eq(feedback.athleteId, caller.athleteId), gte(feedback.createdAt, new Date(now.getTime() - DAY_MS))));
  if ((today?.n ?? 0) >= FEEDBACK_PER_DAY) {
    return failure("rate_limited", {
      message: `That's ${FEEDBACK_PER_DAY} messages today, the most Topset takes in a day.`,
      fix: "Send it again tomorrow.",
    });
  }
  await deps.db
    .insert(feedback)
    .values({
      id: spec.id,
      ...writeMeta(caller, now),
      body: spec.body,
      appVersion: spec.app_version,
      device: spec.device,
      screen: spec.screen,
      sentAt: new Date(spec.sent_at),
    })
    .onConflictDoNothing();
  return null;
}

function after(position: Position<FeedbackID> | null): SQL | undefined {
  if (position === null) {
    return undefined;
  }
  const at = new Date(position.at);
  return or(lt(feedback.createdAt, at), and(eq(feedback.createdAt, at), lt(feedback.id, position.id)));
}

function toItem(row: Row) {
  return {
    id: row.id,
    athlete_id: row.athleteId,
    body: row.body,
    app_version: row.appVersion,
    device: row.device,
    screen: row.screen,
    sent_at: row.sentAt.toISOString(),
    received_at: row.createdAt.toISOString(),
  };
}

const notDeveloper = (): Failure =>
  failure("not_owner", {
    message: "list_feedback is only for Topset's developer.",
    fix: "Leave it out; this connection reads only the lifter's own training.",
  });

function headlineOf(page: readonly Row[], since: boolean): string {
  if (page.length === 0) {
    return since ? "No new feedback since then." : "No feedback yet.";
  }
  const lifters = new Set(page.map((row) => row.athleteId)).size;
  return `${plural(page.length, "message")} from ${plural(lifters, "lifter")}, newest first.`;
}

/** Every lifter's feedback, newest first, for Topset's developer only. */
export async function listFeedback(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof ListFeedbackInput>,
): Promise<Output | Failure> {
  if (caller.developer !== true) {
    return notDeveloper();
  }
  const position = decodeCursor(input.cursor, FeedbackID);
  if (isFailure(position)) {
    return position;
  }
  const since = input.since === undefined ? undefined : gt(feedback.createdAt, new Date(input.since));
  const rows = await deps.db
    .select()
    .from(feedback)
    .where(and(since, after(position)))
    .orderBy(desc(feedback.createdAt), desc(feedback.id))
    .limit(input.limit + 1);
  const page = rows.slice(0, input.limit);
  const last = page.at(-1);
  const nextCursor =
    rows.length > input.limit && last !== undefined
      ? encodeCursor({ at: last.createdAt.toISOString(), id: last.id })
      : null;
  const headline = headlineOf(page, input.since !== undefined);
  const context = await readContext(deps, caller);
  return { ...envelope(context, { headline, nextCursor }), feedback: page.map(toItem) };
}
