// Writes down every call the simulation makes into the training math, with
// its answer, in the shapes the shared fixtures use. The edge-case lifters
// run with it on, so the Swift port can replay the very same calls and must
// give the very same numbers.
import type { Calibration } from "../src/calibration/types.ts";
import type { Exposure, NextTargetInput, NextTargetResult } from "../src/progression/types.ts";
import { DEFAULT_GYM, DEFAULT_STEPS } from "../src/types.ts";
import type { GymInput, StepsInput } from "../src/types.ts";
import { daysBetween } from "../src/weeks.ts";
import type { WarmUpSet } from "../src/warmups.ts";

/** Where a call happened: which lifter, which lift, which day. */
export interface At {
  readonly lift: string;
  readonly date: string;
}

export interface Recording {
  readonly lifter: string;
  /** Each lift's sessions, oldest first. A next-target case names how many of them its history holds. */
  readonly sessions: Record<string, Exposure[]>;
  readonly next_target: unknown[];
  readonly set_to_set: unknown[];
  readonly layoff: unknown[];
  readonly off_day: unknown[];
  readonly warmups: unknown[];
  readonly calibration: unknown[];
}

let current: Recording | null = null;
/** Calls already recorded, by kind and input: the same call twice proves nothing more. */
let seen = new Set<string>();

function push(kind: Exclude<keyof Recording, "lifter" | "sessions">, key: unknown, entry: object): void {
  if (current === null) {
    return;
  }
  const id = `${kind}:${JSON.stringify(key)}`;
  if (!seen.has(id)) {
    seen.add(id);
    current[kind].push(entry);
  }
}
/** Names for the gyms and load steps the lifters use, so each case names one instead of repeating it. */
export interface Names {
  readonly gym: (gym: GymInput) => string;
  readonly steps: (steps: StepsInput) => string;
}

let names: Names = { gym: () => "", steps: () => "" };

/** Breaks shorter than this are never layoffs; their start loads are the planned ones. */
const SHORT_BREAK_DAYS = 21;

/** Runs `body` with recording on, for one lifter; `name` says which named gym a gym object is. */
export function recording(lifter: string, named: Names, body: () => void): Recording {
  const started: Recording = {
    lifter,
    sessions: {},
    next_target: [],
    set_to_set: [],
    layoff: [],
    off_day: [],
    warmups: [],
    calibration: [],
  };
  current = started;
  seen = new Set();
  names = named;
  try {
    body();
  } finally {
    current = null;
  }
  return started;
}

function label(at: At): string {
  return `${current?.lifter ?? ""} · ${at.lift} · ${at.date}`;
}

/** A kit with its gym given by name, as the fixtures' gyms table holds them. */
function namedKit(kit: { readonly loading_type: string; readonly gym?: GymInput; readonly assisted?: boolean }) {
  return { loading_type: kit.loading_type, gym: names.gym(kit.gym ?? DEFAULT_GYM), assisted: kit.assisted === true };
}

export function recordSetToSet(
  at: At,
  call: { input: object; kit: Parameters<typeof namedKit>[0] },
  expected: object,
): void {
  const entry = { input: call.input, kit: namedKit(call.kit) };
  push("set_to_set", entry, { name: label(at), ...entry, expected });
}

export function recordLayoff(
  at: At,
  call: { load_lb: number; dates: object; kit: Parameters<typeof namedKit>[0] },
  expected: object,
): void {
  const dates = call.dates as { readonly last: string; readonly today: string };
  if (daysBetween(dates.last, dates.today) < SHORT_BREAK_DAYS) {
    return;
  }
  const entry = { load_lb: call.load_lb, dates: call.dates, kit: namedKit(call.kit) };
  push("layoff", entry, { name: label(at), ...entry, expected });
}

export function recordOffDay(
  at: At,
  call: { lift: object; first_set: { readonly rpe: number | null }; kit: Parameters<typeof namedKit>[0] },
  expected: object | null,
): void {
  // An unrated or easy first set, or an assisted lift, never gets an offer; those prove nothing.
  if (call.first_set.rpe === null || call.first_set.rpe <= 6 || call.kit.assisted === true) {
    return;
  }
  const entry = { ...call, kit: namedKit(call.kit) };
  push("off_day", entry, { name: label(at), ...entry, expected });
}

export function recordWarmUps(
  at: At,
  input: object & { readonly gym?: GymInput },
  expected: readonly WarmUpSet[],
): void {
  const entry = { ...input, gym: names.gym(input.gym ?? DEFAULT_GYM) };
  push("warmups", entry, { name: label(at), ...entry, expected });
}

export function recordCalibration(
  at: At,
  call: { lifter: object; histories: Readonly<Record<string, readonly Exposure[]>>; target: object; gym: GymInput },
  expected: { calibration: Calibration; load_lb: number },
): void {
  current?.calibration.push({
    name: label(at),
    lifter: call.lifter,
    as_of: at.date,
    sessions: Object.fromEntries(Object.entries(call.histories).map(([id, list]) => [id, list.length])),
    id: at.lift,
    target: call.target,
    gym: names.gym(call.gym),
    expected,
  });
}

/** A next-target call. Its history is the lift's first `sessions` sessions, newest first, so it is stored once. */
export function recordNextTarget(at: At, input: NextTargetInput, expected: NextTargetResult): void {
  if (current === null) {
    return;
  }
  const { history, exercise, gym, steps, ...rest } = input;
  current.sessions[at.lift] = history.toReversed();
  current.next_target.push({
    name: label(at),
    lifter: current.lifter,
    lift: at.lift,
    sessions: history.length,
    input: {
      ...rest,
      exercise: { loading_type: exercise.loading_type, tracking: exercise.tracking },
      gym: names.gym(gym ?? DEFAULT_GYM),
      steps: names.steps(steps ?? DEFAULT_STEPS),
    },
    expected,
  });
}

/** True while a recording runs, so callers skip the work of building a record otherwise. */
export function isRecording(): boolean {
  return current !== null;
}
