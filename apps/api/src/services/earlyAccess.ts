// Who asked on gettopset.app to hear the day Topset is out. Anyone may join,
// signed out; only Topset's developer reads the list, through
// list_early_access. No answer says whether an email was already on it.
import { and, count, desc, eq, gt, gte, lt, or } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { JoinEarlyAccess } from "@topset/schema/earlyAccess.ts";
import type { ListEarlyAccessInput, ListEarlyAccessOutput } from "@topset/schema/mcp/earlyAccess.ts";
import { PersonEmail } from "@topset/schema/people.ts";
import type { z } from "zod";
import { earlyAccess } from "../db/earlyAccess.ts";
import type { Caller, Deps } from "./caller.ts";
import { decodeCursor, encodeCursor } from "./cursors.ts";
import type { Position } from "./cursors.ts";
import { peopleText } from "./display.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { envelope, readContext } from "./readContext.ts";

/** More than a very good day, and little enough that a script making up emails can't fill the database. */
export const JOINS_PER_DAY = 20_000;

const DAY_MS = 24 * 60 * 60_000;

type Row = typeof earlyAccess.$inferSelect;
type Output = z.input<typeof ListEarlyAccessOutput>;

/** Puts an email on the list. Whoever is on it already stays as they were, with the link that first brought them. */
export async function joinEarlyAccess(
  deps: Deps,
  join: JoinEarlyAccess,
  perDay: number = JOINS_PER_DAY,
): Promise<Failure | null> {
  const now = deps.now();
  const [today] = await deps.db
    .select({ n: count() })
    .from(earlyAccess)
    .where(gte(earlyAccess.createdAt, new Date(now.getTime() - DAY_MS)));
  if ((today?.n ?? 0) >= perDay) {
    return failure("rate_limited", {
      message: "The list is full for today.",
      fix: "Try again tomorrow.",
    });
  }
  await deps.db
    .insert(earlyAccess)
    .values({ email: join.email, joinedFrom: join.from, createdAt: now })
    .onConflictDoNothing();
  return null;
}

function after(position: Position | null): SQL | undefined {
  if (position === null) {
    return undefined;
  }
  const at = new Date(position.at);
  return or(lt(earlyAccess.createdAt, at), and(eq(earlyAccess.createdAt, at), lt(earlyAccess.email, position.id)));
}

const toPerson = (row: Row) => ({ email: row.email, from: row.joinedFrom, joined_at: row.createdAt.toISOString() });

function headlineOf(total: number, page: number, since: boolean): string {
  if (total === 0) {
    return "Nobody is on the list yet.";
  }
  const waiting = `${peopleText(total)} waiting for Topset`;
  return since ? `${waiting}, ${page} listed here since then.` : `${waiting}, newest first.`;
}

/** Everyone who joined, newest first, for Topset's developer only. */
export async function listEarlyAccess(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof ListEarlyAccessInput>,
): Promise<Output | Failure> {
  if (caller.developer !== true) {
    return failure("not_owner", {
      message: "list_early_access is only for Topset's developer.",
      fix: "Leave it out; this connection reads only the lifter's own training.",
    });
  }
  const position = decodeCursor(input.cursor, PersonEmail);
  if (isFailure(position)) {
    return position;
  }
  const since = input.since === undefined ? undefined : gt(earlyAccess.createdAt, new Date(input.since));
  const [rows, sources, context] = await Promise.all([
    deps.db
      .select()
      .from(earlyAccess)
      .where(and(since, after(position)))
      .orderBy(desc(earlyAccess.createdAt), desc(earlyAccess.email))
      .limit(input.limit + 1),
    deps.db
      .select({ from: earlyAccess.joinedFrom, people: count() })
      .from(earlyAccess)
      .groupBy(earlyAccess.joinedFrom)
      .orderBy(desc(count())),
    readContext(deps, caller),
  ]);
  const page = rows.slice(0, input.limit);
  const last = page.at(-1);
  const nextCursor =
    rows.length > input.limit && last !== undefined
      ? encodeCursor({ at: last.createdAt.toISOString(), id: last.email })
      : null;
  const total = sources.reduce((sum, source) => sum + source.people, 0);
  const headline = headlineOf(total, page.length, input.since !== undefined);
  return { ...envelope(context, { headline, nextCursor }), total, by_source: sources, people: page.map(toPerson) };
}
