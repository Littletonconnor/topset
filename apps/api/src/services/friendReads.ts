// The Friends tab and a friend's page (RFC 0030, part 3). Each friend's
// figures pass through their own sharing switches here, the one place a
// lifter's training reaches another lifter. MCP never calls this file.
import { and, eq, inArray } from "drizzle-orm";
import type { Friend, FriendPage, FriendSharing, FriendsTab, FriendWorkout } from "@topset/schema/friends.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { isRpe } from "@topset/training/rpe.ts";
import { addDays } from "@topset/training/weeks.ts";
import { friendships } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { togetherThisMonth } from "./ranWithTotals.ts";
import { rivalryWith } from "./friendChallengeResults.ts";
import { cheerKey, cheersOn } from "./friendCheers.ts";
import { levelOf, liftsLogged, weekOf } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";
import { friendIdsOf, sharingOf } from "./friendships.ts";
import { strengthOf } from "./friendStrength.ts";
import type { Person } from "./friendStrength.ts";
import { weekTogether } from "./friendWeekTogether.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

const LATEST_MAX = 30;
/** The reader's own workouts sent back with their cheers. */
const OWN_MAX = 5;

const topSetOf = (set: Exposure["top_set"]) =>
  set === null
    ? null
    : { load_lb: set.load_lb, reps: set.reps, rpe: set.rpe !== null && isRpe(set.rpe) ? set.rpe : null };
const PAGE_WORKOUTS = 10;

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
async function peopleOf(deps: Deps, caller: Caller, friendIds: readonly AthleteID[]): Promise<Person[]> {
  const [lifters, sharing, since] = await Promise.all([
    loadLifters(deps, caller, { friendIds }),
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

function friendOf(person: Person): Friend {
  return {
    athlete_id: person.lifter.id,
    display_name: person.lifter.athlete.display_name,
    me: person.me,
    friends_since: person.since?.toISOString() ?? null,
    week: person.shares.days ? weekOf(person.lifter) : null,
  };
}

const shareOfPlan = (friend: Friend): number =>
  friend.week === null ? -1 : friend.week.trained / Math.max(1, friend.week.planned ?? friend.week.trained);

interface Workouts {
  /** Whose workouts to show. */
  readonly people: readonly Person[];
  readonly limit: number;
  /** Every friend of the reader: only their cheers show. */
  readonly friendIds: readonly AthleteID[];
}

/** Their latest workouts, newest first, with the cheers of the reader and their friends. */
async function workoutsOf(deps: Deps, caller: Caller, shown: Workouts): Promise<FriendWorkout[]> {
  const { people, limit } = shown;
  const heads = people
    .filter((person) => person.shares.workouts)
    .flatMap((person) => person.lifter.recent.map((head) => ({ person, head })))
    .toSorted((a, b) => b.head.localDate.localeCompare(a.head.localDate))
    .slice(0, limit);
  const targets = heads.map(({ person, head }) => ({ owner: person.lifter.id, sessionId: head.id }));
  const cheered = await cheersOn(deps, caller, { targets, visible: new Set(shown.friendIds) });
  const reader = caller.athleteId;
  return heads.map(({ person, head }) => {
    const by = cheered.get(cheerKey({ owner: person.lifter.id, sessionId: head.id })) ?? [];
    const lifts = [...person.lifter.history.entries()].flatMap(([exerciseId, exposures]) =>
      exposures
        .filter((e) => e.local_date === head.localDate)
        .slice(0, 1)
        .map((e) => ({
          exercise_id: exerciseId,
          top_set: person.shares.weights ? topSetOf(e.top_set) : null,
          new_best: (person.lifter.prs.get(`${head.id}:${exerciseId}`) ?? []).includes("e1rm"),
        })),
    );
    return {
      session_id: head.id,
      athlete_id: person.lifter.id,
      display_name: person.lifter.athlete.display_name,
      name: head.name,
      local_date: head.localDate,
      minutes: head.minutes,
      metres: head.outingMetres,
      lifts,
      cheered_by: by,
      cheered: by.some((cheerer) => cheerer.athlete_id === reader),
    };
  });
}

/** The Friends tab. With no friends it is empty, and the app shows no tab. */
export async function friendsTab(deps: Deps, caller: Caller): Promise<FriendsTab> {
  const friendIds = await friendIdsOf(deps, caller);
  if (friendIds.length === 0) {
    return { people: [], latest: [], mine: [], week: weekTogether([]), strength: [] };
  }
  const people = await peopleOf(deps, caller, friendIds);
  const [me, ...friends] = people.map(friendOf);
  const own = people.filter((person) => person.me);
  const others = people.filter((person) => !person.me);
  const [latest, mine] = await Promise.all([
    workoutsOf(deps, caller, { people: others, limit: LATEST_MAX, friendIds }),
    workoutsOf(deps, caller, { people: own, limit: OWN_MAX, friendIds }),
  ]);
  const ordered = friends.toSorted((a, b) => shareOfPlan(b) - shareOfPlan(a));
  return {
    people: me === undefined ? ordered : [me, ...ordered],
    latest,
    mine,
    week: weekTogether(people),
    strength: strengthOf(people),
  };
}

const notFriends = (): Failure =>
  failure("not_found", { message: "You're not friends with this lifter.", fix: "Open their friend link to add them." });

/** A friend's page: their week, last month, both levels on each lift you share, and their latest workouts. */
export async function friendPage(deps: Deps, caller: Caller, friendId: AthleteID): Promise<FriendPage | Failure> {
  const friendIds = await friendIdsOf(deps, caller);
  if (!friendIds.includes(friendId)) {
    return notFriends();
  }
  const [[me, friend], rivalry] = await Promise.all([
    peopleOf(deps, caller, [friendId]),
    rivalryWith(deps, caller, friendId),
  ]);
  if (me === undefined || friend === undefined) {
    return notFriends();
  }
  const month = addDays(`${friend.lifter.today.slice(0, 7)}-01`, -1).slice(0, 7);
  const [workouts, together] = await Promise.all([
    workoutsOf(deps, caller, { people: [friend], limit: PAGE_WORKOUTS, friendIds }),
    togetherThisMonth(deps, caller, { friendId, month: me.lifter.today.slice(0, 7) }),
  ]);
  const mine = liftsLogged(me.lifter);
  const theirs = friend.shares.strength ? liftsLogged(friend.lifter) : [];
  return {
    friend: friendOf(friend),
    last_month_days: friend.shares.days ? friend.lifter.days.filter((day) => day.startsWith(month)).length : null,
    lifts: mine
      .filter((id) => theirs.includes(id))
      .map((id) => ({ exercise_id: id, mine: levelOf(me.lifter, id), theirs: levelOf(friend.lifter, id) })),
    workouts,
    ...rivalry,
    runs_together: together,
  };
}
