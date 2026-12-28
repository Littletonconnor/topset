// A finished challenge's stored rows. They are written as soon as the last day
// is over, so the winner is known the next morning, and written again if
// something done in time syncs within 12 hours. Then they are final.
import { getTableColumns, sql } from "drizzle-orm";
import { isDeepStrictEqual } from "node:util";
import { challengeResults } from "../db/challengeResults.ts";
import { settledBy } from "./friendChallengeDates.ts";
import type { ChallengeWorld, ResultRow } from "./friendChallengeLoad.ts";

export type NewResult = typeof challengeResults.$inferInsert;

/** Whether a challenge that ended on a day can no longer change at a moment: everyone's 12 hours are up. */
function settled(world: ChallengeWorld, ended: { challengeId: string; toDate: string }, at: Date): boolean {
  const members = world.members.filter((m) => m.challengeId === ended.challengeId && m.state === "joined");
  const zones = members.map((m) => world.people.get(m.athleteId)?.tz ?? "UTC");
  return settledBy(ended.toDate, zones, at);
}

/** Whether a row was last written after everyone's 12 hours were up. */
export const isFinal = (world: ChallengeWorld, row: ResultRow): boolean => settled(world, row, row.updatedAt);

/** What a row says, without its audit columns; a column never given reads as null, as it is stored. */
function saysOf(row: NewResult) {
  const { createdAt: _made, createdBy: _maker, updatedAt: _changed, updatedBy: _changer, rev: _rev, ...says } = row;
  return Object.fromEntries(Object.entries(says).filter(([, value]) => (value ?? null) !== null));
}

/** The rows to write: those not stored yet or that say something new, and all of them once nothing more can change. */
export function changedResults(
  { world, now }: { readonly world: ChallengeWorld; readonly now: Date },
  stored: readonly ResultRow[],
  rows: readonly NewResult[],
): readonly NewResult[] {
  const [first] = rows;
  if (first === undefined || settled(world, first, now)) {
    return rows;
  }
  return rows.filter((row) => {
    const had = stored.find((each) => each.athleteId === row.athleteId);
    return had === undefined || !isDeepStrictEqual(saysOf(row), saysOf(had));
  });
}

const {
  createdAt: _made,
  createdBy: _maker,
  rev: _rev,
  deletedAt: _deleted,
  ...changing
} = getTableColumns(challengeResults);
/** What an upsert overwrites a stored row with. */
export const LATEST_RESULT = {
  ...Object.fromEntries(
    Object.entries(changing).map(([key, column]) => [key, sql`excluded.${sql.identifier(column.name)}`]),
  ),
  rev: sql`${challengeResults.rev} + 1`,
};
