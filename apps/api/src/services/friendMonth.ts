// Friends in the month: last calendar month for the reader
// and each friend, each friend's figures through their own sharing switches,
// and three awards. Every figure compares a lifter with their own plan or
// their own earlier lifting. MCP never calls this file.
import { MonthAwardKind } from "@topset/schema/friendMonth.ts";
import type { FriendsMonth, MonthAward, MonthPerson } from "@topset/schema/friendMonth.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import type { FriendSharing } from "@topset/schema/friends.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import type { Lifter } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";
import { plannedIn } from "./friendPlan.ts";
import { friendIdsOf, sharingOf } from "./friendships.ts";

/** How far before the month a lift's earlier best is looked for. */
const BEFORE_DAYS = 91;

/** The calendar month before `today`'s: "2026-11" with its first and last days. */
export function lastMonth(today: string): { month: string; from: string; to: string } {
  const to = addDays(`${today.slice(0, 7)}-01`, -1);
  const month = to.slice(0, 7);
  return { month, from: `${month}-01`, to };
}

const bestIn = (exposures: readonly Exposure[], from: string, to: string): number | null =>
  exposures
    .filter((e) => e.local_date >= from && e.local_date <= to && e.e1rm_lb !== null)
    .reduce<number | null>((top, e) => Math.max(top ?? 0, e.e1rm_lb ?? 0), null);

/** Mean percent each lift's best in the month moved on its best in the 3 months before, to a tenth. */
export function strengthMoved(lifter: Lifter, span: { from: string; to: string }): number | null {
  const gains = [...lifter.history.values()].flatMap((exposures) => {
    const now = bestIn(exposures, span.from, span.to);
    const then = bestIn(exposures, addDays(span.from, -BEFORE_DAYS), addDays(span.from, -1));
    return now === null || then === null || then <= 0 ? [] : [now / then - 1];
  });
  return gains.length === 0 ? null : Math.round((gains.reduce((a, b) => a + b, 0) / gains.length) * 1000) / 10;
}

/** New est. max bests set in the month, one per lift per day. */
export function newBestsIn(lifter: Lifter, span: { from: string; to: string }): number {
  return [...lifter.history.values()]
    .flat()
    .filter((e) => e.local_date >= span.from && e.local_date <= span.to && e.prs.some((hit) => hit.kind === "e1rm"))
    .length;
}

function personOf(lifter: Lifter, view: { me: boolean; shares: FriendSharing; from: string; to: string }): MonthPerson {
  const { shares } = view;
  const days = lifter.days.filter((day) => day >= view.from && day <= view.to).length;
  return {
    athlete_id: lifter.id,
    display_name: lifter.athlete.display_name,
    me: view.me,
    days: shares.days ? days : null,
    planned: shares.days ? plannedIn(lifter.plan, view) : null,
    strength_pct: shares.strength ? strengthMoved(lifter, view) : null,
    new_bests: shares.workouts && shares.strength ? newBestsIn(lifter, view) : null,
  };
}

/** Share of plan done, capped at all of it; days break a tie. Null without a plan or a day. */
const consistency = (person: MonthPerson): number | null =>
  person.days === null || person.planned === null || person.days === 0
    ? null
    : Math.min(1, person.days / person.planned) * 100 + person.days / 100;

const SCORES: Readonly<Record<MonthAwardKind, (person: MonthPerson) => number | null>> = {
  consistent: consistency,
  strength: (person) => (person.strength_pct !== null && person.strength_pct > 0 ? person.strength_pct : null),
  bests: (person) => (person.new_bests !== null && person.new_bests > 0 ? person.new_bests : null),
};

/** Each award to the lifters with the top score; none when nobody scored. */
export function awardsOf(people: readonly MonthPerson[]): MonthAward[] {
  return MonthAwardKind.options.flatMap((kind) => {
    const scored = people.flatMap((person) => {
      const score = SCORES[kind](person);
      return score === null ? [] : [{ person, score }];
    });
    const top = Math.max(...scored.map((entry) => entry.score));
    return scored
      .filter((entry) => entry.score === top)
      .map((entry) => ({ kind, athlete_id: entry.person.athlete_id }));
  });
}

/** Friends in last month. With no friends it is empty, and the phone shows only the lifter's own month. */
export async function friendsMonth(deps: Deps, caller: Caller): Promise<FriendsMonth> {
  const friendIds = await friendIdsOf(deps, caller);
  const [lifters, sharing] = await Promise.all([
    friendIds.length === 0 ? [] : loadLifters(deps, caller, { friendIds }),
    sharingOf(deps, caller, friendIds),
  ]);
  const reader = lifters.find((lifter) => lifter.id === caller.athleteId);
  if (reader === undefined) {
    return { month: lastMonth(deps.now().toISOString().slice(0, 10)).month, people: [], awards: [] };
  }
  const span = lastMonth(reader.today);
  const everything: FriendSharing = { days: true, workouts: true, strength: true, weights: true };
  const people = lifters
    .map((lifter) => {
      const me = lifter.id === caller.athleteId;
      const shares = me ? everything : (sharing.get(lifter.id) ?? DEFAULT_SHARING);
      return personOf(lifter, { me, shares, ...span });
    })
    .toSorted((a, b) => Number(b.me) - Number(a.me) || a.display_name.localeCompare(b.display_name));
  return { month: span.month, people, awards: awardsOf(people) };
}
