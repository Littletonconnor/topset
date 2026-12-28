// The workouts saved or deleted since a phone last asked, by when they
// changed and not by when they were trained, so one an AI logs for last
// month, or takes back, still reaches the phone. A page at a time, by keyset.
import { and, asc, eq, gt, gte, isNull, ne, or } from "drizzle-orm";
import { SessionID } from "@topset/schema/ids.ts";
import type { SessionChanges } from "@topset/schema/sessionChanges.ts";
import { z } from "zod";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { withChildren } from "./sessions.ts";

/** The most changes one page carries: about a year of training for a phone that reads them all. */
export const CHANGES_PAGE = 100;
/** A save stamped just before a read may land just after it, so each read looks back this far. */
const OVERLAP_MS = 60_000;

/** Where a read ended: changes at or after `at`, or after the row `id` changed at that instant. */
const Marker = z.object({
  at: z.iso.datetime(),
  id: SessionID.optional(),
  /** While a phone reads everything for the first time: when it began. A deletion before then tells it nothing. */
  began: z.iso.datetime().optional(),
});
type Marker = z.infer<typeof Marker>;

const encoded = (marker: Marker): string => Buffer.from(JSON.stringify(marker)).toString("base64url");

/** The marker for everything that changes from now on. */
export const markerNow = (deps: Deps): string =>
  encoded({ at: new Date(deps.now().getTime() - OVERLAP_MS).toISOString() });

function decoded(text: string): Marker | null {
  try {
    const parsed = Marker.safeParse(JSON.parse(Buffer.from(text, "base64url").toString("utf8")));
    return parsed.success ? parsed.data : null;
  } catch {
    return null;
  }
}

/** Changes after the marker, and, while the first read lasts, no workout that was already gone when it began. */
function after(marker: Marker) {
  const at = new Date(marker.at);
  const changed =
    marker.id === undefined
      ? gte(sessions.updatedAt, at)
      : or(gt(sessions.updatedAt, at), and(eq(sessions.updatedAt, at), gt(sessions.id, marker.id)));
  const live = and(isNull(sessions.deletedAt), ne(sessions.status, "discarded"));
  return and(
    changed,
    marker.began === undefined ? undefined : or(live, gte(sessions.updatedAt, new Date(marker.began))),
  );
}

/** One page of changes, or null for a marker this server didn't give out. */
export async function sessionChanges(
  deps: Deps,
  caller: Caller,
  since: string | undefined,
): Promise<SessionChanges | null> {
  const settled = new Date(deps.now().getTime() - OVERLAP_MS);
  const from = since === undefined ? { at: new Date(0).toISOString(), began: settled.toISOString() } : decoded(since);
  if (from === null) {
    return null;
  }
  const rows = await deps.db
    .select()
    .from(sessions)
    .where(and(eq(sessions.athleteId, caller.athleteId), after(from)))
    .orderBy(asc(sessions.updatedAt), asc(sessions.id))
    .limit(CHANGES_PAGE + 1);
  const page = rows.slice(0, CHANGES_PAGE);
  const last = page.at(-1);
  // Never past the last minute: a save still landing there would be skipped for good.
  const more = rows.length > CHANGES_PAGE && last !== undefined && last.updatedAt < settled;
  const gone = (row: (typeof rows)[number]): boolean => row.deletedAt !== null || row.status === "discarded";
  return {
    sessions: await withChildren(
      deps,
      caller,
      page.filter((row) => !gone(row)),
    ),
    deleted: page.filter(gone).map((row) => row.id),
    marker: more
      ? encoded({ ...from, at: last.updatedAt.toISOString(), id: last.id })
      : encoded({ at: settled.toISOString() }),
    more,
  };
}
