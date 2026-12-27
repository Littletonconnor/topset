// The dates a lifter picks for a challenge, checked before anyone is asked.
// The phone offers only dates that pass, so a refusal here is a phone whose
// clock or version is behind.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { addDays, daysBetween, weekStart } from "@topset/training/weeks.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

/** The longest one runs, and how far ahead it can start. */
const DAYS_MAX = 84;
const AHEAD_MAX = 56;
/** Strength shows over weeks, so one lift takes two at least. */
const DUEL_DAYS_MIN = 14;
/** The fewest days other kinds take: a card needs a weekend and a sun a few nights. */
const DAYS_MIN: Partial<Record<ChallengeSpec["kind"], number>> = {
  ball: 2,
  bingo: 7,
  sun: 5,
  relay: 2,
  match: 7,
  push_ups: 1,
  most_reps: 1,
  deck: 1,
  hang: 1,
  fastest_mile: 1,
  first_miles: 1,
};
/** Kinds a friend or several can be asked to, which can run on any days. */
const DATED_KINDS: ReadonlySet<ChallengeSpec["kind"]> = new Set([
  "week",
  "duel",
  "miles",
  "minutes",
  "ball",
  "bingo",
  "sun",
  "relay",
  "match",
  "push_ups",
  "most_reps",
  "deck",
  "hang",
  "fastest_mile",
  "first_miles",
]);

const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });

function spanProblem(kind: ChallengeSpec["kind"], span: { from: string; to: string }, today: string): Failure | null {
  const { from, to } = span;
  const days = daysBetween(from, to) + 1;
  // A day of slack each way, for a phone in another time zone than its account.
  if (from < weekStart(addDays(today, -1)) || from > addDays(today, AHEAD_MAX + 1)) {
    return refused("That start date is too far away.", "Start this week, or in the next 8 weeks.");
  }
  if (days < 1 || to < today) {
    return refused("The end date has to be today or later.", "Pick a later end date.");
  }
  if (days > DAYS_MAX) {
    return refused("A challenge can run for up to 12 weeks.", "Pick an earlier end date.");
  }
  const least = DAYS_MIN[kind] ?? 1;
  if (days < least) {
    return refused(`This challenge needs at least ${least} days.`, "Pick a later end date.");
  }
  return kind === "duel" && days < DUEL_DAYS_MIN
    ? refused("A challenge on one lift needs at least 2 weeks.", "Pick a later end date.")
    : null;
}

/** What is wrong with the dates picked, or null for good ones and for a challenge that starts another way. */
export function datesProblem(spec: ChallengeSpec, today: string): Failure | null {
  const { kind, starts, starts_on: from, ends_on: to } = spec;
  // The games have no week to fall back on.
  if (starts !== "dates" && DAYS_MIN[kind] === undefined) {
    return null;
  }
  if (starts !== "dates" || from === null || to === null || !DATED_KINDS.has(kind)) {
    return failure("invalid_input", {
      message: "Only a week, a lift, miles, cardio minutes or a game starts on dates, and it needs both.",
      fix: "Send starts_on and ends_on.",
    });
  }
  return spanProblem(kind, { from, to }, today);
}
