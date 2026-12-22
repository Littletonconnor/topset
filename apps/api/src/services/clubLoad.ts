// Loads the caller's clubs with every member, their names, each month's goal
// and a year of members' runs, in a fixed number of queries however many
// clubs there are, and makes this month's goal the first time it is read. A
// club nobody ran in for three whole months closes as it is read.
import { and, eq, inArray, isNull } from "drizzle-orm";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import { metresIn, suggestedGoal } from "@topset/training/milesScore.ts";
import { addDays } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { clubMembers, clubMonths, clubs } from "../db/clubs.ts";
import type { Caller, Deps } from "./caller.ts";
import { monthBefore, monthEnd, monthStart } from "./clubDates.ts";
import { lifterUnits } from "./lifterUnits.ts";
import { localDate } from "./periods.ts";
import { runDaysOf } from "./runDays.ts";
import type { TimedRunDay } from "./runDays.ts";
import { writeMeta } from "./rows.ts";

export type ClubRow = typeof clubs.$inferSelect;
export type ClubMemberRow = typeof clubMembers.$inferSelect;
export type ClubMonthRow = typeof clubMonths.$inferSelect;

export interface ClubWorld {
  readonly today: string;
  readonly clubs: readonly ClubRow[];
  /** Every member row of those clubs, declined ones included. */
  readonly members: readonly ClubMemberRow[];
  readonly months: readonly ClubMonthRow[];
  readonly names: ReadonlyMap<AthleteID, string>;
  readonly runs: ReadonlyMap<AthleteID, readonly TimedRunDay[]>;
}

/** Months of history a club page shows. */
export const CLUB_MONTHS = 12;

/** A club with this many whole months in a row with no runs closes. */
export const QUIET_MONTHS_TO_CLOSE = 3;

/** The days of a month a member was in the club, up to `today`, or null for none. */
function memberSpan(world: Pick<ClubWorld, "today">, member: ClubMemberRow, month: string) {
  if (member.joinedOn === null) {
    return null;
  }
  const ends = [monthEnd(month), member.leftOn ?? monthEnd(month), world.today].toSorted();
  const span = { from: [monthStart(month), member.joinedOn].toSorted()[1] ?? monthStart(month), to: ends[0] ?? "" };
  return span.to < span.from ? null : span;
}

/** What a member ran in a month while they were in the club, up to `today`. */
export function memberMetres(world: Pick<ClubWorld, "runs" | "today">, member: ClubMemberRow, month: string): number {
  const span = memberSpan(world, member, month);
  return span === null ? 0 : metresIn(world.runs.get(member.athleteId) ?? [], span);
}

/** The days a member ran in a month while in the club, oldest first. */
export function memberRuns(
  world: Pick<ClubWorld, "runs" | "today">,
  member: ClubMemberRow,
  month: string,
): TimedRunDay[] {
  const span = memberSpan(world, member, month);
  return span === null
    ? []
    : (world.runs.get(member.athleteId) ?? [])
        .filter((day) => day.local_date >= span.from && day.local_date <= span.to)
        .toSorted((a, b) => a.local_date.localeCompare(b.local_date));
}

const inClub = (world: Pick<ClubWorld, "members">, clubId: ClubID) =>
  world.members.filter((m) => m.clubId === clubId && (m.state === "joined" || m.state === "left"));

/** The club's distance in a month: every member's, those who left included. */
export const clubMetres = (world: Pick<ClubWorld, "members" | "runs" | "today">, clubId: ClubID, month: string) =>
  inClub(world, clubId).reduce((sum, member) => sum + memberMetres(world, member, month), 0);

/** Whole months in a row, back from last month and after the club was made, in which nobody ran. */
export function quietMonths(world: Pick<ClubWorld, "members" | "runs" | "today">, club: ClubRow): number {
  const made = club.createdAt.toISOString().slice(0, 7);
  let month = monthBefore(world.today.slice(0, 7));
  let quiet = 0;
  while (quiet < QUIET_MONTHS_TO_CLOSE && month > made && clubMetres(world, club.id, month) === 0) {
    quiet += 1;
    month = monthBefore(month);
  }
  return quiet;
}

