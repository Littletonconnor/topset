// Loads the caller and their friends for the Friends tab in a fixed number of
// queries, however many friends there are: profiles, latest weigh-ins, active
// programs, six months of sets and the last two weeks' workouts, each one
// query across every lifter. Callers pass only lifters checked to be friends.
import { and, desc, eq, gte, inArray, isNull } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { RunDay } from "@topset/training/milesScore.ts";
import { isRun, isWalk } from "@topset/training/runRecords.ts";
import { addDays, daysBetween, weekStart } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { metrics } from "../db/metrics.ts";
import { programVersions, programs } from "../db/programs.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { LATEST_DAYS, LEVEL_DAYS } from "./friendFigures.ts";
import type { Lifter, PlanSource, WorkoutHead } from "./friendFigures.ts";
import { historyOf, liftsBySession, loadFriendSessions } from "./history.ts";
import type { LoggedSession } from "./history.ts";
import { blockOf, localDate } from "./periods.ts";
import { plannedDays } from "./plan.ts";
import { toProgram, toVersion } from "./programs.ts";

/** Workouts kept per lifter for Latest. */
const RECENT_MAX = 30;

const minutesOf = (row: { startedAt: Date | null; endedAt: Date | null; pausedS: number }): number | null =>
  row.startedAt === null || row.endedAt === null
    ? null
    : Math.max(0, Math.round((row.endedAt.getTime() - row.startedAt.getTime()) / 60_000 - row.pausedS / 60));

const everyone = (caller: Caller, friendIds: readonly AthleteID[]) => [caller.athleteId, ...friendIds];

async function profilesOf(deps: Deps, caller: Caller, friendIds: readonly AthleteID[]) {
  const ids = everyone(caller, friendIds);
  const [rows, weighed] = await Promise.all([
    deps.db
      .select()
      .from(athletes)
      .where(and(inArray(athletes.id, ids), isNull(athletes.deletedAt))),
    deps.db
      .selectDistinctOn([metrics.athleteId], { id: metrics.athleteId, value: metrics.value })
      .from(metrics)
      .where(and(inArray(metrics.athleteId, ids), eq(metrics.type, "bodyweight_lb"), isNull(metrics.deletedAt)))
      .orderBy(metrics.athleteId, desc(metrics.measuredAt)),
  ]);
  const weights = new Map(weighed.map((row) => [row.id, row.value]));
  return rows.map((row) => ({ row, bodyweightLb: weights.get(row.id) ?? row.bodyweightLb }));
}

async function activeOf(deps: Deps, caller: Caller, friendIds: readonly AthleteID[]) {
  const rows = await deps.db
    .select()
    .from(programs)
    .innerJoin(
      programVersions,
      and(eq(programVersions.athleteId, programs.athleteId), eq(programVersions.id, programs.currentVersionId)),
    )
    .where(
      and(
        inArray(programs.athleteId, everyone(caller, friendIds)),
        eq(programs.status, "active"),
        isNull(programs.deletedAt),
      ),
    );
  return new Map(
    rows.map((row) => [
      row.programs.athleteId,
      { program: toProgram(row.programs), version: toVersion(row.program_versions) },
    ]),
  );
}

async function recentOf(deps: Deps, caller: Caller, scope: { friendIds: readonly AthleteID[]; from: string }) {
  const rows = await deps.db
    .select({
      athleteId: sessions.athleteId,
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
        inArray(sessions.athleteId, everyone(caller, scope.friendIds)),
        eq(sessions.status, "completed"),
        isNull(sessions.deletedAt),
        gte(sessions.localDate, scope.from),
      ),
    )
    .orderBy(desc(sessions.localDate), desc(sessions.startedAt));
  const byLifter = new Map<AthleteID, Omit<WorkoutHead, "outingMetres">[]>();
  for (const row of rows) {
    const heads = byLifter.get(row.athleteId) ?? [];
    byLifter.set(row.athleteId, heads);
    if (heads.length < RECENT_MAX) {
      heads.push({
        id: row.id,
        name: row.name,
        localDate: row.localDate,
        minutes: minutesOf(row),
        startedAt: row.startedAt,
      });
    }
  }
  return byLifter;
}

