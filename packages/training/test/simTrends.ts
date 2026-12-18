// Checks across a lift's whole year: loads stuck out of reach or far too light, loads that flip-flop, a deload
// that never comes back, stalls counted from before a break, a first guess heavier than the lifter can lift, a lift
// that never finds its weight, and where the load ends up against what the lifter can really do.
import { snapLoad } from "../src/loads.ts";
import { daysBetween } from "../src/weeks.ts";
import { groupBy } from "./simChecks.ts";
import type { Finding } from "./simChecks.ts";
import type { LiftLog } from "./simSession.ts";
import { longStall } from "./simStall.ts";
import type { Year } from "./simYear.ts";

type Found = Omit<Finding, "lifter" | "lift">;

const OUT_OF_REACH_RUN = 3;
const TOO_LIGHT_RUN = 6;
const FLIP_WINDOW = 10;
const FLIP_LIMIT = 6;
/** A break this long or longer: a lift climbing back from it is rebuilding, not stalled. */
const BREAK_DAYS = 15;

interface Streak {
  readonly test: (log: LiftLog) => boolean;
  readonly length: number;
  readonly check: string;
}

/** `length` workouts in a row (deload weeks skipped) that all fail `test`, with the loads the run started and ended at. */
function streak(logs: readonly LiftLog[], { test, length, check }: Streak): Found[] {
  const kept = logs.filter((l) => !l.deload);
  let run = 0;
  for (const [i, log] of kept.entries()) {
    run = test(log) ? run + 1 : 0;
    if (run === length) {
      const [from, to] = [kept[i - length + 1]?.start ?? log.start, log.start].map(Math.round);
      const loads = from === to ? `at ${to}` : `from ${from} to ${to}`;
      return [{ date: log.date, check, detail: `${length} workouts in a row ${loads}` }];
    }
  }
  return [];
}

/** The lightest load this kit has: the empty bar, the smallest dumbbell. Nothing lighter can be planned. */
function lightest(log: LiftLog): number {
  return snapLoad(0, { loadingType: log.kit, gym: log.gym, mode: "up" });
}

/** Failed the bottom of the range at RPE 10 on the first set: the load is more than the lifter has. */
function outOfReach(log: LiftLog): boolean {
  const first = log.sets[0];
  const min = log.prescription.reps?.min ?? 0;
  const floor = log.kit !== "bodyweight" && log.start <= lightest(log);
  return first !== undefined && !floor && (first.reps ?? 0) < min && log.first_true_rpe >= 10;
}

/** The top of the range with 3+ more RPE points of room than the target asks: far too light. */
function tooLight(log: LiftLog): boolean {
  const first = log.sets[0];
  const { reps, rpe } = log.prescription;
  if (first === undefined || reps === null || rpe === null || log.kit === "time") {
    return false;
  }
  return (first.reps ?? 0) >= reps.max && log.first_true_rpe <= rpe.min - 3;
}

function flips(logs: readonly LiftLog[]): Found[] {
  const loads = logs.filter((l) => !l.deload).map((l) => l.result.load_lb ?? 0);
  for (let end = FLIP_WINDOW; end <= loads.length; end += 1) {
    const window = loads.slice(end - FLIP_WINDOW, end);
    const moves = window
      .slice(1)
      .map((l, i) => Math.sign(l - (window[i] ?? l)))
      .filter((m) => m !== 0);
    const changes = moves.slice(1).filter((m, i) => m !== moves[i]).length;
    if (changes >= FLIP_LIMIT) {
      const date = logs.find((l) => !l.deload && l === logs[end - 1])?.date ?? "";
      return [{ date, check: "flip-flop", detail: `loads ${window.join(", ")}` }];
    }
  }
  return [];
}

/** The first workout after a deload week plans less than the lifter lifted before it. */
function deloadReturn(logs: readonly LiftLog[]): Found[] {
  return logs.flatMap((log, i) => {
    const prev = logs[i - 1];
    const before = logs.slice(0, i).findLast((l) => !l.deload);
    if (log.deload || prev?.deload !== true || before === undefined || log.planned === null || log.layoff !== null) {
      return [];
    }
    const assisted = log.kit === "machine" && log.lift.startsWith("assisted");
    const lower = assisted ? log.planned > before.start + 1e-6 : log.planned < before.start - 1e-6;
    return lower
      ? [
          {
            date: log.date,
            check: "deload return",
            detail: `planned ${log.planned} after a deload, ${before.start} before`,
          },
        ]
      : [];
  });
}

