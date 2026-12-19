// What one lifter's training reads as on the Friends tab (RFC 0030, parts 3
// and 4): days trained this week against days planned, each lift's level and
// 12-week gain, and their latest workouts. Every figure compares a lifter with
// their own plan or their own start, never with someone else's weights.
import { and, desc, eq, gte, isNull } from "drizzle-orm";
import type { Athlete } from "@topset/schema/athlete.ts";
import type { FriendWeek, LiftLevelName } from "@topset/schema/friends.ts";
import type { AthleteID, SessionID } from "@topset/schema/ids.ts";
import { epleyRir } from "@topset/training/e1rm.ts";
import type { Exposure, LiftHistory } from "@topset/training/exposures.ts";
import { LEVEL_LIFTS, liftLevel } from "@topset/training/liftLevel.ts";
import { isRpe, rirFromRpe } from "@topset/training/rpe.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { sessions } from "../db/sessions.ts";
import { userCaller } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { historyOf, loadSessions, prsBySession } from "./history.ts";
import { plannedDays } from "./plan.ts";
import { blockOf } from "./periods.ts";
import { getActiveProgram } from "./programs.ts";
import { readContext } from "./readContext.ts";

/** How far back Latest and a friend's page reach. */
export const LATEST_DAYS = 14;
/** The window a lift's gain is measured over, and that a lift must be logged in to show. */
export const GAIN_DAYS = 84;
/** Sets that earn a level: this recent, at most 10 reps, at RPE 8 or harder. */
const LEVEL_DAYS = 182;
const LEVEL_MAX_REPS = 10;
const LEVEL_MIN_RPE = 8;

export interface WorkoutHead {
  readonly id: SessionID;
  readonly name: string;
  readonly localDate: string;
  readonly minutes: number | null;
}

/** One lifter's training, loaded once for every figure on the tab. */
export interface Lifter {
  readonly id: AthleteID;
  readonly athlete: Athlete;
  readonly today: string;
  readonly history: LiftHistory;
  /** PR kinds by `${sessionId}:${exerciseId}`. */
  readonly prs: ReadonlyMap<string, readonly string[]>;
  /** Distinct days with a finished workout, oldest first. */
  readonly days: readonly string[];
  readonly planned: number | null;
  readonly recent: readonly WorkoutHead[];
}

const minutesOf = (row: { startedAt: Date | null; endedAt: Date | null; pausedS: number }): number | null =>
  row.startedAt === null || row.endedAt === null
    ? null
    : Math.max(0, Math.round((row.endedAt.getTime() - row.startedAt.getTime()) / 60_000 - row.pausedS / 60));

async function recentOf(deps: Deps, id: AthleteID, from: string): Promise<WorkoutHead[]> {
  const rows = await deps.db
    .select({
      id: sessions.id,
      name: sessions.name,
      localDate: sessions.localDate,
      startedAt: sessions.startedAt,
      endedAt: sessions.endedAt,
      pausedS: sessions.pausedS,
    })
    .from(sessions)
    .where(
      and(
        eq(sessions.athleteId, id),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
        gte(sessions.localDate, from),
      ),
    )
    .orderBy(desc(sessions.localDate), desc(sessions.startedAt))
    .limit(30);
  return rows.map((row) => ({ id: row.id, name: row.name, localDate: row.localDate, minutes: minutesOf(row) }));
}

/** Days the lifter's program plans this calendar week, or their usual days a week without one. */
async function plannedThisWeek(deps: Deps, id: AthleteID, context: { athlete: Athlete; today: string }) {
  const active = await getActiveProgram(deps, userCaller(id));
  const block = blockOf(active);
  if (active !== null && block !== null) {
    const from = weekStart(context.today);
    const dates = plannedDays({ version: active.version, block }, { from, to: addDays(from, 6) }).map((d) => d.date);
    const count = new Set(dates).size;
    return count === 0 ? null : count;
  }
  const usual = context.athlete.schedule.days.length;
  return usual === 0 ? null : usual;
}

