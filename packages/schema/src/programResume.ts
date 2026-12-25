// A program stopped and picked up again later, so its weeks carry on from
// where it stopped instead of from week 1.
import { z } from "zod";
import { LocalDate } from "./primitives.ts";

/**
 * One time a stopped program picked up again: the last day it ran, the day it
 * resumed and the program week it resumed at. Week `week` starts on
 * `resumed_on`, and the days between belong to no program week. After more than
 * four weeks away, that week is `easy`: at most two sets of each lift, at the
 * lighter weights a break brings. It is the week before the one the program
 * goes on from, done again, so the program ends a week later.
 */
export const ProgramResume = z.object({
  stopped_on: LocalDate,
  resumed_on: LocalDate,
  week: z.number().int().min(1).max(26),
  easy: z.boolean().optional(),
});

/**
 * Every time a program picked up again, oldest first. Each stop comes on or
 * before its resume, and each resume on or before the next stop, so the runs
 * never overlap and the phone and the server count the same weeks.
 */
export const ProgramResumes = z
  .array(ProgramResume)
  .max(52)
  .refine(
    (resumes) =>
      resumes.every(
        (resume, index) =>
          resume.stopped_on <= resume.resumed_on &&
          (index === 0 || (resumes[index - 1]?.resumed_on ?? "") <= resume.stopped_on),
      ),
    { message: "Resumes run oldest first: each stopped_on on or before its resumed_on and after the one before." },
  );

export type ProgramResume = z.infer<typeof ProgramResume>;
