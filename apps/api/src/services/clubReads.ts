// What a running club reads as (RFC 0030, part 10): this month's goal and
// distance, everyone in it with what they ran and on which days (you first,
// then by name, never ranked), who is invited or said Not now and by whom,
// whether it is about to close, and the last 12 finished months.
import type { Club, ClubGoalChoices, ClubMember, ClubMonth, Clubs } from "@topset/schema/clubs.ts";
import { USUAL_MONTHS, goalChoices, metresIn, usualMonth } from "@topset/training/milesScore.ts";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import type { Caller, Deps } from "./caller.ts";
import {
  CLUB_MONTHS,
  QUIET_MONTHS_TO_CLOSE,
  clubMetres,
  inviteEndsOn,
  loadClubWorld,
  memberMetres,
  memberRuns,
  monthBefore,
  monthEnd,
  monthStart,
  quietMonths,
} from "./clubLoad.ts";
import type { ClubMemberRow, ClubRow, ClubWorld } from "./clubLoad.ts";
import { friendIdsOf } from "./friendships.ts";
import { lifterUnits } from "./lifterUnits.ts";

interface View {
  readonly caller: Caller;
  readonly unit: "mi" | "km";
  readonly world: ClubWorld;
  readonly friends: ReadonlySet<AthleteID>;
}

/** "Sam Kim" reads "Sam K." to members who are not friends. */
const shortName = (name: string) => {
  const [first, second] = name.trim().split(/\s+/u);
  return second === undefined ? (first ?? name) : `${first} ${second.slice(0, 1)}.`;
};

function nameOf(view: View, id: AthleteID): string {
  const name = view.world.names.get(id) ?? "";
  return id === view.caller.athleteId || view.friends.has(id) ? name : shortName(name);
}

/** Who sets the goal: the maker while a member, else whoever joined first. */
export function goalSetter(world: Pick<ClubWorld, "members">, club: ClubRow): AthleteID | null {
  const joined = world.members
    .filter((m) => m.clubId === club.id && m.state === "joined")
    .toSorted((a, b) => (a.joinedOn ?? "").localeCompare(b.joinedOn ?? "") || a.athleteId.localeCompare(b.athleteId));
  return joined.some((m) => m.athleteId === club.athleteId) ? club.athleteId : (joined[0]?.athleteId ?? null);
}

/** Invited and not answered, past the month after next. */
const expired = (world: Pick<ClubWorld, "today">, member: ClubMemberRow) =>
  member.state === "invited" && member.invitedOn !== null && world.today > inviteEndsOn(member.invitedOn);

/** In, waiting, or Not now: who a club page lists. */
const listed = (world: Pick<ClubWorld, "today">, member: ClubMemberRow) =>
  (member.state === "joined" || member.state === "invited" || member.state === "declined") && !expired(world, member);

/** What a lifter usually runs in a month, from the whole months before `month`. */
function usualOf(world: ClubWorld, athleteId: AthleteID, month: string): number {
  const runs = world.runs.get(athleteId) ?? [];
  const months: string[] = [];
  for (let at = monthBefore(month); months.length < USUAL_MONTHS; at = monthBefore(at)) {
    months.push(at);
  }
  return usualMonth(months.map((m) => metresIn(runs, { from: monthStart(m), to: monthEnd(m) })));
}

/** In first, then waiting, then Not now. */
const stateOrder: Record<ClubMember["state"], number> = { joined: 0, invited: 1, declined: 2 };

/** The state a member is listed with; rows that left aren't listed. */
const memberState = (state: ClubMemberRow["state"]): ClubMember["state"] =>
  state === "joined" || state === "declined" ? state : "invited";

function memberOf(view: View, member: ClubMemberRow, month: string): ClubMember {
  const me = member.athleteId === view.caller.athleteId;
  const asked = member.state !== "joined";
  return {
    athlete_id: member.athleteId,
    display_name: nameOf(view, member.athleteId),
    me,
    friend: view.friends.has(member.athleteId),
    state: memberState(member.state),
    invited_by: asked ? nameOf(view, member.invitedBy) : null,
    invited_on: asked ? member.invitedOn : null,
    can_invite_again: member.state === "declined" && member.inviteCount < 2,
    metres: memberMetres(view.world, member, month),
    usual_m: member.state === "joined" ? usualOf(view.world, member.athleteId, month) : null,
    runs: memberRuns(view.world, member, month).map((day) => ({
      local_date: day.local_date,
      metres: day.metres,
      seconds: day.seconds,
    })),
  };
}

