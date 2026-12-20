// The Friends tab and a friend's page (RFC 0030, part 3). Each friend's
// figures pass through their own sharing switches here, the one place a
// lifter's training reaches another lifter. MCP never calls this file.
import { and, eq, inArray } from "drizzle-orm";
import type {
  Friend,
  FriendPage,
  FriendSharing,
  FriendsTab,
  FriendWorkout,
  StrengthBoard,
} from "@topset/schema/friends.ts";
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
import { gainOf, levelOf, liftsLogged, weekOf } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";
import type { Lifter } from "./friendFigures.ts";
import { friendIdsOf, sharingOf } from "./friendships.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

interface Person {
  readonly lifter: Lifter;
  readonly me: boolean;
  readonly shares: FriendSharing;
  readonly since: Date | null;
}

const LATEST_MAX = 30;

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
  /** The reader and the friends whose workouts to show. */
  readonly people: readonly Person[];
  readonly limit: number;
  /** Every friend of the reader: only their cheers show. */
  readonly friendIds: readonly AthleteID[];
}

/** Friends' latest workouts, newest first, with the cheers of the reader and their friends. */
async function workoutsOf(deps: Deps, caller: Caller, shown: Workouts): Promise<FriendWorkout[]> {
  const { people, limit } = shown;
  const heads = people
    .filter((person) => !person.me && person.shares.workouts)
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
      lifts,
      cheered_by: by,
      cheered: by.some((cheerer) => cheerer.athlete_id === reader),
    };
  });
}

function strengthOf(people: readonly Person[]): StrengthBoard[] {
  const sharing = people.filter((person) => person.shares.strength);
  const lifts = [...new Set(sharing.flatMap((person) => liftsLogged(person.lifter)))];
  const order = ["elite", "advanced", "intermediate", "novice", "beginner"];
  return lifts
    .map((exerciseId) => ({
      exercise_id: exerciseId,
      rows: sharing
        .filter((person) => liftsLogged(person.lifter).includes(exerciseId))
        .map((person) => ({
          athlete_id: person.lifter.id,
          display_name: person.lifter.athlete.display_name,
          me: person.me,
          level: levelOf(person.lifter, exerciseId),
          gain_pct: gainOf(person.lifter, exerciseId),
        }))
        .toSorted(
          (a, b) =>
            order.indexOf(a.level ?? "") - order.indexOf(b.level ?? "") || (b.gain_pct ?? 0) - (a.gain_pct ?? 0),
        ),
    }))
    .filter((board) => board.rows.some((row) => !row.me));
}

/** The Friends tab. With no friends it is empty, and the app shows no tab. */
export async function friendsTab(deps: Deps, caller: Caller): Promise<FriendsTab> {
  const friendIds = await friendIdsOf(deps, caller);
  if (friendIds.length === 0) {
    return { people: [], latest: [], strength: [] };
  }
  const people = await peopleOf(deps, caller, friendIds);
  const [me, ...friends] = people.map(friendOf);
  const ordered = friends.toSorted((a, b) => shareOfPlan(b) - shareOfPlan(a));
  return {
    people: me === undefined ? ordered : [me, ...ordered],
    latest: await workoutsOf(deps, caller, { people, limit: LATEST_MAX, friendIds }),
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
  const [me, friend] = await peopleOf(deps, caller, [friendId]);
  if (me === undefined || friend === undefined) {
    return notFriends();
  }
  const month = addDays(`${friend.lifter.today.slice(0, 7)}-01`, -1).slice(0, 7);
  const mine = liftsLogged(me.lifter);
  const theirs = friend.shares.strength ? liftsLogged(friend.lifter) : [];
  return {
    friend: friendOf(friend),
    last_month_days: friend.shares.days ? friend.lifter.days.filter((day) => day.startsWith(month)).length : null,
    lifts: mine
      .filter((id) => theirs.includes(id))
      .map((id) => ({ exercise_id: id, mine: levelOf(me.lifter, id), theirs: levelOf(friend.lifter, id) })),
    workouts: await workoutsOf(deps, caller, { people: [me, friend], limit: PAGE_WORKOUTS, friendIds }),
    ...(await rivalryWith(deps, caller, friendId)),
    runs_together: await togetherThisMonth(deps, caller, { friendId, month: me.lifter.today.slice(0, 7) }),
  };
}
