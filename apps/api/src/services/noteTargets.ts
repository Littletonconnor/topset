// What an AI note can hang on, checked before it is written: one of the
// lifter's sessions or programs, a catalog exercise, a day of the active
// program, or the lifter. Each resolves to the label the app shows.
import { and, eq, isNull } from "drizzle-orm";
import type { NoteTarget } from "@topset/schema/notes.ts";
import { ProgramID, SessionID } from "@topset/schema/ids.ts";
import { sessions } from "../db/sessions.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById, unknownExercise } from "./catalog.ts";
import { shortDate } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { getActiveProgram, loadProgram } from "./programs.ts";

const missing = (target: NoteTarget, fix: string): Failure =>
  failure("not_found", { message: `No ${target.type} with id "${target.id}".`, fix });

async function sessionLabel(deps: Deps, caller: Caller, target: NoteTarget): Promise<string | Failure> {
  const id = SessionID.safeParse(target.id);
  if (!id.success) {
    return missing(target, "Use a session id from get_sessions.");
  }
  const [row] = await deps.db
    .select({ name: sessions.name, date: sessions.localDate })
    .from(sessions)
    .where(and(eq(sessions.athleteId, caller.athleteId), eq(sessions.id, id.data), isNull(sessions.deletedAt)));
  return row === undefined
    ? missing(target, "Use a session id from get_sessions.")
    : `Session · ${row.name}, ${shortDate(row.date)}`;
}

async function programLabel(deps: Deps, caller: Caller, target: NoteTarget): Promise<string | Failure> {
  const id = ProgramID.safeParse(target.id);
  const found = id.success ? await loadProgram(deps.db, caller, id.data) : null;
  return found === null ? missing(target, "Use the program id from get_program.") : `Program · ${found.program.name}`;
}

async function dayLabel(deps: Deps, caller: Caller, target: NoteTarget): Promise<string | Failure> {
  const active = await getActiveProgram(deps, caller);
  const day = active?.version.days.find((d) => d.day_key === target.id);
  return day === undefined
    ? missing(target, "Use a day_key of the active program from get_program.")
    : `Day · ${day.name}`;
}

/** The label for a note's target, or why it can't take one. */
export async function noteTargetLabel(deps: Deps, caller: Caller, target: NoteTarget): Promise<string | Failure> {
  switch (target.type) {
    case "session": {
      return sessionLabel(deps, caller, target);
    }
    case "program": {
      return programLabel(deps, caller, target);
    }
    case "day": {
      return dayLabel(deps, caller, target);
    }
    case "exercise": {
      const exercise = exerciseById(target.id);
      return exercise === undefined ? unknownExercise(target.id) : `Exercise · ${exercise.name}`;
    }
    case "athlete": {
      return target.id === caller.athleteId ? "You" : missing(target, "Use the athlete id from get_athlete.");
    }
  }
}
