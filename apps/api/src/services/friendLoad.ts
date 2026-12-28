// Loads the caller and their friends for the Friends tab in a fixed number of
// queries, however many friends there are: profiles, latest weigh-ins, active
// programs and the last two weeks' workouts, each one query across every
// lifter, and six months of sets only when they changed (friendSessions.ts). Callers pass only lifters checked to be friends.
import { and, desc, eq, gte, inArray, isNull } from "drizzle-orm";
import type { AthleteID, ExerciseID } from "@topset/schema/ids.ts";
import { LEVEL_DAYS } from "@topset/training/liftStrength.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { metrics } from "../db/metrics.ts";
import { programVersions, programs } from "../db/programs.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { LATEST_DAYS } from "./friendFigures.ts";
import type { Lifter, WorkoutHead } from "./friendFigures.ts";
import { effortsOf } from "./friendEfforts.ts";
import { plannedIn } from "./friendPlan.ts";
import { keptSessions } from "./friendSessions.ts";
import { countedIn, trainingFrom, trainingOf } from "./friendTraining.ts";
import type { Counted, FriendTraining } from "./friendTraining.ts";
import { loadFriendSessions } from "./history.ts";
import { localDate } from "./periods.ts";
import { toProgram, toVersion } from "./programs.ts";

/** Workouts kept per lifter. */
const RECENT_MAX = 180;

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
      programId: sessions.programId,
      dayKey: sessions.dayKey,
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
  const byLifter = new Map<AthleteID, Omit<WorkoutHead, "outingMetres" | "lifted">[]>();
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
        endedAt: row.endedAt,
        programId: row.programId,
        dayKey: row.dayKey,
      });
    }
  }
  return byLifter;
}

interface LoadScope {
  readonly friendIds: readonly AthleteID[];
  readonly appOnly?: boolean;
  /** Only these lifts' sets, when that is all the caller reads: every other figure then covers them alone. */
  readonly exerciseIds?: readonly ExerciseID[];
  /** How many days back each lifter's workouts go; two weeks unless a friend's page asks for more. */
  readonly recentDays?: number;
}

/** Reads six months of the lifters' sets, and answers what each one's come to in the days that count. */
async function trainingFor(
  deps: Deps,
  caller: Caller,
  scope: LoadScope & { readonly from: string; readonly to: string },
): Promise<(id: AthleteID, days: Omit<Counted, "appOnly">) => FriendTraining> {
  const { friendIds, exerciseIds, from, to, appOnly = false } = scope;
  if (exerciseIds === undefined) {
    const kept = await keptSessions(deps, caller, { friendIds, from, to });
    return (id, days) => trainingOf(kept.get(id) ?? [], { ...days, appOnly });
  }
  const read = await loadFriendSessions(deps, caller, { friendIds, own: true, exerciseIds, from, to });
  return (id, days) => trainingFrom(countedIn(read.get(id) ?? [], { ...days, appOnly }));
}

/** The caller first, then each friend still on Topset, with every figure the tab draws from. */
export async function loadLifters(deps: Deps, caller: Caller, scope: LoadScope): Promise<Lifter[]> {
  const { friendIds, recentDays = LATEST_DAYS } = scope;
  const now = deps.now();
  // Everyone's today is within a day of UTC's, so nothing waits on their time zones: read a day wide, trim below.
  const utc = localDate(now, "UTC");
  const [profiles, trainingIn, active, recent] = await Promise.all([
    profilesOf(deps, caller, friendIds),
    trainingFor(deps, caller, { ...scope, from: addDays(utc, -LEVEL_DAYS - 1), to: addDays(utc, 1) }),
    activeOf(deps, caller, friendIds),
    recentOf(deps, caller, { friendIds, from: addDays(utc, -recentDays - 1) }),
  ]);
  const todays = new Map(profiles.map(({ row }) => [row.id, localDate(now, row.tz)]));
  const earliest = [...todays.values()].toSorted()[0] ?? utc;
  const historyFrom = addDays(earliest, -LEVEL_DAYS);
  const latestFrom = addDays(earliest, -recentDays);
  const isCaller = (entry: (typeof profiles)[number]) => entry.row.id === caller.athleteId;
  const ordered = [...profiles.filter(isCaller), ...profiles.filter((entry) => !isCaller(entry))];
  return ordered.map(({ row, bodyweightLb }) => {
    const today = todays.get(row.id) ?? earliest;
    const { own, outings, cardioOnly, ...figures } = trainingIn(row.id, { from: historyFrom, to: today });
    const heads = new Map<string, Pick<WorkoutHead, "startedAt" | "endedAt">>(
      (recent.get(row.id) ?? []).map((head) => [head.id, head]),
    );
    const plan = { active: active.get(row.id) ?? null, usualDays: row.schedule.days.length };
    return Object.assign(figures, {
      id: row.id,
      athlete: { display_name: row.displayName, sex: row.sex, birth_year: row.birthYear, bodyweight_lb: bodyweightLb },
      today,
      efforts: () => effortsOf(own, { heads, lifts: figures.lifts, tz: row.tz }),
      planned: plannedIn(plan, { from: weekStart(today), to: addDays(weekStart(today), 6) }),
      plan,
      recent: (recent.get(row.id) ?? [])
        .filter((head) => head.localDate >= latestFrom && head.localDate <= today)
        .map((head) =>
          Object.assign(head, { outingMetres: outings.get(head.id) ?? null, lifted: !cardioOnly.has(head.id) }),
        ),
    });
  });
}
