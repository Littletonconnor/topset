/** 185 → "185", 187.5 → "187.5". Never "kg", never trailing zeros. */
export function lb(value: number): string {
  return Number.isInteger(value) ? String(value) : String(Math.round(value * 100) / 100);
}

export function repList(reps: readonly number[]): string {
  return reps.join(", ");
}

/** Keep `because` within the 80-character limit on NextTarget. */
export function clip(text: string, max = 80): string {
  return text.length <= max ? text : `${text.slice(0, max - 1).trimEnd()}…`;
}
