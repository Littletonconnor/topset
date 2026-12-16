// A program stopped and picked up again later, so its weeks carry on from
// where it stopped instead of from week 1.
import { z } from "zod";
import { LocalDate } from "./primitives.ts";

/**
 * One time a stopped program picked up again: the last day it ran, the day it
 * resumed and the program week it resumed at. Week `week` starts on
 * `resumed_on`, and the days between belong to no program week.
 */
export const ProgramResume = z.object({
  stopped_on: LocalDate,
  resumed_on: LocalDate,
  week: z.number().int().min(1).max(26),
});

export type ProgramResume = z.infer<typeof ProgramResume>;