async function rowsOf(deps: Deps, caller: Caller) {
  const mine = await deps.db
    .select({ id: clubMembers.clubId })
    .from(clubMembers)
    .where(and(eq(clubMembers.athleteId, caller.athleteId), inArray(clubMembers.state, ["invited", "joined"])));
  const ids = mine.map((row) => row.id);
  if (ids.length === 0) {
    return { clubs: [], members: [], months: [] };
  }
  const [clubRows, members, months] = await Promise.all([
    deps.db
      .select()
      .from(clubs)
      .where(and(inArray(clubs.id, ids), isNull(clubs.closedOn))),
    deps.db.select().from(clubMembers).where(inArray(clubMembers.clubId, ids)),
    deps.db.select().from(clubMonths).where(inArray(clubMonths.clubId, ids)),
  ]);
  const open = new Set(clubRows.map((club) => club.id));
  return {
    clubs: clubRows,
    members: members.filter((m) => open.has(m.clubId)),
    months: months.filter((m) => open.has(m.clubId)),
  };
}

/** This month's goal for each club that has none yet: last month's distance plus 5%, rounded in the reader's unit. */
async function addMonths(deps: Deps, caller: Caller, world: ClubWorld): Promise<ClubMonthRow[]> {
  const month = world.today.slice(0, 7);
  const missing = world.clubs.filter((c) => !world.months.some((m) => m.clubId === c.id && m.month === month));
  if (missing.length === 0) {
    return [];
  }
  const unit = (await lifterUnits(deps, caller)) === "kg" ? "km" : "mi";
  const meta = writeMeta(caller, deps.now());
  const fresh = missing.map((club) => ({
    ...meta,
    athleteId: club.athleteId,
    clubId: club.id,
    month,
    goalM: suggestedGoal(
      clubMetres(world, club.id, monthBefore(month)),
      inClub(world, club.id).filter((m) => m.state === "joined").length,
      unit,
    ),
  }));
  await deps.db.insert(clubMonths).values(fresh).onConflictDoNothing();
  return deps.db
    .select()
    .from(clubMonths)
    .where(
      and(
        inArray(
          clubMonths.clubId,
          missing.map((c) => c.id),
        ),
        eq(clubMonths.month, month),
      ),
    );
}

/** The caller's clubs and invites, with this month's goal made where missing. */
export async function loadClubWorld(deps: Deps, caller: Caller): Promise<ClubWorld> {
  const [[me], rows] = await Promise.all([
    deps.db.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, caller.athleteId)),
    rowsOf(deps, caller),
  ]);
  const today = localDate(deps.now(), me?.tz ?? "UTC");
  const people = [...new Set(rows.members.map((m) => m.athleteId))];
  const runners = [...new Set(rows.members.filter((m) => m.joinedOn !== null).map((m) => m.athleteId))];
  const from = monthStart(addDays(monthStart(today.slice(0, 7)), -CLUB_MONTHS * 31).slice(0, 7));
  const [named, runs] = await Promise.all([
    people.length === 0
      ? []
      : deps.db
          .select({ id: athletes.id, name: athletes.displayName })
          .from(athletes)
          .where(inArray(athletes.id, people)),
    runDaysOf(deps, caller, { ids: runners, from, to: today }),
  ]);
  const loaded: ClubWorld = { today, ...rows, names: new Map(named.map((row) => [row.id, row.name])), runs };
  const closed = loaded.clubs.filter((club) => quietMonths(loaded, club) >= QUIET_MONTHS_TO_CLOSE);
  if (closed.length > 0) {
    // Closed, not deleted: the club leaves every list and stops counting toward the 3, and its rows stay.
    await deps.db
      .update(clubs)
      .set({ closedOn: today })
      .where(
        and(
          inArray(
            clubs.id,
            closed.map((club) => club.id),
          ),
          isNull(clubs.closedOn),
        ),
      );
  }
  const world: ClubWorld =
    closed.length === 0 ? loaded : { ...loaded, clubs: loaded.clubs.filter((club) => !closed.includes(club)) };
  const added = await addMonths(deps, caller, world);
  return added.length === 0 ? world : { ...world, months: [...world.months, ...added] };
}
