// House notation for numbers a person reads: whole pounds, "×" and "@", a real
// minus sign, "=" for no change. Models quote these strings rather than format.

const MINUS = "−";

/** 12400 → "12,400". Grouped by hand so every runtime prints the same. */
export function formatLb(value: number): string {
  const sign = value < 0 ? MINUS : "";
  const digits = String(Math.abs(Math.round(value)));
  return sign + digits.replaceAll(/\B(?=(\d{3})+(?!\d))/g, ",");
}

/** A change: "+6", "−9", or "=" for none. */
export function formatDelta(value: number): string {
  if (value === 0) {
    return "=";
  }
  return value > 0 ? `+${formatLb(value)}` : formatLb(value);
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
