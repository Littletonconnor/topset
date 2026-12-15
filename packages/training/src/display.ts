// House notation for numbers a person reads: loads in the lifter's unit (whole
// pounds, or kilograms to the plate), "×" and "@", a real minus sign, "=" for no
// change. Models quote these strings rather than format.
import { displayUnit, fromPounds } from "./units.ts";

const MINUS = "−";

/** 12400 → "12,400". Grouped by hand so every runtime prints the same. */
function grouped(value: number, negative: boolean): string {
  const sign = negative ? MINUS : "";
  const text = String(Math.abs(value));
  if (Math.abs(value) < 1000) {
    return sign + text;
  }
  const dot = text.indexOf(".");
  const whole = dot === -1 ? text : text.slice(0, dot);
  const digits = whole.replaceAll(/\B(?=(\d{3})+(?!\d))/g, ",");
  return sign + digits + (dot === -1 ? "" : text.slice(dot));
}

/**
 * A load stored in pounds, in the lifter's unit, without the unit:
 * 12400 → "12,400" in pounds (whole); 220.462 → "100" in kilograms (two
 * places, so 1.25 kg plates read exactly). A load entered in pounds, on the
 * quarter-pound grid and on no hundredth of a kilogram, reads to the nearest
 * half kilogram, like plates: 215 → "97.5", not "97.52". `whole` rounds an
 * estimate such as e1RM to a whole number in either unit.
 */
export function formatLb(pounds: number, whole = false): string {
  const unit = displayUnit();
  const value = fromPounds(pounds, unit);
  return grouped(shownValue(Math.abs(value), { pounds, unit, whole }), pounds < 0);
}

/** The number formatLb prints, before grouping. */
function shownValue(value: number, load: { pounds: number; unit: string; whole: boolean }): number {
  if (load.unit === "lb" || load.whole) {
    return Math.round(value);
  }
  return enteredInPounds(load.pounds, value) ? Math.round(value * 2) / 2 : Math.round(value * 100) / 100;
}

/** True when n is a whole number of 1/per steps. */
const onGrid = (n: number, per: number): boolean => Math.abs(n * per - Math.round(n * per)) < 1e-6;

/** A load typed in pounds: on the quarter-pound grid, and not a kilogram value to the hundredth. */
function enteredInPounds(pounds: number, kilograms: number): boolean {
  return onGrid(pounds, 4) && !onGrid(kilograms, 100);
}

/** A change in pounds, in the lifter's unit: "+6", "−9", or "=" for none. */
export function formatDelta(pounds: number, whole = false): string {
  if (pounds === 0) {
    return "=";
  }
  const shown = formatLb(pounds, whole);
  return pounds > 0 ? `+${shown}` : shown;
}

/** A count or a percentage, whole and grouped: 12400 → "12,400". Never converted. */
export function formatCount(value: number): string {
  return grouped(Math.abs(Math.round(value)), value < 0);
}

/** A change in a count or percentage: "+6", "−9", or "=" for none. */
export function formatCountDelta(value: number): string {
  if (value === 0) {
    return "=";
  }
  return value > 0 ? `+${formatCount(value)}` : formatCount(value);
}

/** "lb" or "kg": the symbol after a load. */
export function unitSymbol(): string {
  return displayUnit();
}

/** "315 × 5 @ 8", "315 × 5" without RPE, "× 12" for a set with no load. */
export function formatSet(set: {
  readonly load_lb: number | null;
  readonly reps: number | null;
  readonly rpe: number | null;
}): string {
  const load = set.load_lb === null ? "" : `${formatLb(set.load_lb)} `;
  const reps = set.reps === null ? "" : `× ${set.reps}`;
  const rpe = set.rpe === null ? "" : ` @ ${set.rpe}`;
  return `${load}${reps}${rpe}`.trim();
}

const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

/** "2026-11-23" → "23 Nov". */
export function formatDay(localDate: string): string {
  const month = MONTHS[Number(localDate.slice(5, 7)) - 1] ?? "";
  return `${Number(localDate.slice(8, 10))} ${month}`;
}

/** Hard sets are counted in halves: 9 → "9", 9.5 → "9.5". */
export function formatSets(value: number): string {
  return Number.isInteger(value) ? String(value) : value.toFixed(1);
}
