// Loads the caller and their friends for the Friends tab in a fixed number of
// queries, however many friends there are: profiles, latest weigh-ins, active
// programs, six months of sets and the last two weeks' workouts, each one
// query across every lifter. Callers pass only lifters checked to be friends.
import { and, desc, eq, gte, inArray, isNull } from "drizzle-orm";
import type { AthleteID } from "@topset/schema/ids.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { metrics } from "../db/metrics.ts";
import { programVersions, programs } from "../db/programs.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { LATEST_DAYS, LEVEL_DAYS } from "./friendFigures.ts";
import type { Lifter, WorkoutHead } from "./friendFigures.ts";
import { historyOf, loadFriendSessions, prsBySession } from "./history.ts";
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
  const byLifter = new Map<AthleteID, WorkoutHead[]>();
  for (const row of rows) {
    const heads = byLifter.get(row.athleteId) ?? [];
    if (heads.length < RECENT_MAX) {
      byLifter.set(row.athleteId, [
        ...heads,
        { id: row.id, name: row.name, localDate: row.localDate, minutes: minutesOf(row) },
      ]);
    }
  }
  return byLifter;
}

type Active = Awaited<ReturnType<typeof activeOf>> extends Map<AthleteID, infer A> ? A : never;

/** Days the program plans this calendar week, or the usual days a week without one. */
function plannedThisWeek(active: Active | undefined, usualDays: number, today: string): number | null {
  const block = blockOf(active ?? null);
  if (active !== undefined && block !== null) {
    const from = weekStart(today);
    const dates = plannedDays({ version: active.version, block }, { from, to: addDays(from, 6) }).map((d) => d.date);
    const count = new Set(dates).size;
    return count === 0 ? null : count;
  }
  return usualDays === 0 ? null : usualDays;
}

/** The caller first, then each friend still on Topset, with every figure the tab draws from. */
export async function loadLifters(deps: Deps, caller: Caller, friendIds: readonly AthleteID[]): Promise<Lifter[]> {
  const profiles = await profilesOf(deps, caller, friendIds);
  const now = deps.now();
  const todays = new Map(profiles.map(({ row }) => [row.id, localDate(now, row.tz)]));
  const earliest = [...todays.values()].toSorted()[0] ?? localDate(now, "UTC");
  const [loaded, active, recent] = await Promise.all([
    loadFriendSessions(deps, caller, {
      friendIds,
      exerciseIds: null,
      from: addDays(earliest, -LEVEL_DAYS),
      to: addDays(earliest, 2),
    }),
    activeOf(deps, caller, friendIds),
    recentOf(deps, caller, { friendIds, from: addDays(earliest, -LATEST_DAYS) }),
  ]);
  const isCaller = (entry: (typeof profiles)[number]) => entry.row.id === caller.athleteId;
  const ordered = [...profiles.filter(isCaller), ...profiles.filter((entry) => !isCaller(entry))];
  return ordered.map(({ row, bodyweightLb }) => {
    const today = todays.get(row.id) ?? earliest;
    const own = (loaded.get(row.id) ?? []).filter((session) => session.local_date <= today);
    const history = historyOf(own);
    return {
      id: row.id,
      athlete: { display_name: row.displayName, sex: row.sex, birth_year: row.birthYear, bodyweight_lb: bodyweightLb },
      today,
      history,
      prs: prsBySession(own, history),
      days: [...new Set(own.map((session) => session.local_date))],
      planned: plannedThisWeek(active.get(row.id), row.schedule.days.length, today),
      recent: (recent.get(row.id) ?? []).filter((head) => head.localDate <= today),
    };
  });
}