function monthsOf(view: View, club: ClubRow, month: string): ClubMonth[] {
  const mine = view.world.members.find((m) => m.clubId === club.id && m.athleteId === view.caller.athleteId);
  return view.world.months
    .filter((m) => m.clubId === club.id && m.month < month)
    .toSorted((a, b) => b.month.localeCompare(a.month))
    .slice(0, CLUB_MONTHS)
    .map((m) => {
      const metres = clubMetres(view.world, club.id, m.month);
      const mineM = mine === undefined ? 0 : memberMetres(view.world, mine, m.month);
      return { month: m.month, goal_m: m.goalM, metres, mine_m: mineM, reached: metres >= m.goalM };
    });
}

function choicesOf(view: View, rows: readonly ClubMemberRow[], month: string): ClubGoalChoices {
  const usual = rows
    .filter((m) => m.state === "joined")
    .reduce((sum, m) => sum + usualOf(view.world, m.athleteId, month), 0);
  const choices = goalChoices(usual, view.unit);
  return { usual_m: usual, easy_m: choices.easy, challenging_m: choices.challenging, stretch_m: choices.stretch };
}

/** The caller is in the club, or has an invite still open. */
function open(world: ClubWorld, mine: ClubMemberRow): mine is ClubMemberRow & { state: "invited" | "joined" } {
  return (mine.state === "invited" || mine.state === "joined") && !expired(world, mine);
}

/** A quiet club's last day, shown in its last quiet month while nobody has run. */
function closesOn(world: ClubWorld, club: ClubRow, runs: number): string | null {
  const month = world.today.slice(0, 7);
  return runs === 0 && quietMonths(world, club) === QUIET_MONTHS_TO_CLOSE - 1 ? monthEnd(month) : null;
}

/** While invited, the last day to answer. */
function answerBy(mine: ClubMemberRow): string | null {
  return mine.state === "invited" && mine.invitedOn !== null ? inviteEndsOn(mine.invitedOn) : null;
}

function clubOf(view: View, club: ClubRow): Club | null {
  const { world, caller } = view;
  const month = world.today.slice(0, 7);
  const rows = world.members.filter((m) => m.clubId === club.id);
  const mine = rows.find((m) => m.athleteId === caller.athleteId);
  const goal = world.months.find((m) => m.clubId === club.id && m.month === month);
  if (mine === undefined || goal === undefined || !open(world, mine)) {
    return null;
  }
  const runs = clubMetres(world, club.id, month);
  const setter = goalSetter(world, club) === caller.athleteId;
  return {
    id: club.id,
    name: club.name,
    state: mine.state,
    invited_by: mine.state === "invited" ? nameOf(view, mine.invitedBy) : null,
    maker: nameOf(view, club.athleteId),
    can_rename: setter,
    can_delete: mine.state === "joined" && club.athleteId === caller.athleteId,
    closes_on: closesOn(world, club, runs),
    invite_ends_on: answerBy(mine),
    can_edit_goal: setter,
    month,
    goal_m: goal.goalM,
    goal_choices: choicesOf(view, rows, month),
    metres: runs,
    members: rows
      .filter((m) => listed(world, m))
      .map((m) => memberOf(view, m, month))
      .toSorted(
        (a, b) =>
          Number(b.me) - Number(a.me) ||
          stateOrder[a.state] - stateOrder[b.state] ||
          a.display_name.localeCompare(b.display_name),
      ),
    months: monthsOf(view, club, month),
  };
}

/** Club invites first, then the clubs the caller is in, each by name. */
export async function getClubs(deps: Deps, caller: Caller): Promise<Clubs> {
  const [world, friendIds, units] = await Promise.all([
    loadClubWorld(deps, caller),
    friendIdsOf(deps, caller),
    lifterUnits(deps, caller),
  ]);
  const view: View = { caller, unit: units === "kg" ? "km" : "mi", world, friends: new Set(friendIds) };
  const placed = world.clubs.flatMap((club) => {
    const read = clubOf(view, club);
    return read === null ? [] : [read];
  });
  return {
    clubs: placed.toSorted(
      (a, b) => Number(b.state === "invited") - Number(a.state === "invited") || a.name.localeCompare(b.name),
    ),
  };
}

/** One of the caller's clubs, as getClubs reads it. */
export async function getClub(deps: Deps, caller: Caller, id: ClubID): Promise<Club | null> {
  const { clubs } = await getClubs(deps, caller);
  return clubs.find((club) => club.id === id) ?? null;
}
