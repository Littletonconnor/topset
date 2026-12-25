// The Friends tab and a friend's page. Each friend's
// figures pass through their own sharing switches here, the one place a
// lifter's training reaches another lifter. MCP never calls this file.
import { and, eq, inArray } from "drizzle-orm";
import type { Friend, FriendSharing, FriendsTab, FriendWorkout } from "@topset/schema/friends.ts";
import type { FriendPage } from "@topset/schema/friendPage.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { DEFAULT_WEEK_METRES, USUAL_WEEKS, usualWeek } from "@topset/training/milesScore.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { friendships } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { togetherThisMonth } from "./ranWithTotals.ts";
import { rivalryWith } from "./friendRivalry.ts";
import { duelStartLb } from "./friendDuelStarts.ts";
import { gainOf, levelOf, liftsLogged, topSetOf, weekOf } from "./friendFigures.ts";
import { liftsToCompare, sharesLifts, showsLoad, trainedLifts } from "./friendLifts.ts";
import { loadLifters } from "./friendLoad.ts";
import { friendIdsOf, sharingOf } from "./friendships.ts";
import { gainsOf, strengthOf } from "./friendStrength.ts";
import type { Person } from "./friendStrength.ts";
import { weekTogether } from "./friendWeekTogether.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

const LATEST_MAX = 30;
/** The reader's own workouts sent back. */
const OWN_MAX = 5;

/** Enough for a workout most days of the three months a friend's page covers. */
const PAGE_WORKOUTS = 60;
/** The weeks of dots on Friends: this one and the 12 before. */
const DOT_WEEKS = 13;

async function friendsSince(deps: Deps, caller: Caller, ids: readonly AthleteID[]) {
  const rows =
    ids.length === 0
      ? []
      : await deps.db
          .select({ id: friendships.friendId, at: friendships.createdAt })
          .from(friendships)
          .where(and(eq(friendships.athleteId, caller.athleteId), inArray(friendships.friendId, [...ids])));
  return new Map(rows.map((row) => [row.id, row.at]));
}

/** The reader (who sees all of their own) and the given friends, each loaded once. */
async function peopleOf(
  deps: Deps,
  caller: Caller,
  scope: { friendIds: readonly AthleteID[]; recentDays?: number },
): Promise<Person[]> {
  const { friendIds } = scope;
  const [lifters, sharing, since] = await Promise.all([
    loadLifters(deps, caller, scope),
    sharingOf(deps, caller, friendIds),
    friendsSince(deps, caller, friendIds),
  ]);
  const everything: FriendSharing = { days: true, workouts: true, strength: true, weights: true };
  return lifters.map((lifter) => ({
    lifter,
    me: lifter.id === caller.athleteId,
    shares: lifter.id === caller.athleteId ? everything : (sharing.get(lifter.id) ?? DEFAULT_SHARING),
    since: since.get(lifter.id) ?? null,
  }));
}

/** The days with a lift in them that make this person's dots, the same days that fill their week. */
function dotDays(lifter: Person["lifter"]): string[] {
  const from = addDays(weekStart(lifter.today), -7 * (DOT_WEEKS - 1));
  return lifter.liftDays.filter((day) => day >= from).toSorted();
}

/** Metres they cover in a usual week, as a head start counts it. */
function usualWeekOf(lifter: Person["lifter"]): number {
  const before = { from: addDays(lifter.today, -USUAL_WEEKS * 7), to: addDays(lifter.today, -1) };
  return Math.round(usualWeek(lifter.moved, before) ?? DEFAULT_WEEK_METRES);
}

function friendOf(person: Person): Friend {
  return {
    athlete_id: person.lifter.id,
    display_name: person.lifter.athlete.display_name,
    me: person.me,
    friends_since: person.since?.toISOString() ?? null,
    week: person.shares.days ? weekOf(person.lifter) : null,
    lifts: sharesLifts(person.shares) ? liftsToCompare(person.lifter) : [],
    days: person.shares.days ? dotDays(person.lifter) : [],
    usual_week_m: person.shares.days ? usualWeekOf(person.lifter) : null,
  };
}

const shareOfPlan = (friend: Friend): number =>
  friend.week === null ? -1 : friend.week.trained / Math.max(1, friend.week.planned ?? friend.week.trained);

interface Workouts {
  /** Whose workouts to show. */
  readonly people: readonly Person[];
  readonly limit: number;
}

