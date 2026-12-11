// Stable keys. A day's key comes from its name ("Push A" → "push-a") and a
// slot's from its day and place ("push-a.2"). Keys never change once a version
// has them, so diffs read "swapped", not "deleted and added", and AI edits can
// address a slot across versions.
import type { ProgramDay } from "@topset/schema/program.ts";

const MAX_DAY_KEY = 24;

export function slugify(name: string): string {
  const slug = name
    .normalize("NFKD")
    .toLowerCase()
    .replaceAll(/[^a-z0-9]+/g, "-")
    .replaceAll(/^-+|-+$/g, "")
    .slice(0, MAX_DAY_KEY)
    .replace(/-+$/, "");
  return slug === "" ? "day" : slug;
}

/** A day key for name that is not in taken: "push-a", then "push-a-2". */
export function freeDayKey(name: string, taken: ReadonlySet<string>): string {
  const base = slugify(name);
  if (!taken.has(base)) {
    return base;
  }
  for (let n = 2; ; n += 1) {
    const suffix = `-${n}`;
    const key = `${base.slice(0, MAX_DAY_KEY - suffix.length)}${suffix}`;
    if (!taken.has(key)) {
      return key;
    }
  }
}

/** The next slot number in a day: one more than the highest used, so removed slots are never reused. */
export function nextSlotKey(day: Pick<ProgramDay, "day_key" | "prescriptions">, taken: ReadonlySet<string>): string {
  let n = 1;
  for (const key of taken) {
    const [dayKey, number] = key.split(".");
    if (dayKey === day.day_key) {
      n = Math.max(n, Number(number) + 1);
    }
  }
  return `${day.day_key}.${n}`;
}

/** Every slot key in a set of days. */
export function slotKeysOf(days: readonly Pick<ProgramDay, "prescriptions">[]): Set<string> {
  return new Set(days.flatMap((day) => day.prescriptions.map((prescription) => prescription.slot_key)));
}
