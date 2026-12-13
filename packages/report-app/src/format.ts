// House notation for the few figures the app formats itself: whole loads in
// the lifter's unit, signed changes with a true minus sign, and dates in the
// chat's locale. Loads arrive in pounds (`_lb`) and are converted here.

const MINUS = "−";

/** How the lifter reads loads. Reports saved before units existed read pounds. */
export type WeightUnit = "lb" | "kg";

const KG_PER_LB = 0.45359237;

const inUnit = (pounds: number, unit: WeightUnit): number => (unit === "kg" ? pounds * KG_PER_LB : pounds);

function whole(value: number, locale: string): string {
  return new Intl.NumberFormat(locale, { maximumFractionDigits: 0 }).format(Math.round(value));
}

/** A load in pounds, whole and grouped in the lifter's unit: 1,240. */
export function wholeLoad(pounds: number, locale: string, unit: WeightUnit): string {
  return whole(inUnit(pounds, unit), locale);
}

/** A change in pounds, signed in the lifter's unit: "+6", "−9", or "=". */
export function signedLoad(pounds: number, locale: string, unit: WeightUnit): string {
  return signed(inUnit(pounds, unit), locale);
}

/** "+6", "−9", or "=" for no change. */
export function signed(value: number, locale: string): string {
  const rounded = Math.round(value);
  if (rounded === 0) {
    return "=";
  }
  const digits = whole(Math.abs(rounded), locale);
  return rounded > 0 ? `+${digits}` : `${MINUS}${digits}`;
}

/** Hard sets: whole, or one decimal when secondary muscles add a half. */
export function sets(value: number, locale: string): string {
  return new Intl.NumberFormat(locale, { maximumFractionDigits: 1 }).format(value);
}

function parseLocalDate(date: string): Date {
  const [year = 1970, month = 1, day = 1] = date.split("-").map(Number);
  return new Date(Date.UTC(year, month - 1, day));
}

/** "Nov 23 – 29" in en-US, "23–29 Nov" in en-GB. The year shows only when the range crosses one. */
export function dateRange(from: string, to: string, locale: string): string {
  const start = parseLocalDate(from);
  const end = parseLocalDate(to);
  const crossesYear = start.getUTCFullYear() !== end.getUTCFullYear();
  const format = new Intl.DateTimeFormat(locale, {
    month: "short",
    day: "numeric",
    timeZone: "UTC",
    ...(crossesYear ? { year: "numeric" } : {}),
  });
  return format.formatRange(start, end);
}

/** One letter for the day of the week: "M". */
export function weekdayInitial(date: string, locale: string): string {
  return new Intl.DateTimeFormat(locale, { weekday: "narrow", timeZone: "UTC" }).format(parseLocalDate(date));
}

/** Full date for accessible labels: "Monday, Nov 23". */
export function longDay(date: string, locale: string): string {
  const format = new Intl.DateTimeFormat(locale, { weekday: "long", month: "short", day: "numeric", timeZone: "UTC" });
  return format.format(parseLocalDate(date));
}

/** Short date for tooltips: "Nov 23". */
export function shortDay(date: string, locale: string): string {
  const format = new Intl.DateTimeFormat(locale, { month: "short", day: "numeric", timeZone: "UTC" });
  return format.format(parseLocalDate(date));
}
