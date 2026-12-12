// The three scope prompts: "Adjust today", "Change this exercise" and "Change
// my program". Each takes the same arguments (the lifter's words, and where
// the change goes), so the app's "Ask your AI" link and the chat's prompt menu
// say the same thing. The text is a pure function of its arguments and the
// connection's scopes.
import { hasScope } from "../services/caller.ts";
import type { Caller } from "../services/caller.ts";
import { exerciseById } from "../services/catalog.ts";

export interface EditPromptArgs {
  readonly note?: string | undefined;
  readonly date?: string | undefined;
  readonly program_id?: string | undefined;
  readonly day_key?: string | undefined;
  readonly exercise_id?: string | undefined;
}

const given = (value: string | undefined): string | null =>
  value === undefined || value.trim() === "" ? null : value.trim();

/** ` I said: "zero sleep".`, or nothing. */
function said(args: EditPromptArgs): string {
  const note = given(args.note);
  return note === null ? " Ask me what happened before you change anything." : ` In my words: "${note}".`;
}

const dayOf = (args: EditPromptArgs): string => given(args.date) ?? "today";

/** "Day lower-a of program prg_…", for the tool arguments the AI passes back. */
function where(args: EditPromptArgs): string {
  const parts = [
    given(args.day_key) === null ? null : `day_key ${given(args.day_key)}`,
    given(args.program_id) === null ? null : `program_id ${given(args.program_id)}`,
  ].filter((part) => part !== null);
  return parts.length === 0 ? "" : ` Use ${parts.join(" and ")}.`;
}

function exerciseNamed(args: EditPromptArgs): string {
  const id = given(args.exercise_id);
  if (id === null) {
    return "an exercise; ask me which if I haven't said";
  }
  const row = exerciseById(id);
  return row === undefined ? id : `${row.name} (${row.id})`;
}

const recovery = (caller: Caller): string =>
  hasScope(caller, "health:read")
    ? " Read get_readiness for 7 days for the sleep and HRV Topset has from Apple Health, and quote it."
    : "";

export function adjustToday(caller: Caller, args: EditPromptArgs): string {
  const day = dayOf(args);
  return `Adjust my session ${day === "today" ? "today" : `on ${day}`}, that day only.${said(args)}

Read get_athlete and get_program.${recovery(caller)}

Then propose one dated change to that session with propose_session_adjustment, date ${day === "today" ? "today's date" : day}.${where(args)} Make it lighter with scale_load and change_sets and no slot_key, make it a rest day with skip_day alone, or move it to another day that week with move_day. Use my words as the reason. Don't change the program for one day.

Tell me what you proposed in two lines, and to review it in the Topset app.`;
}

export function changeExercise(_caller: Caller, args: EditPromptArgs): string {
  const day = dayOf(args);
  return `Change ${exerciseNamed(args)} in my session ${day === "today" ? "today" : `on ${day}`}, that day only.${said(args)}

Read get_program with detail "full" for its slot_key, and get_exercise_progress for the exercise.

Propose it with propose_session_adjustment for that date.${where(args)} Change its load with set_load or scale_load, its sets with change_sets, swap it with swap_exercise and an id from search_exercises, or skip it with skip_exercise. Use my words as the reason. If I want it changed from now on, say so and use propose_program_change instead.

Tell me what you proposed in two lines, and to review it in the Topset app.`;
}

export function changeProgram(_caller: Caller, args: EditPromptArgs): string {
  return `Change my program from next week on.${said(args)}

Read get_athlete, get_program with detail "full", and get_training_summary for last_28_days.${where(args)}

Propose the change with propose_program_change against the version you read. Keep it to what I asked; use exercise ids from search_exercises. If it's about one day or one session only, say so and use propose_session_adjustment instead.

Explain the change in a few lines, and tell me to review it in the Topset app; nothing changes until I accept it.`;
}
