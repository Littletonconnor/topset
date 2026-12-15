// What counts as Topset getting a simulated lifter wrong: loads a gym can't
// load, reasons a lifter can't read, jumps past the session cap, loads stuck
// out of reach or far too light, loads that flip-flop, and first guesses
// heavier than the lifter can lift.
import { snapLoad } from "../src/loads.ts";
import type { LiftLog } from "./simSession.ts";
import type { Year } from "./simYear.ts";

export interface Finding {
  readonly lifter: string;
  readonly lift: string;
  readonly date: string;
  readonly check: string;
  readonly detail: string;
}

type Found = Omit<Finding, "lifter">;

/** Items grouped by key, in the order keys first appear. */
export function groupBy<T>(items: readonly T[], key: (item: T) => string): Map<string, T[]> {
  const groups = new Map<string, T[]>();
  for (const item of items) {
    const k = key(item);
    groups.set(k, [...(groups.get(k) ?? []), item]);
  }
  return groups;
}

const BAD_TEXT = /NaN|undefined|Infinity|null|\[object/;
const LONG_DECIMAL = /\d\.\d{2,}/;

function loadable(load: number, log: LiftLog): boolean {
  const snapped = snapLoad(load, { loadingType: log.kit, gym: log.gym });
  return Number.isFinite(load) && load >= 0 && Math.abs(snapped - load) < 1e-6;
}

/** A reason in the wrong unit, too long, broken, or with a load no plate adds up to. */
function textProblem(text: string, unit: "lb" | "kg"): string | null {
  if (text.length > 80) {
    return "longer than 80 characters";
  }
  if (BAD_TEXT.test(text)) {
    return "has a broken value";
  }
  const other = unit === "kg" ? /\blb\b/ : /\bkg\b/;
  if (other.test(text)) {
    return `names the wrong unit for a ${unit} lifter`;
  }
  return LONG_DECIMAL.test(text) ? "shows a load with two or more decimals" : null;
}

function one(log: LiftLog, unit: "lb" | "kg"): Found[] {
  const found: Found[] = [];
  const at = { lift: log.lift, date: log.date };
  const load = log.result.load_lb;
  if (load !== null && !loadable(load, log)) {
    found.push({ ...at, check: "unloadable", detail: `next load ${load} is not on this gym's plates or rack` });
  }
  for (const text of [log.result.because, ...log.moves]) {
    const problem = textProblem(text, unit);
    if (problem !== null) {
      found.push({ ...at, check: "reason", detail: `"${text}" ${problem}` });
    }
  }
  const bad = log.warmups.some(
    (w, i) => w.load_lb >= log.start || (i > 0 && w.load_lb <= (log.warmups[i - 1]?.load_lb ?? 0)),
  );
  if (bad || log.warmups.length > 5) {
    found.push({
      ...at,
      check: "warm-ups",
      detail: `${log.warmups.map((w) => w.load_lb).join(", ")} before ${log.start}`,
    });
  }
  return found;
}

/** The next load up from `load` on this kit: the smallest rise the gym allows. */
function oneStep(load: number, log: LiftLog): number {
  return snapLoad(load + 0.01, { loadingType: log.kit, gym: log.gym, mode: "up" }) - load;
}

/** A rise past the session cap (5% once calibrated, 10% before) or one step, from the heaviest load lifted today. */
function jump(log: LiftLog): Found | null {
  const load = log.result.load_lb;
  const lifted = Math.max(...log.sets.map((s) => s.load_lb ?? 0));
  if (load === null || log.result.decision !== "add_load" || lifted <= 0 || log.lift.startsWith("assisted")) {
    return null;
  }
  const cap = log.state === "calibrated" ? 0.05 : 0.1;
  const allowed = Math.max(lifted * cap, oneStep(lifted, log)) + 1e-6;
  if (load - lifted <= allowed) {
    return null;
  }
  return { lift: log.lift, date: log.date, check: "jump", detail: `${lifted} to ${load} (${log.state})` };
}

/** An assisted lift made harder (less help) after weeks away, or after a set that fell short. */
function wrongWay(log: LiftLog): Found | null {
  if (!log.lift.startsWith("assisted")) {
    return null;
  }
  const min = log.prescription.reps?.min ?? 0;
  const harder = log.sets.some((s, i) => {
    const next = log.sets[i + 1];
    return next !== undefined && (s.reps ?? 0) < min && (next.load_lb ?? 0) < (s.load_lb ?? 0);
  });
  const back = log.layoff !== null && log.planned !== null && log.start < log.planned;
  if (!harder && !back) {
    return null;
  }
  const detail = back
    ? `less help after weeks away: ${log.planned} to ${log.start}`
    : `less help after a short set: ${log.sets.map((s) => `${s.load_lb} × ${s.reps}`).join(", ")}`;
  return { lift: log.lift, date: log.date, check: "wrong way", detail };
}

export function perLog(year: Year): Finding[] {
  const lifter = year.persona.id;
  return year.logs.flatMap((log) => {
    const found = one(log, year.persona.unit);
    const extra = [jump(log), wrongWay(log)].filter((f) => f !== null);
    return [...found, ...extra].map((f) => ({ lifter, lift: f.lift, date: f.date, check: f.check, detail: f.detail }));
  });
}