/** Calibration's first suggestion for a lift heavier than the lifter can lift for the bottom of the reps. */
function firstGuess(logs: readonly LiftLog[]): Found[] {
  const first = logs[0];
  const guess = first?.suggested ?? null;
  if (
    first === undefined ||
    guess === null ||
    first.capacity <= 0 ||
    guess <= Math.max(first.capacity, lightest(first))
  ) {
    return [];
  }
  const reps = first.prescription.reps?.min ?? 0;
  const detail = `suggested ${Math.round(guess)} for ${reps} reps; most possible ${Math.round(first.capacity)}`;
  return [{ date: first.date, check: "first guess", detail }];
}

/** A reason that counts stalled sessions from before the lift's last break: an old best it can't reach yet. */
function stallSinceBreak(logs: readonly LiftLog[]): Found[] {
  let since = 0;
  for (const [i, log] of logs.entries()) {
    const prev = logs[i - 1];
    since = prev !== undefined && daysBetween(prev.date, log.date) >= BREAK_DAYS ? 1 : since + 1;
    const counted = Number(/No new best in (\d+) sessions/.exec(log.result.because)?.[1] ?? 0);
    if (counted > since) {
      return [
        { date: log.date, check: "stall count", detail: `${log.result.because} (${since} since the last break)` },
      ];
    }
  }
  return [];
}

/** A set calibration reads: rated, 1 to 20 reps. */
function readable(log: LiftLog): boolean {
  return log.sets.some((s) => s.rpe !== null && (s.reps ?? 0) >= 1 && (s.reps ?? 0) <= 20);
}

/** Still "finding its weight" at the end of the year after 10 or more workouts calibration could read. */
function neverFinds(logs: readonly LiftLog[]): Found[] {
  const last = logs.at(-1);
  if (last?.state !== "finding" || logs.filter(readable).length < 10) {
    return [];
  }
  return [
    { date: last.date, check: "never calibrates", detail: `still finding its weight after ${logs.length} workouts` },
  ];
}

/** A lift loaded by weight, with a load that fits it, not just back from weeks away. */
function weighted(log: LiftLog): boolean {
  return log.kit !== "bodyweight" && !log.lift.startsWith("assisted") && log.ideal > 0 && log.layoff === null;
}

/** The last workout of a weighted lift trained all year by the rules; null when the year-end check doesn't apply. */
function judgedEnd(year: Year, logs: readonly LiftLog[]): (LiftLog & { readonly next: number }) | null {
  const last = logs.findLast((l) => !l.deload);
  const load = last?.result.load_lb ?? null;
  if (last === undefined || load === null || logs.length < 30 || year.persona.rule === "fixed") {
    return null;
  }
  return weighted(last) ? { ...last, next: load } : null;
}

/** Where the year ends: the next load against the load for the bottom of the reps at the top RPE. */
function yearEnd(year: Year, logs: readonly LiftLog[]): Found[] {
  const last = judgedEnd(year, logs);
  if (last === null) {
    return [];
  }
  const load = last.next;
  const step = snapLoad(last.ideal + 0.01, { loadingType: last.kit, gym: last.gym, mode: "up" }) - last.ideal;
  const ratio = load / last.ideal;
  if (ratio >= 0.7 && load <= last.ideal * 1.1 + step) {
    return [];
  }
  const detail = `next load ${Math.round(load)}, about ${Math.round(ratio * 100)}% of the ${Math.round(last.ideal)} that fits`;
  return [{ date: last.date, check: "year end", detail }];
}

export function perLift(year: Year): Finding[] {
  const byLift = groupBy(year.logs, (log) => log.lift);
  const fixed = year.persona.rule === "fixed";
  return [...byLift].flatMap(([lift, logs]) =>
    [
      ...streak(logs, { test: outOfReach, length: OUT_OF_REACH_RUN, check: "out of reach" }),
      ...(fixed ? [] : streak(logs, { test: tooLight, length: TOO_LIGHT_RUN, check: "too light" })),
      ...flips(logs),
      ...stallSinceBreak(logs),
      ...(fixed ? [] : longStall(logs)),
      ...(year.persona.rule === "ai" ? [] : deloadReturn(logs)),
      ...firstGuess(logs),
      ...neverFinds(logs),
      ...yearEnd(year, logs),
    ].map((f) => ({ lifter: year.persona.id, lift, date: f.date, check: f.check, detail: f.detail })),
  );
}
