// search_exercises: find a lift by name, muscle or movement, or look up every
// lift of a program someone brings in one call.
import { z } from "zod";
import { ExerciseID } from "../ids.ts";
import { LocalDate } from "../primitives.ts";
import { Equipment } from "../equipment.ts";
import { MovementPattern, Muscle, Tracking } from "../vocab.ts";
import { readEnvelope } from "./envelope.ts";

export const SearchExercisesInput = z.strictObject({
  query: z
    .string()
    .min(1)
    .max(80)
    .optional()
    .describe(
      'A name or alias, such as "incline press", "ohp" or "rdl", or another app\'s name, such as "Skullcrusher (EZ Bar)".',
    ),
  names: z
    .array(z.string().trim().min(1).max(80))
    .min(1)
    .max(60)
    .optional()
    .describe(
      'Look up a whole program\'s lifts in one call: one entry per name as the coach wrote it, unusual shorthand written out, such as ["DB RDL", "Lat pulldown", "Bench"]. Each comes back in named, whatever the gym has. Send it alone: the other filters don\'t apply.',
    ),
  movement_pattern: MovementPattern.optional().describe("Only this movement pattern."),
  muscle: Muscle.optional().describe("Only exercises that work this muscle, primary or secondary."),
  equipment: Equipment.optional().describe("Only exercises that use this equipment."),
  available_only: z
    .boolean()
    .default(true)
    .describe("Only exercises in the lifter's gym: it has the equipment and they haven't taken the exercise out."),
  limit: z.number().int().min(1).max(25).default(10).describe("Most results to return."),
});

const NamedMatch = z.object({ id: ExerciseID, name: z.string() });

export const SearchExercisesOutput = z.object({
  ...readEnvelope,
  /** One row per name asked for, in the order sent. */
  named: z
    .array(
      z.object({
        asked: z.string(),
        sure: z.boolean(),
        match: NamedMatch.nullable().describe("The lift to use, when sure."),
        others: z
          .array(NamedMatch)
          .describe(
            "Not sure: pick the one the coach's words mean, ask the lifter when they don't settle it, or search again with other words.",
          ),
      }),
    )
    .optional(),
  results: z.array(
    z.object({
      id: ExerciseID,
      name: z.string(),
      pattern: MovementPattern,
      primary: z.array(Muscle),
      equipment: z.array(Equipment),
      tracking: Tracking,
      last_done: z.object({ date: LocalDate, display: z.string() }).nullable(),
      e1rm_lb: z.number().nullable(),
    }),
  ),
  more: z.number().int().min(0),
});
