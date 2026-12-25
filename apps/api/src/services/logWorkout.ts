// log_session: a workout done away from the app ("goblet squats at the hotel").
// It lands at once, attributed to the AI, and the lifter can undo it. It counts
// toward the program only when day_key names a day planned on that date.
import type { Session, SessionExercise } from "@topset/schema/log.ts";
import { LogSessionOutput } from "@topset/schema/mcp/writeLog.ts";
import type { LogSessionInput } from "@topset/schema/mcp/writeLog.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { PrKind } from "@topset/training/prs.ts";
import { isSetPart } from "@topset/training/sets.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById, unknownExercise } from "./catalog.ts";
import { recordChange } from "./changes.ts";
import { plural, shortDate } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { historyOf, loadSessions, prsBySession } from "./history.ts";
import type { LoggedSession } from "./history.ts";
import { writeSession } from "./writeSession.ts";
import { blockOf } from "./periods.ts";
import { getActiveProgram } from "./programs.ts";
import { weekdayOf } from "./adjustmentChecks.ts";
import { readContext } from "./readContext.ts";
import { exerciseSetsLine } from "./setMeasures.ts";
import { lintFields } from "./voiceLint.ts";
import { guardedWrite } from "./writeGuard.ts";
import { checkCardio, checkSets } from "./logWorkoutChecks.ts";
import { buildSession, UNPLANNED } from "./logWorkoutSession.ts";
import type { Planned } from "./logWorkoutSession.ts";
import { lifterName } from "./athletes.ts";

type Input = z.infer<typeof LogSessionInput>;
type Output = z.input<typeof LogSessionOutput>;

async function plannedDay(deps: Deps, caller: Caller, input: Input): Promise<Planned> {
  if (input.day_key === undefined) {
    return UNPLANNED;
  }
  const active = await getActiveProgram(deps, caller);
  const day = active?.version.days.find((d) => d.day_key === input.day_key);
  if (active === null || day === undefined) {
    return UNPLANNED;
  }
  if (day.weekday !== null && day.weekday !== weekdayOf(input.date)) {
    return UNPLANNED;
  }
  const week = blockWeek(blockOf(active), input.date);
  if (week === null) {
    return UNPLANNED;
  }
  return { programId: active.program.id, versionId: active.version.id, dayKey: day.day_key, week };
}

/** The PRs this session sets against everything logged up to its date. */
async function sessionPrs(deps: Deps, caller: Caller, session: Session): Promise<PrKind[]> {
  const ids = session.exercises.map((entry) => entry.exercise_id);
  const earlier = await loadSessions(deps, caller, { exerciseIds: ids, to: session.local_date });
  const logged: LoggedSession = {
    id: session.id,
    local_date: session.local_date,
    status: "completed",
    bodyweight_lb: session.bodyweight_lb,
    day_key: session.day_key,
    exercises: session.exercises.map((entry) => ({
      exercise_id: entry.exercise_id,
      slot_key: entry.slot_key,
      sets: entry.sets,
    })),
  };
  const all = [...earlier, logged];
  const prs = prsBySession(all, historyOf(all));
  return [...new Set(ids.flatMap((id) => prs.get(`${session.id}:${id}`) ?? []))];
}

function dateProblem(input: Input, today: string): Failure | null {
  const ago = daysBetween(input.date, today);
  if (ago >= 0 && ago <= 366) {
    return null;
  }
  return failure("invalid_input", {
    message: `${input.date} must be today or earlier, within a year (${addDays(today, -366)} to ${today}).`,
    fix: "Use the date the workout happened.",
  });
}

/** "Hotel gym · 40 min · 6 sets". A mini set or a drop is part of the set before it. */
function sessionDisplay(input: Input, session: Session): string {
  const count = session.exercises.reduce((n, entry) => n + entry.sets.filter((set) => !isSetPart(set)).length, 0);
  const duration = input.duration_min === undefined ? null : `${input.duration_min} min`;
  return [input.name, duration, plural(count, "set")].filter((part) => part !== null).join(" · ");
}

/** "Goblet Squat 70 × 12 @ 8", warm-ups left out. */
function exerciseLine(entry: SessionExercise): string {
  const name = exerciseById(entry.exercise_id)?.name ?? entry.exercise_id;
  return `${name} ${exerciseSetsLine(
    entry.exercise_id,
    entry.sets.filter((set) => set.type !== "warmup"),
  )}`;
}

export async function logWorkout(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const lint = lintFields({ reason: input.reason, note: input.note });
  if (lint !== null) {
    return lint;
  }
  const unknown = input.exercises.find((entry) => exerciseById(entry.exercise_id) === undefined);
  if (unknown !== undefined) {
    return unknownExercise(unknown.exercise_id);
  }
  const context = await readContext(deps, caller);
  const invalid = dateProblem(input, context.today) ?? checkSets(input) ?? checkCardio(input);
  if (invalid !== null) {
    return invalid;
  }
  const planned = await plannedDay(deps, caller, input);
  const session = buildSession(input, { context, planned, now: deps.now() });
  const prs = await sessionPrs(deps, caller, session);
  const display = sessionDisplay(input, session);
  const lines = session.exercises.map(exerciseLine);
  return guardedWrite(deps, caller, {
    output: LogSessionOutput,
    tool: "log_session",
    idempotencyKey: input.idempotency_key,
    input,
    run: async (write): Promise<Output | Failure> => {
      await writeSession(write, session);
      const changeId = await recordChange(write, {
        action: "session.logged",
        entity: { type: "session", id: session.id },
        summary: `${caller.actor.name} logged ${display} on ${shortDate(input.date)}`,
        reason: input.reason,
        after: { session_id: session.id },
        undoable: true,
      });
      return {
        status: "logged",
        change_id: changeId,
        app_link: null,
        message: `Logged as ${input.name} on ${shortDate(input.date)}. ${lifterName(context.athlete, true)} can undo it in the change log.`,
        warnings:
          input.day_key !== undefined && planned.dayKey === null
            ? [`${input.day_key} isn't planned on ${input.date}, so this doesn't count toward the program.`]
            : [],
        session: { id: session.id, display, lines, counts_toward_program: planned.dayKey !== null, prs },
      };
    },
  });
}
