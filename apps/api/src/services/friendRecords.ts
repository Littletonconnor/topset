// Who holds each record among friends over the leaderboard's weeks: the main
// lifts by est. max, pull-ups, the most added to a lift, the fastest mile and
// the longest run or walk. A friend's strength figures need Strength
// on and their weights showing, and a mile or a distance needs Days, as everywhere else.
import type { LeaderBest, LeaderRecord, RecordEntry } from "@topset/schema/friendLeaderboard.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Exposure } from "@topset/training/exposures.ts";
import { fastestMile } from "@topset/training/fastestMile.ts";
import type { RunInput } from "@topset/training/runRecords.ts";
import { gainLbOf, sharedSet } from "./friendFigures.ts";
import { liftsToCompare, showsLoad } from "./friendLifts.ts";
import type { Person } from "./friendStrength.ts";

/** The lifts with a record of their own, in the order the page lists them. */
const RECORD_LIFTS = ["barbell-bench-press", "back-squat", "deadlift", "overhead-press"] as const;
const PULL_UP = "pull-up";
/** New bests listed on the page and behind See all. */
const BESTS_MAX = 40;

const sharesWeights = ({ shares }: Person): boolean => shares.strength && shares.weights;
const sharesCardio = ({ shares }: Person): boolean => shares.days && shares.workouts;

type Best = Omit<RecordEntry, "athlete_id">;
const NO_DETAIL = { set: null, exercise_id: null, local_date: null } as const;

function bestMax(exposures: readonly Exposure[], from: string): Best | null {
  const [top] = exposures
    .filter((e) => e.local_date >= from)
    .flatMap((e) => (e.e1rm_lb === null || e.e1rm_set === null ? [] : [{ value: e.e1rm_lb, set: e.e1rm_set }]))
    .toSorted((a, b) => b.value - a.value);
  return top === undefined ? null : { ...NO_DETAIL, value: top.value, set: sharedSet(top.set) };
}

/** The lift whose est. max rose most in 12 weeks, in pounds. */
function mostAdded({ lifter }: Person): Best | null {
  const [top] = liftsToCompare(lifter)
    .map((id) => ({ id, value: gainLbOf(lifter, id) ?? 0 }))
    .filter(({ value }) => value > 0)
    .toSorted((a, b) => b.value - a.value || a.id.localeCompare(b.id));
  return top === undefined ? null : { ...NO_DETAIL, value: top.value, exercise_id: top.id };
}

function bestMile(runs: readonly RunInput[]): Best | null {
  const [top] = runs
    .flatMap((run) => {
      const seconds = fastestMile([run]);
      return seconds === null ? [] : [{ seconds, day: run.local_date }];
    })
    .toSorted((a, b) => a.seconds - b.seconds || a.day.localeCompare(b.day));
  return top === undefined ? null : { ...NO_DETAIL, value: top.seconds, local_date: top.day };
}

function longestOuting({ lifter }: Person, from: string): Best | null {
  const [top] = lifter.moved
    .filter((day) => day.local_date >= from)
    .toSorted((a, b) => b.metres - a.metres || a.local_date.localeCompare(b.local_date));
  return top === undefined ? null : { ...NO_DETAIL, value: top.metres, local_date: top.local_date };
}

interface Ranking {
  readonly kind: LeaderRecord["kind"];
  readonly exerciseId: string | null;
  readonly shares: (person: Person) => boolean;
  /** Whether they chose to keep it private, as opposed to having nothing to show yet. */
  readonly hides: (person: Person) => boolean;
  readonly best: (person: Person) => Best | null;
}

/** One record, or nothing when nobody holds it. */
function ranked(people: readonly Person[], { kind, exerciseId, shares, hides, best }: Ranking): LeaderRecord[] {
  const entries = people.filter(shares).flatMap((person) => {
    const own = best(person);
    return own === null ? [] : [{ athlete_id: person.lifter.id, ...own }];
  });
  const way = kind === "fastest_mile" ? 1 : -1;
  return entries.length === 0
    ? []
    : [
        {
          kind,
          exercise_id: exerciseId,
          entries: entries.toSorted((a, b) => way * (a.value - b.value)),
          private: people.filter(hides).map((person) => person.lifter.id),
        },
      ];
}

/** Every record someone holds, strength first. */
export function recordsOf(
  people: readonly Person[],
  scope: { from: string; runs: ReadonlyMap<AthleteID, readonly RunInput[]> },
): LeaderRecord[] {
  const { from, runs } = scope;
  const strength = { exerciseId: null, shares: sharesWeights, hides: ({ shares }: Person) => !shares.strength };
  const cardio = { exerciseId: null, shares: sharesCardio, hides: (person: Person) => !sharesCardio(person) };
  const lift = (exerciseId: string): Ranking => ({
    ...strength,
    kind: "lift",
    exerciseId,
    best: ({ lifter }) => bestMax(lifter.history.get(exerciseId) ?? [], from),
  });
  const rankings: Ranking[] = [
    ...RECORD_LIFTS.map(lift),
    {
      ...strength,
      kind: "pull_ups",
      best: ({ lifter }) => {
        const reps = lifter.unloadedReps(PULL_UP, from);
        return reps === null ? null : { ...NO_DETAIL, value: reps };
      },
    },
    { ...strength, kind: "most_added", best: mostAdded },
    { ...cardio, kind: "fastest_mile", best: ({ lifter }) => bestMile(runs.get(lifter.id) ?? []) },
    { ...cardio, kind: "longest_outing", best: (person) => longestOuting(person, from) },
  ];
  return rankings.flatMap((ranking) => ranked(people, ranking));
}

/** A lift's new bests from a day on, each with the best it beat. */
function bestsOn(exposures: readonly Exposure[], from: string): Omit<LeaderBest, "athlete_id">[] {
  let was = 0;
  return exposures.flatMap((e) => {
    const before = was;
    was = Math.max(was, e.e1rm_lb ?? 0);
    const isNew = e.local_date >= from && e.prs.some((hit) => hit.kind === "e1rm");
    return isNew && e.e1rm_lb !== null
      ? [{ exercise_id: e.exercise_id, local_date: e.local_date, e1rm_lb: e.e1rm_lb, was_lb: before }]
      : [];
  });
}

/** Everyone's latest new bests on weighted lifts, newest first. */
export function latestBests(people: readonly Person[], from: string): LeaderBest[] {
  return people
    .filter((person) => sharesWeights(person) && sharesCardio(person))
    .flatMap(({ lifter }) =>
      [...lifter.history]
        .filter(([id]) => showsLoad(id))
        .flatMap(([, exposures]) => bestsOn(exposures, from))
        .map((best) => Object.assign(best, { athlete_id: lifter.id })),
    )
    .toSorted((a, b) => b.local_date.localeCompare(a.local_date) || b.e1rm_lb - a.e1rm_lb)
    .slice(0, BESTS_MAX);
}