/**
 * Their latest workouts, newest first. The app has no switch for them: one says when they trained,
 * so it goes with Days, and its lifts go with Strength.
 */
function workoutsOf({ people, limit }: Workouts): FriendWorkout[] {
  const heads = people
    .filter((person) => person.shares.workouts && person.shares.days)
    .flatMap((person) => person.lifter.recent.map((head) => ({ person, head })))
    .toSorted((a, b) => b.head.localDate.localeCompare(a.head.localDate))
    .slice(0, limit);
  return heads.map(({ person, head }) => {
    // This session's own lifts: a walk on the day of a workout shows only the walk.
    const done = person.shares.strength || head.outingMetres !== null ? person.lifter.lifts.get(head.id) : undefined;
    const lifts = (done ?? []).map((lift) => ({
      exercise_id: lift.exercise_id,
      top_set: person.shares.weights && showsLoad(lift.exercise_id) ? topSetOf(lift.top_set) : null,
      new_best: lift.prs.some((hit) => hit.kind === "e1rm"),
    }));
    return {
      session_id: head.id,
      athlete_id: person.lifter.id,
      display_name: person.lifter.athlete.display_name,
      name: head.name,
      local_date: head.localDate,
      minutes: head.minutes,
      metres: head.outingMetres,
      lifts,
      cheered_by: [],
      cheered: false,
    };
  });
}

/** The Friends tab. With no friends it is empty, and the app shows no tab. */
export async function friendsTab(deps: Deps, caller: Caller): Promise<FriendsTab> {
  const friendIds = await friendIdsOf(deps, caller);
  if (friendIds.length === 0) {
    return { people: [], latest: [], mine: [], week: weekTogether([]), strength: [], gains: [] };
  }
  const people = await peopleOf(deps, caller, { friendIds });
  const [me, ...friends] = people.map(friendOf);
  const own = people.filter((person) => person.me);
  const others = people.filter((person) => !person.me);
  const ordered = friends.toSorted((a, b) => shareOfPlan(b) - shareOfPlan(a));
  return {
    people: me === undefined ? ordered : [me, ...ordered],
    latest: workoutsOf({ people: others, limit: LATEST_MAX }),
    mine: workoutsOf({ people: own, limit: OWN_MAX }),
    week: weekTogether(people),
    strength: strengthOf(people),
    gains: gainsOf(people),
  };
}

const notFriends = (): Failure =>
  failure("not_found", { message: "You're not friends with this lifter.", fix: "Open their friend link to add them." });

/** A friend's page: their week, last month, both levels on each lift you share, every lift they do, and their latest workouts. */
export async function friendPage(deps: Deps, caller: Caller, friendId: AthleteID): Promise<FriendPage | Failure> {
  const friendIds = await friendIdsOf(deps, caller);
  if (!friendIds.includes(friendId)) {
    return notFriends();
  }
  const [[me, friend], rivalry] = await Promise.all([
    peopleOf(deps, caller, { friendIds: [friendId], recentDays: 7 * DOT_WEEKS }),
    rivalryWith(deps, caller, friendId),
  ]);
  if (me === undefined || friend === undefined) {
    return notFriends();
  }
  const month = addDays(`${friend.lifter.today.slice(0, 7)}-01`, -1).slice(0, 7);
  const together = await togetherThisMonth(deps, caller, { friendId, month: me.lifter.today.slice(0, 7) });
  const mine = liftsLogged(me.lifter);
  const theirs = friend.shares.strength ? liftsLogged(friend.lifter) : [];
  return {
    friend: friendOf(friend),
    last_month_days: friend.shares.days ? friend.lifter.days.filter((day) => day.startsWith(month)).length : null,
    lifts: mine
      .filter((id) => theirs.includes(id))
      .map((id) => ({
        exercise_id: id,
        mine: levelOf(me.lifter, id),
        theirs: levelOf(friend.lifter, id),
        my_gain_pct: gainOf(me.lifter, id),
        their_gain_pct: gainOf(friend.lifter, id),
        can_race: [me, friend].every((person) => duelStartLb(person.lifter, id, person.lifter.today) !== null),
      })),
    trained: trainedLifts(friend.lifter, friend.shares),
    workouts: workoutsOf({ people: [friend], limit: PAGE_WORKOUTS }),
    ...rivalry,
    runs_together: together,
  };
}
