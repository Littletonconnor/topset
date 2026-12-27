// Adherence: what was done against what the program planned. A logged session
// fulfils a planned one when it has the same day_key in the same week, so a
// workout moved from Monday to Tuesday still counts. Weeks are the program's
// when week_from is given, else calendar weeks.
import { didWork, isSetPart } from "./sets.ts";
import type { SessionInput, SetInput } from "./types.ts";
import { blockWeekStart } from "./periods.ts";
import type { BlockInput } from "./periods.ts";
import { weekStart, weekStartFrom } from "./weeks.ts";

/** One planned workout, from the program version in force that week. */
export interface PlannedSessionInput {
  readonly local_date: string;
  readonly day_key: string;
  readonly name: string;
  /** Working sets planned, warm-ups excluded. */
  readonly sets_planned: number;
}

export interface Adherence {
  readonly sessions_done: number;
  readonly sessions_planned: number;
  readonly sets_done: number;
  readonly sets_planned: number;
  /** Sets done ÷ planned, whole percent, at most 100. null with nothing planned. */
  readonly pct: number | null;
  /** "57 of 58 sets (98%)", or "12 sets" with no plan. */
  readonly display: string;
  /** Names of planned sessions that are due and weren't done, in date order. */
  readonly missed: readonly string[];
}

/**
 * One exercise's working sets with work in them. A side-logged row is half,
 * so left + right is one set. A mini set or drop after a set is part of it and
 * adds none; one with no set before it counts as a set of its own.
 */
export function setsDone(sets: readonly SetInput[]): number {
  let done = 0;
  let afterSet = false;
  for (const set of sets) {
    const part = isSetPart(set) && afterSet;
    afterSet ||= set.type !== "warmup" && !isSetPart(set);
    if (set.type === "warmup" || part || !didWork(set)) {
      continue;
    }
    done += set.side === "left" || set.side === "right" ? 0.5 : 1;
  }
  return done;
}

function sessionSets(session: SessionInput): number {
  return session.exercises.reduce((sum, entry) => sum + setsDone(entry.sets), 0);
}

export interface AdherenceInput {
  readonly planned: readonly PlannedSessionInput[];
  readonly sessions: readonly SessionInput[];
  readonly from: string;
  readonly to: string;
  /**
   * Today. A planned day is due once it has passed, or once it's logged, so
   * today's workout isn't called missed before the lifter has trained.
   */
  readonly as_of: string;
  /** The program's first day, so its weeks pair planned and logged days; left out, weeks start Monday. */
  readonly week_from?: string | null;
  /** The program run, whose weeks pair planned and logged days, a resumed one included; wins over week_from. */
  readonly block?: BlockInput | null;
}

const inSpan = (date: string, from: string, to: string): boolean => date >= from && date <= to;
const byDate = <T extends { readonly local_date: string }>(a: T, b: T): number =>
  Number(a.local_date > b.local_date) - Number(a.local_date < b.local_date);

/** Pairs each logged program session with the first open planned session of its week and day. */
function match(
  planned: readonly PlannedSessionInput[],
  sessions: readonly SessionInput[],
  weeks: { readonly weekFrom: string | null; readonly block: BlockInput | null },
): Map<PlannedSessionInput, SessionInput> {
  const { weekFrom, block } = weeks;
  const weekOf = (date: string): string => {
    if (block !== null) {
      return blockWeekStart(block, date);
    }
    return weekFrom === null ? weekStart(date) : weekStartFrom(date, weekFrom);
  };
  const matched = new Map<PlannedSessionInput, SessionInput>();
  for (const session of sessions) {
    const week = weekOf(session.local_date);
    const slot = planned.find((p) => !matched.has(p) && p.day_key === session.day_key && weekOf(p.local_date) === week);
    if (slot !== undefined) {
      matched.set(slot, session);
    }
  }
  return matched;
}

const isCompleted = (s: SessionInput): boolean => (s.status ?? "completed") === "completed";

const setsText = (count: number): string => (count === 1 ? "1 set" : `${count} sets`);

/** No plan in the span (no program, or an off week): everything logged counts as done. */
function unplanned(logged: readonly SessionInput[]): Adherence {
  const done = Math.round(logged.reduce((sum, s) => sum + sessionSets(s), 0));
  const base = { sessions_planned: 0, sets_planned: 0, pct: null, missed: [] };
  return { ...base, sessions_done: logged.length, sets_done: done, display: setsText(done) };
}

/**
 * Sessions and sets done against planned for a span. Sets count only in
 * sessions that fulfilled a planned one, so an extra ad-hoc workout can't
 * hide a missed day.
 */
export function adherence(input: AdherenceInput): Adherence {
  const { planned, sessions, from, to, as_of, week_from = null, block = null } = input;
  const plan = planned.filter((p) => inSpan(p.local_date, from, to)).toSorted(byDate);
  const logged = sessions.filter((s) => isCompleted(s) && inSpan(s.local_date, from, to)).toSorted(byDate);
  if (plan.length === 0) {
    return unplanned(logged);
  }
  const matched = match(
    plan,
    logged.filter((s) => (s.day_key ?? null) !== null),
    { weekFrom: week_from, block },
  );
  const due = plan.filter((p) => matched.has(p) || p.local_date < as_of);
  let setsPlanned = 0;
  let done = 0;
  for (const p of due) {
    setsPlanned += p.sets_planned;
    const session = matched.get(p);
    if (session !== undefined) {
      done += sessionSets(session);
    }
  }
  const setsDoneWhole = Math.round(done);
  const pct =
    setsPlanned === 0 ? null : Math.min(100, Math.floor((200 * setsDoneWhole + setsPlanned) / (2 * setsPlanned)));
  return {
    sessions_done: matched.size,
    sessions_planned: due.length,
    sets_done: setsDoneWhole,
    sets_planned: setsPlanned,
    pct,
    display: pct === null ? setsText(setsDoneWhole) : `${setsDoneWhole} of ${setsPlanned} sets (${pct}%)`,
    missed: due.filter((p) => !matched.has(p)).map((p) => p.name),
  };
}
