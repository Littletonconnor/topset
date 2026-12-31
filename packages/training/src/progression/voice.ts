import { displayUnit, fromPounds } from "../units.ts";
/** A load in pounds, in the lifter's unit: 185 → "185", 187.5 → "187.5"; never trailing zeros. */
export function loadText(pounds: number): string {
  const value = fromPounds(pounds, displayUnit());
  return Number.isInteger(value) ? String(value) : String(Math.round(value * 100) / 100);
}

export function repList(reps: readonly number[]): string {
  return reps.join(", ");
}

/** Keep `because` within the 80-character limit on NextTarget. */
export function clip(text: string, max = 80): string {
  return text.length <= max ? text : `${text.slice(0, max - 1).trimEnd()}…`;
}

/** "1 rep", "6 reps". */
export function repCount(n: number): string {
  return n === 1 ? "1 rep" : `${n} reps`;
}

/** "twice", "3 times": how often something happened in a row. */
export function times(n: number): string {
  return n === 2 ? "twice" : `${n} times`;
}
