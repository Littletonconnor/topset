// One page of completed sessions in a window, newest first, by keyset: the
// cursor names the last session returned, so pages never skip or repeat when
// new sessions arrive. Cursors are opaque to callers.
import { and, count, desc, eq, exists, gte, inArray, isNull, lt, lte, or } from "drizzle-orm";
import { SessionID } from "@topset/schema/ids.ts";
import type { ExerciseID } from "@topset/schema/ids.ts";
import type { Session, SessionExercise } from "@topset/schema/log.ts";
import { z } from "zod";
import { sessionExercises, sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { withChildren } from "./sessions.ts";

const CursorKey = z.object({ d: z.iso.date(), i: SessionID });

export function encodeCursor(session: Pick<Session, "local_date" | "id">): string {
  return Buffer.from(JSON.stringify({ d: session.local_date, i: session.id })).toString("base64url");
}

/** The position a cursor names, or null for one this server did not make. */
export function decodeCursor(cursor: string): { date: string; id: SessionID } | null {
  try {
    const parsed = CursorKey.safeParse(JSON.parse(Buffer.from(cursor, "base64url").toString("utf8")));
    return parsed.success ? { date: parsed.data.d, id: parsed.data.i } : null;
  } catch {
    return null;
  }
}

export interface PageQuery {
  readonly from: string;
  readonly to: string;
  /** Only sessions with one of these exercises; null for all. */
  readonly exerciseIds: readonly ExerciseID[] | null;
  readonly after: { date: string; id: SessionID } | null;
  readonly limit: number;
}

/** An exercise entry without its deleted sets. */
function liveEntry(entry: SessionExercise): SessionExercise {
  return { ...entry, sets: entry.sets.filter((set) => set.deleted_at === null) };
}

/** A session as the lifter sees it: deleted exercise entries and sets left out. */
function live(session: Session): Session {
  return { ...session, exercises: session.exercises.filter((entry) => entry.deleted_at === null).map(liveEntry) };
}

export async function sessionPage(deps: Deps, caller: Caller, query: PageQuery) {
  const owner = caller.athleteId;
  const holds =
    query.exerciseIds === null
      ? undefined
      : exists(
          deps.db
            .select({ one: sessionExercises.id })
            .from(sessionExercises)
            .where(
              and(
                eq(sessionExercises.athleteId, owner),
                eq(sessionExercises.sessionId, sessions.id),
                isNull(sessionExercises.deletedAt),
                inArray(sessionExercises.exerciseId, [...query.exerciseIds]),
              ),
            ),
        );
  const inWindow = and(
    eq(sessions.athleteId, owner),
    eq(sessions.status, "completed"),
    isNull(sessions.deletedAt),
    gte(sessions.localDate, query.from),
    lte(sessions.localDate, query.to),
    holds,
  );
  const after = query.after;
  const afterCursor =
    after === null
      ? undefined
      : or(lt(sessions.localDate, after.date), and(eq(sessions.localDate, after.date), lt(sessions.id, after.id)));
  const [rows, [total]] = await Promise.all([
    deps.db
      .select()
      .from(sessions)
      .where(and(inWindow, afterCursor))
      .orderBy(desc(sessions.localDate), desc(sessions.id))
      .limit(query.limit + 1),
    deps.db.select({ n: count() }).from(sessions).where(inWindow),
  ]);
  const page = await withChildren(deps, caller, rows.slice(0, query.limit));
  const last = page.at(-1);
  return {
    sessions: page.map(live),
    total: total?.n ?? 0,
    nextCursor: rows.length > query.limit && last !== undefined ? encodeCursor(last) : null,
  };
}
