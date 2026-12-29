// Small wording shared by the program and lift pages.
import type { Program, ProgramLift } from "./catalog.ts";

const NAMES = new Map(
  ["Bayesian", "Bulgarian", "Copenhagen", "EZ-bar", "Nordic", "Romanian", "Smith", "Spoto", "T-bar"].map((name) => [
    name.toLowerCase(),
    name,
  ]),
);

/** A lift's name inside a sentence: "Romanian deadlift", "Smith machine squat". */
export function inSentence(name: string): string {
  return name
    .toLowerCase()
    .split(" ")
    .map((word) => NAMES.get(word) ?? word)
    .join(" ");
}

/** The same, starting a sentence. */
export const startingSentence = (words: string): string => `${words.charAt(0).toUpperCase()}${words.slice(1)}`;

const COUNTS = ["no", "one", "two", "three", "four", "five", "six"];
export const counted = (count: number): string => COUNTS[count] ?? String(count);

/** "8–12", or "3" when a lift has one number of reps. */
export const repsText = ({ min, max }: ProgramLift["reps"]): string => (min === max ? `${min}` : `${min}–${max}`);

/** "3 × 8–12", and what it is a percent of. */
export function setsText({ sets, reps, percent }: ProgramLift): string {
  return `${sets} × ${repsText(reps)}${percent === undefined ? "" : ` at ${percent}%`}`;
}

/** "3 days a week", "3 or 4 days a week", "2 to 5 days a week". */
export function daysText({ versions }: Program): string {
  const counts = versions.map(({ days }) => days.length);
  const [least, most] = [Math.min(...counts), Math.max(...counts)];
  if (least === most) {
    return `${least} days a week`;
  }
  return `${least} ${most - least === 1 ? "or" : "to"} ${most} days a week`;
}