/**
 * Loads one lifter for the caller's Friends tab: the caller, or a lifter
 * already checked to be their friend. Sharing switches apply after this.
 */
export async function loadLifter(deps: Deps, reader: Caller, id: AthleteID): Promise<Lifter> {
  const caller = id === reader.athleteId ? reader : userCaller(id);
  const context = await readContext(deps, caller);
  const [loaded, planned, recent] = await Promise.all([
    loadSessions(deps, caller, { exerciseIds: null, to: context.today }),
    plannedThisWeek(deps, id, context),
    recentOf(deps, id, addDays(context.today, -LATEST_DAYS)),
  ]);
  const history = historyOf(loaded);
  const days = [...new Set(loaded.map((session) => session.local_date))];
  return {
    id,
    athlete: context.athlete,
    today: context.today,
    history,
    prs: prsBySession(loaded, history),
    days,
    planned,
    recent,
  };
}

export function weekOf(lifter: Lifter): FriendWeek {
  const from = weekStart(lifter.today);
  const trained = lifter.days.filter((day) => day >= from && day <= lifter.today).length;
  return { trained: Math.min(7, trained), planned: lifter.planned };
}

const best = (exposures: readonly Exposure[]): number | null =>
  exposures.reduce<number | null>(
    (top, e) => (e.e1rm_lb !== null && (top === null || e.e1rm_lb > top) ? e.e1rm_lb : top),
    null,
  );

const inSpan = (exposures: readonly Exposure[], from: string, to: string) =>
  exposures.filter((e) => e.local_date >= from && e.local_date <= to);

/** Percent the lift's est. max rose over 12 weeks, to a tenth: the last 4 weeks' best over the best of the 4 weeks before the 12. */
export function gainOf(lifter: Lifter, liftId: string): number | null {
  const exposures = lifter.history.get(liftId) ?? [];
  const now = best(inSpan(exposures, addDays(lifter.today, -27), lifter.today));
  const then = best(inSpan(exposures, addDays(lifter.today, -GAIN_DAYS - 27), addDays(lifter.today, -GAIN_DAYS)));
  return now === null || then === null || then <= 0 ? null : Math.round((now / then - 1) * 1000) / 10;
}

function levelE1rm(lifter: Lifter, liftId: string): number | null {
  let top: number | null = null;
  for (const exposure of inSpan(lifter.history.get(liftId) ?? [], addDays(lifter.today, -LEVEL_DAYS), lifter.today)) {
    for (const set of exposure.sets) {
      if (set.rpe !== null && isRpe(set.rpe) && set.rpe >= LEVEL_MIN_RPE && set.reps <= LEVEL_MAX_REPS) {
        const e1rm = epleyRir(set.load_lb, set.reps, rirFromRpe(set.rpe));
        top = top === null || e1rm > top ? e1rm : top;
      }
    }
  }
  return top;
}

/** The lift's level; null without women's or men's standards chosen, a body weight, or a qualifying set. */
export function levelOf(lifter: Lifter, liftId: string): LiftLevelName | null {
  const { sex, bodyweight_lb: bodyweightLb, birth_year: birthYear } = lifter.athlete;
  const e1rmLb = levelE1rm(lifter, liftId);
  if ((sex !== "female" && sex !== "male") || bodyweightLb === null || e1rmLb === null) {
    return null;
  }
  const age = birthYear === null ? null : Number(lifter.today.slice(0, 4)) - birthYear;
  const scale = sex === "female" ? "women" : "men";
  return liftLevel({ liftId, e1rmLb }, { scale, bodyweightLb, age })?.level ?? null;
}

/** The level lifts this lifter logged in the last 12 weeks. */
export function liftsLogged(lifter: Lifter): string[] {
  const from = addDays(lifter.today, -GAIN_DAYS);
  return LEVEL_LIFTS.filter((id) => (lifter.history.get(id) ?? []).some((e) => e.local_date >= from));
}
