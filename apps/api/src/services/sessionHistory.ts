// get_sessions: workouts newest first, a line per exercise, sets on request, PRs.
import type { ExerciseID, VersionID } from "@topset/schema/ids.ts";
import type { Session, SessionExercise } from "@topset/schema/log.ts";
import type { GetSessionsInput, GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { setE1rm } from "@topset/training/e1rm.ts";
import { isSetPart } from "@topset/training/sets.ts";
import { formatDay } from "@topset/training/display.ts";
import type { Span } from "@topset/training/periods.ts";
import type { PrKind } from "@topset/training/prs.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById, searchCatalog } from "./catalog.ts";
import { exerciseNames } from "./customExercises.ts";
import { datedAdjustments } from "./datedAdjustments.ts";
import { daysAgo, plural } from "./display.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { historyOf, loadSessions, prsBySession } from "./history.ts";
import { periodScope } from "./pastPrograms.ts";
import { prescriptionLine } from "./programSlots.ts";
import { getActiveProgram, versionsById } from "./programs.ts";
import { writtenSlot } from "./programWeeks.ts";
import type { VersionLabel } from "./programs.ts";
import { envelope, readContext } from "./readContext.ts";
import { runLine } from "./runLine.ts";
import { exerciseSetsLine } from "./setMeasures.ts";
import { getSetup } from "./setup.ts";
import type { Setup } from "./setup.ts";
import { decodeCursor, sessionPage } from "./sessionPages.ts";
import { minutesOf, plannedSets } from "./sessionTotals.ts";

type Input = z.output<typeof GetSessionsInput>;
type Output = z.input<typeof GetSessionsOutput>;

/** Exercises shown per session in summary detail; the rest are counted in more_exercises. */
const SUMMARY_EXERCISES = 8;

const working = (entry: SessionExercise) => entry.sets.filter((set) => set.type !== "warmup");
/** Working sets as counted: a rest-pause mini set or a drop is part of the set before it. */
const counted = (entry: SessionExercise) => working(entry).filter((set) => !isSetPart(set));

function setsOf(entry: SessionExercise, session: Session) {
  const exercise = exerciseById(entry.exercise_id);
  return entry.sets.map((set) => ({
    type: set.type,
    load_lb: set.load_lb,
    ...(set.load_in_doubt ? { load_in_doubt: true as const } : {}),
    reps: set.reps,
    rpe: set.rpe,
    duration_s: set.duration_s,
    distance_m: set.distance_m,
    e1rm_lb: exercise === undefined || set.load_in_doubt ? null : setE1rm(set, exercise, session.bodyweight_lb).e1rm_lb,
  }));
}

interface Shaping {
  readonly input: Input;
  /** PR kinds by `${sessionId}:${exerciseId}`. */
  readonly prs: ReadonlyMap<string, readonly PrKind[]>;
  readonly versions: ReadonlyMap<VersionID, VersionLabel>;
  readonly setup: Setup;
  /** With a muscle or exercise filter: the exercises to show. */
  readonly only: ReadonlySet<string> | null;
  /** Display names by exercise id, the lifter's own exercises included. */
  readonly names: ReadonlyMap<string, string>;
}

function prescribedLine(
  entry: SessionExercise,
  { version, week }: { version: VersionLabel | undefined; week: number | null },
  setup: Setup,
): string | null {
  if (entry.prescribed !== null) {
    return entry.prescribed.display;
  }
  const slot = version?.days.flatMap((day) => day.prescriptions).find((p) => p.slot_key === entry.slot_key);
  return slot === undefined ? null : prescriptionLine(writtenSlot(slot, week), exerciseById(slot.exercise_id), setup);
}

function exerciseLine(entry: SessionExercise, session: Session, shaping: Shaping) {
  const version = session.version_id === null ? undefined : shaping.versions.get(session.version_id);
  return {
    exercise: { id: entry.exercise_id, name: shaping.names.get(entry.exercise_id) ?? entry.exercise_id },
    prescribed: prescribedLine(entry, { version, week: session.week }, shaping.setup),
    ...(shaping.input.detail === "sets" ? { sets: setsOf(entry, session) } : {}),
    display: exerciseSetsLine(entry.exercise_id, working(entry)),
    prs: [...(shaping.prs.get(`${session.id}:${entry.exercise_id}`) ?? [])],
    note: entry.note,
    run: runLine(entry, shaping.input.detail === "sets"),
  };
}

function sessionLine(session: Session, today: string, shaping: Shaping) {
  const version = session.version_id === null ? undefined : shaping.versions.get(session.version_id);
  const entries = session.exercises.filter((entry) => shaping.only === null || shaping.only.has(entry.exercise_id));
  const shown = shaping.input.detail === "sets" ? entries : entries.slice(0, SUMMARY_EXERCISES);
  const setsDone = session.exercises.reduce((total, entry) => total + counted(entry).length, 0);
  const minutes = minutesOf(session);
  const planned = plannedSets(session, version);
  const parts = [session.name, minutes === null ? null : `${minutes} min`, plural(setsDone, "set")];
  return {
    id: session.id,
    name: session.name,
    date: session.local_date,
    days_ago: Math.max(0, daysBetween(session.local_date, today)),
    program:
      version === undefined ? null : { name: version.programName, week: session.week ?? 1, version: version.number },
    duration_min: minutes,
    readiness: session.readiness === null || session.readiness.band === "none" ? null : session.readiness.band,
    display: parts.filter((part) => part !== null).join(" · "),
    adherence: planned === null ? null : { sets_done: setsDone, sets_planned: planned },
    exercises: shown.map((entry) => exerciseLine(entry, session, shaping)),
    more_exercises: entries.length - shown.length,
    note: session.note,
  };
}

/** The exercises a filter keeps, or null when there is no filter. */
function filterIds(input: Input): ExerciseID[] | null {
  if (input.exercise_id !== undefined) {
    return [input.exercise_id];
  }
  if (input.muscle === undefined) {
    return null;
  }
  return searchCatalog({ muscle: input.muscle }).map((row) => row.id);
}

function caveatsFor(sessions: readonly Session[]): string[] {
  const sets = sessions.flatMap((s) => s.exercises.flatMap(counted));
  const unrated = sets.filter((set) => set.rpe === null).length;
  return unrated === 0
    ? []
    : [`RPE missing on ${unrated} of ${sets.length} working sets; their e1RMs assume no reps were left.`];
}

/** "Last 28 days (18 Nov – 15 Dec)". */
const spanLabel = (span: Span): string => `${span.label} (${formatDay(span.from)} – ${formatDay(span.to)})`;

function headlineFor(span: Span, page: { total: number; sessions: readonly Session[] }, today: string): string {
  const { total } = page;
  const latest = page.sessions[0];
  if (latest === undefined) {
    return `No workouts logged in ${spanLabel(span)}.`;
  }
  const when = daysAgo(Math.max(0, daysBetween(latest.local_date, today)));
  return `${plural(total, "workout")} in ${spanLabel(span)}; latest ${latest.name}, ${when}.`;
}

const BAD_CURSOR = failure("invalid_input", {
  message: "That cursor is not one this server issued.",
  fix: "Leave out cursor for the first page, or pass next_cursor exactly as returned.",
});

export async function sessionHistory(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const after = input.cursor === undefined ? null : decodeCursor(input.cursor);
  if (input.cursor !== undefined && after === null) {
    return BAD_CURSOR;
  }
  const [context, setup, active] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    getActiveProgram(deps, caller),
  ]);
  const scope = await periodScope(deps, caller, { period: input.period, context, active });
  if (isFailure(scope)) {
    return scope;
  }
  const { found, span } = scope;
  const ids = filterIds(input);
  const { from, to } = span;
  const page = await sessionPage(deps, caller, { from, to, exerciseIds: ids, after, limit: input.limit });
  const exerciseIds = [...new Set(page.sessions.flatMap((s) => s.exercises.map((e) => e.exercise_id)))];
  const withAdjusted = ids === null && after === null;
  const [loaded, versions, names, adjusted] = await Promise.all([
    exerciseIds.length === 0 ? [] : loadSessions(deps, caller, { exerciseIds, to: span.to }),
    versionsById(
      deps,
      caller,
      page.sessions.flatMap((s) => (s.version_id === null ? [] : [s.version_id])),
    ),
    exerciseNames(deps, caller, exerciseIds),
    withAdjusted ? datedAdjustments({ deps, caller }, found, span) : [],
  ]);
  const prs = prsBySession(loaded, historyOf(loaded));
  const shaping = { input, prs, versions, setup, names, only: ids === null ? null : new Set<string>(ids) };
  return {
    ...envelope(context, {
      headline: headlineFor(span, page, context.today),
      caveats: caveatsFor(page.sessions),
      nextCursor: page.nextCursor,
    }),
    sessions: page.sessions.map((session) => sessionLine(session, context.today, shaping)),
    adjusted,
  };
}
