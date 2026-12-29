// Which day each workout falls on, and the line under a program's week.
import type { Program, Version } from "./catalog.ts";
import { counted, startingSentence } from "./words.ts";

const NAMES = {
  mon: "Monday",
  tue: "Tuesday",
  wed: "Wednesday",
  thu: "Thursday",
  fri: "Friday",
  sat: "Saturday",
  sun: "Sunday",
} as const;

/** The days the app starts from, by how many there are. */
const USUAL: Readonly<Record<number, readonly (keyof typeof NAMES)[]>> = {
  2: ["mon", "thu"],
  3: ["mon", "wed", "fri"],
  4: ["mon", "tue", "thu", "fri"],
  5: ["mon", "tue", "wed", "fri", "sat"],
  6: ["mon", "tue", "wed", "thu", "fri", "sat"],
};

export function dayNames(program: Program, { days }: Version): string[] {
  return (program.weekdays ?? USUAL[days.length] ?? []).map((day) => NAMES[day]);
}

const SPACING: Readonly<Record<number, string>> = {
  2: "Any two days work, with two or three days between them.",
  3: "Any three days work, with a day off after each.",
  4: "Any four days work. Take a day off after the second.",
  5: "Any five days work. Keep them in this order.",
  6: "Take the seventh day off.",
};

/** "3 × 8–12 is three sets of 8 to 12 reps", then how to space the week. */
export function weekNote({ days }: Version, weekdays: readonly string[]): string {
  const { sets, reps, percent } = days[0]?.lifts[0] ?? { sets: 0, reps: { min: 0, max: 0 } };
  const amount = reps.min === reps.max ? `${reps.min} reps` : `${reps.min} to ${reps.max} reps`;
  const written = reps.min === reps.max ? reps.min : `${reps.min}–${reps.max}`;
  const meaning =
    percent === undefined
      ? `${sets} × ${written} is ${counted(sets)} sets of ${amount}.`
      : `${sets} × ${written} at ${percent}% is ${counted(sets)} sets of ${amount} at ${percent}% of your max, in the heaviest week.`;
  const weekend = weekdays[0] === NAMES.sat;
  const spacing = weekend
    ? `${startingSentence(counted(days.length))} days in a row, then five off.`
    : SPACING[days.length];
  return `${meaning} ${spacing ?? ""}`;
}
