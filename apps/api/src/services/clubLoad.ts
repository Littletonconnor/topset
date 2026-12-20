// Loads the caller's clubs with every member, their names, each month's goal
// and a year of members' runs, in a fixed number of queries however many
// clubs there are, and makes this month's goal the first time it is read.
import { and, eq, inArray } from "drizzle-orm";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import type { RunDay } from "@topset/training/milesScore.ts";
import { metresIn, suggestedGoal } from "@topset/training/milesScore.ts";
import { addDays } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { clubMembers, clubMonths, clubs } from "../db/clubs.ts";
import type { Caller, Deps } from "./caller.ts";
import { lifterUnits } from "./lifterUnits.ts";
import { localDate } from "./periods.ts";
import { runDaysOf } from "./runDays.ts";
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
  readonly runs: ReadonlyMap<AthleteID, readonly RunDay[]>;
}

/** Months of history a club page shows. */
export const CLUB_MONTHS = 12;

export const monthStart = (month: string) => `${month}-01`;
export const monthEnd = (month: string) => addDays(monthStart(addDays(`${month}-28`, 7).slice(0, 7)), -1);
export const monthBefore = (month: string) => addDays(monthStart(month), -1).slice(0, 7);

/** What a member ran in a month while they were in the club, up to `today`. */
export function memberMetres(world: Pick<ClubWorld, "runs" | "today">, member: ClubMemberRow, month: string): number {
  if (member.joinedOn === null) {
    return 0;
  }
  const ends = [monthEnd(month), member.leftOn ?? monthEnd(month), world.today].toSorted();
  const span = { from: [monthStart(month), member.joinedOn].toSorted()[1] ?? monthStart(month), to: ends[0] ?? "" };
  return span.to < span.from ? 0 : metresIn(world.runs.get(member.athleteId) ?? [], span);
}

const inClub = (world: Pick<ClubWorld, "members">, clubId: ClubID) =>
  world.members.filter((m) => m.clubId === clubId && (m.state === "joined" || m.state === "left"));

/** The club's distance in a month: every member's, those who left included. */
export const clubMetres = (world: Pick<ClubWorld, "members" | "runs" | "today">, clubId: ClubID, month: string) =>
  inClub(world, clubId).reduce((sum, member) => sum + memberMetres(world, member, month), 0);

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
    deps.db.select().from(clubs).where(inArray(clubs.id, ids)),
    deps.db.select().from(clubMembers).where(inArray(clubMembers.clubId, ids)),
    deps.db.select().from(clubMonths).where(inArray(clubMonths.clubId, ids)),
  ]);
  return { clubs: clubRows, members, months };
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
  const [me] = await deps.db.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, caller.athleteId));
  const today = localDate(deps.now(), me?.tz ?? "UTC");
  const rows = await rowsOf(deps, caller);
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
  const world: ClubWorld = { today, ...rows, names: new Map(named.map((row) => [row.id, row.name])), runs };
  const added = await addMonths(deps, caller, world);
  return added.length === 0 ? world : { ...world, months: [...world.months, ...added] };
}
