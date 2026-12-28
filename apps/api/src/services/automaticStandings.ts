// Where everyone stands in one week or month of a challenge that starts itself,
// among the caller and the friends who have it on, and how a month of it went.
import type { AutomaticKind, AutomaticPeriod } from "@topset/schema/automaticChallenges.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { placesOf, winnersOf } from "@topset/training/automaticStandings.ts";
import { isMonthly, monthOf, periodsIn } from "./automaticPeriods.ts";
import type { Span } from "./automaticPeriods.ts";
import { scoreIn } from "./automaticScores.ts";
import type { Score } from "./automaticScores.ts";
import { countsIn } from "./automaticWorld.ts";
import type { AutomaticWorld } from "./automaticWorld.ts";
import { settledBy } from "./friendChallengeDates.ts";

/** The caller's challenges at a moment. */
export interface View {
  readonly world: AutomaticWorld;
  readonly me: AthleteID;
  readonly now: Date;
}

interface Scored {
  readonly id: AthleteID;
  readonly name: string;
  readonly score: Score;
}

/** Everyone a whole period counts for, the caller first. */
function scoredIn({ world, me }: View, kind: AutomaticKind, period: Span): Scored[] {
  return world.switches
    .filter((row) => row.kind === kind && countsIn(row, period))
    .flatMap(({ athleteId: id }) => {
      const entry = world.entries.get(id);
      return entry === undefined
        ? []
        : [{ id, name: entry.lifter.athlete.display_name, score: scoreIn(entry, kind, period) }];
    })
    .toSorted((a, b) => Number(b.id === me) - Number(a.id === me) || a.name.localeCompare(b.name));
}

/** Who won a period; null while it isn't over for everyone in it, or when it has no result. */
function winnersIn(view: View, kind: AutomaticKind, period: Span): ReadonlySet<AthleteID> | null {
  const scored = scoredIn(view, kind, period);
  const zones = scored.map(({ id }) => view.world.zones.get(id) ?? "UTC");
  if (!scored.some(({ id }) => id === view.me) || !settledBy(period.to, zones, view.now)) {
    return null;
  }
  const won = winnersOf(scored.map((each) => each.score));
  return won === null ? null : new Set(scored.filter((_, i) => won[i] === true).map(({ id }) => id));
}

/** How many of a month's weeks each person has won, from the weeks with a result, up to a day. */
function weeksWon(view: View, kind: AutomaticKind, scope: { month: string; until: string }) {
  const results = periodsIn(kind, scope.month)
    .filter((week) => week.to <= scope.until)
    .flatMap((week) => winnersIn(view, kind, week) ?? []);
  const won = new Map<AthleteID, number>();
  for (const id of results.flatMap((winners) => [...winners])) {
    won.set(id, (won.get(id) ?? 0) + 1);
  }
  return { won, weeks: results.length };
}

/** Everyone in a period, the best first and whoever hasn't trained last. */
export function standingsIn(view: View, kind: AutomaticKind, period: Span): AutomaticPeriod {
  const scored = scoredIn(view, kind, period);
  const places = placesOf(scored.map((each) => each.score));
  const month = isMonthly(kind) ? null : weeksWon(view, kind, { month: monthOf(period), until: period.to });
  return {
    ...period,
    standings: scored
      .map(({ id, name, score }, i) => ({
        athlete_id: id,
        display_name: name,
        me: id === view.me,
        place: places[i] ?? null,
        score: score.score,
        planned: score.planned,
        weeks_won: month?.won.get(id) ?? 0,
      }))
      .toSorted((a, b) => (a.place ?? Infinity) - (b.place ?? Infinity)),
  };
}

/** Whether a period is over and has a result for the caller. */
export const hasResult = (view: View, kind: AutomaticKind, period: Span): boolean =>
  winnersIn(view, kind, period) !== null;

export interface MonthResult {
  readonly won: boolean;
  readonly weeksWon: number | null;
  readonly weeks: number | null;
  readonly score: number | null;
}

/** How a month went for the caller; null while part of it is still to settle. A month with no result isn't won. */
export function monthResult(view: View, kind: AutomaticKind, month: string): MonthResult | null {
  const periods = periodsIn(kind, month);
  const last = periods.at(-1);
  const everyone = [...view.world.zones.values()];
  if (last === undefined || !settledBy(last.to, everyone, view.now)) {
    return null;
  }
  if (isMonthly(kind)) {
    const won = winnersIn(view, kind, last)?.has(view.me) ?? false;
    const mine = scoredIn(view, kind, last).find(({ id }) => id === view.me);
    return { won, weeksWon: null, weeks: null, score: mine?.score.score ?? null };
  }
  const { won, weeks } = weeksWon(view, kind, { month, until: last.to });
  const mine = won.get(view.me) ?? 0;
  return { won: mine > 0 && mine === Math.max(...won.values()), weeksWon: mine, weeks, score: null };
}
