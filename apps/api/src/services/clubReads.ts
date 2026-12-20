// What a running club reads as (RFC 0030, part 10): this month's goal and
// distance, everyone in it with what they ran (you first, then by name,
// never ranked), and the last 12 finished months.
import type { Club, ClubMember, ClubMonth, Clubs } from "@topset/schema/clubs.ts";
import type { AthleteID, ClubID } from "@topset/schema/ids.ts";
import type { Caller, Deps } from "./caller.ts";
import { CLUB_MONTHS, clubMetres, loadClubWorld, memberMetres } from "./clubLoad.ts";
import type { ClubMemberRow, ClubRow, ClubWorld } from "./clubLoad.ts";
import { friendIdsOf } from "./friendships.ts";

interface View {
  readonly caller: Caller;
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

function memberOf(view: View, member: ClubMemberRow, month: string): ClubMember {
  const me = member.athleteId === view.caller.athleteId;
  return {
    athlete_id: member.athleteId,
    display_name: nameOf(view, member.athleteId),
    me,
    friend: view.friends.has(member.athleteId),
    state: member.state === "joined" ? "joined" : "invited",
    metres: memberMetres(view.world, member, month),
  };
}

function monthsOf(view: View, club: ClubRow, month: string): ClubMonth[] {
  return view.world.months
    .filter((m) => m.clubId === club.id && m.month < month)
    .toSorted((a, b) => b.month.localeCompare(a.month))
    .slice(0, CLUB_MONTHS)
    .map((m) => {
      const metres = clubMetres(view.world, club.id, m.month);
      return { month: m.month, goal_m: m.goalM, metres, reached: metres >= m.goalM };
    });
}

function clubOf(view: View, club: ClubRow): Club | null {
  const { world, caller } = view;
  const month = world.today.slice(0, 7);
  const rows = world.members.filter((m) => m.clubId === club.id);
  const mine = rows.find((m) => m.athleteId === caller.athleteId);
  const goal = world.months.find((m) => m.clubId === club.id && m.month === month);
  if (mine === undefined || (mine.state !== "invited" && mine.state !== "joined") || goal === undefined) {
    return null;
  }
  return {
    id: club.id,
    name: club.name,
    state: mine.state,
    invited_by: mine.state === "invited" ? nameOf(view, mine.invitedBy) : null,
    can_edit_goal: goalSetter(world, club) === caller.athleteId,
    month,
    goal_m: goal.goalM,
    metres: clubMetres(world, club.id, month),
    members: rows
      .filter((m) => m.state === "invited" || m.state === "joined")
      .map((m) => memberOf(view, m, month))
      .toSorted((a, b) => Number(b.me) - Number(a.me) || a.display_name.localeCompare(b.display_name)),
    months: monthsOf(view, club, month),
  };
}

/** Club invites first, then the clubs the caller is in, each by name. */
export async function getClubs(deps: Deps, caller: Caller): Promise<Clubs> {
  const [world, friendIds] = await Promise.all([loadClubWorld(deps, caller), friendIdsOf(deps, caller)]);
  const view: View = { caller, world, friends: new Set(friendIds) };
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
