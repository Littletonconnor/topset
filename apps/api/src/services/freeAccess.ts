// Whether a lifter was let in without paying, and until when. Who was chosen
// is matched by targetsOf, the same as a feature.
import { eq, inArray } from "drizzle-orm";
import { EVERYONE } from "@topset/schema/people.ts";
import { athletes } from "../db/athletes.ts";
import { freeAccess } from "../db/freeAccess.ts";
import type { Caller, Deps } from "./caller.ts";
import { targetsOf } from "./people.ts";

type Row = typeof freeAccess.$inferSelect;

const monthsAfter = (start: Date, months: number): Date => {
  const end = new Date(start);
  end.setUTCMonth(end.getUTCMonth() + months);
  return end;
};

const later = (one: Date, other: Date): Date => (one > other ? one : other);

/** When this one runs out for someone who joined then. Null has no end. */
const endOf = (row: Row, joined: Date): Date | null =>
  row.months === null ? null : monthsAfter(later(row.createdAt, joined), row.months);

/** The caller's free access, the longest when they were given several, or null when they were given none. */
export async function freeAccessOf(deps: Deps, caller: Caller): Promise<{ until: Date | null } | null> {
  const targets = await targetsOf(deps, caller);
  const [rows, [lifter]] = await Promise.all([
    deps.db.select().from(freeAccess).where(inArray(freeAccess.target, targets)),
    deps.db.select({ joined: athletes.createdAt }).from(athletes).where(eq(athletes.id, caller.athleteId)),
  ]);
  const joined = lifter?.joined ?? deps.now();
  const theirs = rows.filter(
    ({ target, joinedBefore }) => target !== EVERYONE || (joinedBefore !== null && joined < joinedBefore),
  );
  const [first, ...rest] = theirs.map((row) => endOf(row, joined));
  if (first === undefined) {
    return null;
  }
  return {
    until: rest.reduce((best, end) => (best === null || end === null ? null : later(best, end)), first),
  };
}