/** Days planned in a span, or the usual days a week cut to its length; null with neither. */
export function plannedIn(plan: PlanSource, span: { from: string; to: string }): number | null {
  const block = blockOf(plan.active);
  if (plan.active !== null && block !== null) {
    const days = plannedDays({ version: plan.active.version, block }, span);
    // On any days every session sits on its week's first day, so count sessions, not dates.
    const count = plan.active.version.schedule === "any_days" ? days.length : new Set(days.map((d) => d.date)).size;
    if (count > 0) {
      return count;
    }
  }
  const usual = Math.round((plan.usualDays * (daysBetween(span.from, span.to) + 1)) / 7);
  return plan.usualDays === 0 ? null : Math.max(1, usual);
}

const isOuting = (exerciseId: string): boolean => isRun(exerciseId) || isWalk(exerciseId);

/** The day and distance of each exercise `counts` picks: its working sets. */
function runsOf(logged: readonly LoggedSession[], counts: (exerciseId: string) => boolean): RunDay[] {
  return logged.flatMap((session) =>
    session.exercises
      .filter((entry) => counts(entry.exercise_id))
      .map((entry) => ({
        local_date: session.local_date,
        metres: entry.sets.reduce((sum, set) => sum + (set.type === "warmup" ? 0 : (set.distance_m ?? 0)), 0),
      }))
      .filter((run) => run.metres > 0),
  );
}

/** The caller first, then each friend still on Topset, with every figure the tab draws from. */
export async function loadLifters(
  deps: Deps,
  caller: Caller,
  scope: { readonly friendIds: readonly AthleteID[]; readonly appOnly?: boolean },
): Promise<Lifter[]> {
  const { friendIds } = scope;
  const now = deps.now();
  // Everyone's today is within a day of UTC's, so nothing waits on their time zones: read a day wide, trim below.
  const utc = localDate(now, "UTC");
  const [profiles, loaded, active, recent] = await Promise.all([
    profilesOf(deps, caller, friendIds),
    loadFriendSessions(deps, caller, {
      friendIds,
      exerciseIds: null,
      from: addDays(utc, -LEVEL_DAYS - 1),
      to: addDays(utc, 1),
      appOnly: scope.appOnly ?? false,
    }),
    activeOf(deps, caller, friendIds),
    recentOf(deps, caller, { friendIds, from: addDays(utc, -LATEST_DAYS - 1) }),
  ]);
  const todays = new Map(profiles.map(({ row }) => [row.id, localDate(now, row.tz)]));
  const earliest = [...todays.values()].toSorted()[0] ?? utc;
  const historyFrom = addDays(earliest, -LEVEL_DAYS);
  const latestFrom = addDays(earliest, -LATEST_DAYS);
  const isCaller = (entry: (typeof profiles)[number]) => entry.row.id === caller.athleteId;
  const ordered = [...profiles.filter(isCaller), ...profiles.filter((entry) => !isCaller(entry))];
  return ordered.map(({ row, bodyweightLb }) => {
    const today = todays.get(row.id) ?? earliest;
    const own = (loaded.get(row.id) ?? []).filter(
      (session) => session.local_date >= historyFrom && session.local_date <= today,
    );
    const lifting = own.filter((session) => session.exercises.some((entry) => !isOuting(entry.exercise_id)));
    const outings = new Map<string, number>(
      own
        .filter((session) => !lifting.includes(session))
        .map((session) => [session.id, runsOf([session], isOuting).reduce((sum, run) => sum + run.metres, 0)]),
    );
    const history = historyOf(own);
    const plan = { active: active.get(row.id) ?? null, usualDays: row.schedule.days.length };
    return {
      id: row.id,
      athlete: { display_name: row.displayName, sex: row.sex, birth_year: row.birthYear, bodyweight_lb: bodyweightLb },
      today,
      history,
      lifts: liftsBySession(own, history),
      days: [...new Set(own.map((session) => session.local_date))],
      liftDays: [...new Set(lifting.map((session) => session.local_date))],
      moved: runsOf(own, isOuting),
      runs: runsOf(own, isRun),
      planned: plannedIn(plan, { from: weekStart(today), to: addDays(weekStart(today), 6) }),
      plan,
      recent: (recent.get(row.id) ?? [])
        .filter((head) => head.localDate >= latestFrom && head.localDate <= today)
        .map((head) => Object.assign(head, { outingMetres: outings.get(head.id) ?? null })),
    };
  });
}
