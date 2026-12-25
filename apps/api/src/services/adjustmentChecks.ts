// The checks a session adjustment passes before it becomes a draft: the day it
// names, a date that hasn't passed inside the program, and where a moved
// session may land.
import type { AdjustOp } from "@topset/schema/changes.ts";
import type { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramDay } from "@topset/schema/program.ts";
import { daysBetween } from "@topset/training/weeks.ts";
import type { z } from "zod";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import type { ActiveProgram } from "./programs.ts";
import { currentWeek } from "./proposeChange.ts";

type Input = z.infer<typeof ProposeSessionAdjustmentInput>;

export const DAY_NAMES = {
  sun: "Sun",
  mon: "Mon",
  tue: "Tue",
  wed: "Wed",
  thu: "Thu",
  fri: "Fri",
  sat: "Sat",
} as const;

const WEEKDAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"] as const;
export const weekdayOf = (date: string): (typeof WEEKDAYS)[number] =>
  WEEKDAYS[new Date(`${date}T12:00:00Z`).getUTCDay()] ?? "mon";

export function dayFor(found: ActiveProgram, input: Input): ProgramDay | Failure {
  const days = found.version.days;
  const day =
    input.day_key === undefined
      ? days.find((d) => d.weekday === weekdayOf(input.date))
      : days.find((d) => d.day_key === input.day_key);
  if (day !== undefined) {
    return day;
  }
  const known = days.map((d) => `${d.day_key} (${d.weekday ?? "any day"})`).join(", ");
  const what =
    input.day_key === undefined ? `No day is planned on ${input.date}` : `No day ${input.day_key} in the program`;
  return failure("invalid_input", { message: `${what}.`, fix: `Pass day_key, one of: ${known}.` });
}

export function dateProblem(found: ActiveProgram | null, input: Input, today: string): Failure | null {
  if (found === null) {
    return failure("not_found", {
      message: "There is no active program to adjust.",
      fix: "Propose a program first, or use add_note.",
    });
  }
  if (daysBetween(today, input.date) < 0) {
    return failure("invalid_input", {
      message: `${input.date} has passed.`,
      fix: "Adjust today's session or a later one.",
    });
  }
  const week = currentWeek(found, input.date);
  if (week !== null && week > found.version.weeks) {
    return failure("invalid_input", {
      message: `${input.date} is after the program ends.`,
      fix: "Pick a date inside the program.",
    });
  }
  return moveProblem(found, input, today);
}

/** A moved session lands later in the same program week, today or after. */
function moveProblem(found: ActiveProgram, input: Input, today: string): Failure | null {
  const move = input.changes.find((op) => op.op === "move_day");
  if (move === undefined) {
    return null;
  }
  if (move.to === input.date || daysBetween(today, move.to) < 0) {
    return failure("invalid_input", {
      message: `Can't move the session to ${move.to}.`,
      fix: `Pick a date from ${today} on that isn't ${input.date}.`,
    });
  }
  if (currentWeek(found, move.to) !== currentWeek(found, input.date)) {
    return failure("invalid_input", {
      message: `${move.to} is in another program week.`,
      fix: "Move it within the same program week, or skip it with skip_day.",
    });
  }
  return null;
}

/** skip_day stands alone, and a day moves once. */
export function wholeDayProblem(ops: readonly AdjustOp[]): Failure | null {
  if (ops.some((op) => op.op === "skip_day") && ops.length > 1) {
    return failure("invalid_input", {
      message: "skip_day makes it a rest day, so nothing else can change that session.",
      fix: "Send skip_day alone, or leave it out and make the day lighter with scale_load and change_sets.",
    });
  }
  if (ops.filter((op) => op.op === "move_day").length > 1) {
    return failure("invalid_input", { message: "A session moves once.", fix: "Send one move_day." });
  }
  return null;
}
