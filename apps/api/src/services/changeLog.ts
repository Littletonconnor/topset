// list_changes: the change log, newest first, as the app's Change log screen
// shows it. Rows this connection may revert are marked yours.
import { and, desc, eq, gte, inArray, isNull, lt, or, sql } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { ListChangesInput, ListChangesOutput } from "@topset/schema/mcp/readHistory.ts";
import type { ProposalStatus } from "@topset/schema/audit.ts";
import { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { changeEvents } from "../db/changes.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { decodeCursor, encodeCursor } from "./cursors.ts";
import type { Position } from "./cursors.ts";
import { isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { plural } from "./display.ts";
import { envelope, readContext } from "./readContext.ts";

type Input = z.infer<typeof ListChangesInput>;
type Output = z.input<typeof ListChangesOutput>;
type Row = typeof changeEvents.$inferSelect;

function authorFilter(caller: Caller, author: Input["author"]): SQL | undefined {
  if (author === "all") {
    return undefined;
  }
  if (author === "lifter") {
    return sql`${changeEvents.actor}->>'kind' = 'user'`;
  }
  const id = caller.actor.connection_id;
  return id === null ? isNull(changeEvents.connectionId) : eq(changeEvents.connectionId, id);
}

function after(position: Position<ChangeID> | null): SQL | undefined {
  if (position === null) {
    return undefined;
  }
  const at = new Date(position.at);
  return or(lt(changeEvents.at, at), and(eq(changeEvents.at, at), lt(changeEvents.id, position.id)));
}

async function proposalStatuses(deps: Deps, caller: Caller, rows: readonly Row[]) {
  const ids = rows.filter((row) => row.entityType === "proposal").map((row) => ProposalID.parse(row.entityId));
  if (ids.length === 0) {
    return new Map<string, { status: ProposalStatus; decidedBy: string | null }>();
  }
  const found = await deps.db
    .select({ id: proposals.id, status: proposals.status, decidedBy: proposals.decidedBy })
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), inArray(proposals.id, ids)));
  return new Map(found.map((row) => [row.id, { status: row.status, decidedBy: row.decidedBy?.name ?? null }]));
}

export async function listChanges(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const position = decodeCursor(input.cursor, ChangeID);
  if (isFailure(position)) {
    return position;
  }
  const context = await readContext(deps, caller);
  const since = input.since ?? addDays(context.today, -30);
  const rows = await deps.db
    .select()
    .from(changeEvents)
    .where(
      and(
        eq(changeEvents.athleteId, caller.athleteId),
        gte(changeEvents.at, new Date(`${since}T00:00:00Z`)),
        authorFilter(caller, input.author),
        after(position),
      ),
    )
    .orderBy(desc(changeEvents.at), desc(changeEvents.id))
    .limit(input.limit + 1);
  const page = rows.slice(0, input.limit);
  const statuses = await proposalStatuses(deps, caller, page);
  const last = page.at(-1);
  const nextCursor =
    rows.length > input.limit && last !== undefined ? encodeCursor({ at: last.at.toISOString(), id: last.id }) : null;
  const mine = caller.actor.connection_id;
  const changes = page.map((row) => {
    const proposal = row.entityType === "proposal" ? statuses.get(row.entityId) : undefined;
    const undoable = row.undoable && row.revertedBy === null;
    return {
      id: row.id,
      at: row.at.toISOString(),
      author: row.actor.name,
      action: row.action,
      status: proposal?.status ?? null,
      summary: row.summary,
      reason: row.reason,
      decided_by: proposal?.decidedBy ?? null,
      undoable,
      yours: undoable && mine !== null && row.connectionId === mine,
    };
  });
  const headline =
    changes.length === 0
      ? `No changes since ${since}.`
      : `${plural(changes.length, "change")} since ${since}, newest first.`;
  return { ...envelope(context, { headline, nextCursor }), changes };
}
