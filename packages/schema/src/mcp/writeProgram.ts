// Program writes: validate_program (a dry run), propose_program,
// propose_program_change, propose_session_adjustment, withdraw_proposal.
import { z } from "zod";
import { Diff } from "../audit.ts";
import { ProgramChange, SessionAdjustment } from "../changes.ts";
import { CatalogExerciseID, CustomExerciseID, ProposalID } from "../ids.ts";
import { Instant, Reason } from "../primitives.ts";
import { ProgramSpec } from "../program.ts";
import { Equipment } from "../equipment.ts";
import { LoadingType, MovementPattern, Muscle, MuscleGroup, Tracking } from "../vocab.ts";
import { ProposalRef, writeInput, writeResult } from "./envelope.ts";

/** Groups the lifter asked to keep under their weekly band; every other group must reach it. */
export const KeepUnderRange = z
  .array(MuscleGroup)
  .max(9)
  .optional()
  .describe(
    "Muscle groups the lifter asked to train less than their weekly band in topset://methodology, such as core for a lifter who skips direct core work. Left out, a new program with any group under its band is not valid. Never use it to skip work the lifter didn't ask to skip.",
  );

/** The lifter brought the program: it keeps the volume its writer gave it. */
export const AsWritten = z
  .boolean()
  .default(false)
  .describe(
    "true when the lifter brings a program someone else wrote or that they already run: a coach's, a book's, one pasted or in a photo. Muscle groups under their weekly band then warn instead of stopping it, so nothing needs adding. Leave false for a program you write.",
  );

export const ValidateProgramInput = z.object({
  program: ProgramSpec.describe(
    "The whole program: name, goal, weeks, start_on, days with their prescriptions. topset://schema/program has every field; topset://methodology the rules to write it by.",
  ),
  keep_under_range: KeepUnderRange,
  as_written: AsWritten,
});

const Finding = z.object({
  /** An error code such as unknown_exercise, or a warning code such as volume_low. */
  code: z.string().regex(/^[a-z_]+$/),
  /** Into the spec: "days[1].prescriptions[0].rest_s". */
  path: z.string(),
  message: z.string(),
});

/** One row of the fit check, in the order the lifter's review shows them. */
const FitRow = z.object({
  check: z.enum(["days", "time", "kit", "limit", "volume", "focus", "new_lifts"]),
  /** "Days", "Time", "Equipment", "Left shoulder", "Sets per muscle", "Side delts", "New lifts". */
  title: z.string(),
  /** "About 72 min on Pull. Yours are 60." */
  detail: z.string(),
  /** fix rows count toward "N things to fix"; note rows are for reading. */
  status: z.enum(["ok", "fix", "note"]),
  /** The one change that fixes it, such as "Drop 3 sets from Pull". */
  fix: z.string().nullable(),
});

/** Does the program fit the lifter's week: the card that heads their review. Nothing here blocks proposing. */
export const ProgramFit = z.object({
  fits: z.boolean(),
  to_fix: z.number().int(),
  /** "Fits your week" or "2 things to fix". */
  headline: z.string(),
  rows: z.array(FitRow),
});

export const ValidateProgramOutput = z.object({
  /** Call until true, then propose. */
  valid: z.boolean(),
  headline: z.string(),
  errors: z.array(Finding),
  warnings: z.array(Finding),
  stats: z.object({
    sessions_per_week: z.number().int(),
    sets_per_week: z.number().int(),
    minutes: z.array(z.object({ day: z.string(), min: z.number().int() })),
    hard_sets_by_group: z.array(
      z.object({
        group: MuscleGroup,
        sets: z.number(),
        target: z.string(),
        status: z.enum(["low", "low_edge", "ok", "high_edge", "high"]),
      }),
    ),
  }),
  /** What the lifter's review shows first. Fix what you can before proposing; the lifter may start it as is. */
  fit: ProgramFit,
  constraint_checks: z.array(
    z.object({ constraint: z.string(), status: z.enum(["ok", "conflict"]), note: z.string() }),
  ),
  normalized: z.object({
    /** "Push A" → "push-a", "Push A / Bench Press" → "push-a.1". */
    keys_assigned: z.record(z.string(), z.string()),
    loads_snapped: z.array(z.object({ path: z.string(), from_lb: z.number(), to_lb: z.number(), why: z.string() })),
  }),
});

export const ProposeProgramInput = z.object({
  program: ProgramSpec.describe(
    "The whole program: name, goal, weeks, start_on, days with their prescriptions. topset://schema/program has every field; topset://methodology the rules to write it by.",
  ),
  title: z
    .string()
    .min(1)
    .max(80)
    .optional()
    .describe("The review card's title. Left out, the program's name; the app shows weeks and days under it."),
  keep_under_range: KeepUnderRange,
  as_written: AsWritten,
  ...writeInput,
  reason: Reason.describe(
    'The overview the lifter reads first: what this program is for and what to focus on, in one or two plain sentences to them. Words in full, no shorthand, nothing about tools or the app. E.g. "Eight weeks to build your squat and press. Stop each set with 2 to 3 reps left, and add weight once you reach the top of the range."',
  ),
});

export const ProposeProgramOutput = z.object({ ...writeResult, proposal: ProposalRef });

export const ProposeProgramChangeInput = ProgramChange.extend({
  title: z
    .string()
    .min(1)
    .max(80)
    .describe(
      "The review card's headline, in the lifter's words, such as \"Chest-supported rows instead of barbell rows\".",
    ),
  ...writeInput,
});

/** The diff is exactly what the review card draws, so the model can use the lifter's words. */
export const ProposeProgramChangeOutput = z.object({ ...writeResult, proposal: ProposalRef, diff: Diff });

export const ProposeSessionAdjustmentInput = SessionAdjustment.extend(writeInput);

/** Accepted at once when the connection has auto-accept on. */
export const ProposeSessionAdjustmentOutput = z.object({
  ...writeResult,
  proposal: ProposalRef,
  diff: Diff,
  expires_at: Instant,
});

export const WithdrawProposalInput = z.object({
  proposal_id: ProposalID.describe("Your pending proposal's id, from the propose call or get_program's proposals."),
  reason: Reason.describe("Why, in one plain sentence to the lifter."),
});

export const WithdrawProposalOutput = z.object({
  status: z.literal("withdrawn"),
  proposal: ProposalRef.pick({ id: true, kind: true }),
});

/**
 * A lift the catalog doesn't have, added to the lifter's own exercises at
 * once, so a program can name it. Search first: most lifts are already there.
 */
export const AddExerciseInput = z.strictObject({
  name: z.string().trim().min(1).max(80).describe('The name the lifter uses, such as "Meadows row".'),
  aliases: z.array(z.string().trim().min(1).max(80)).max(5).default([]).describe("Other names it goes by."),
  movement_pattern: MovementPattern.describe(
    "How it moves, from the catalog's vocabulary: progression and the drawing follow it.",
  ),
  primary_muscles: z.array(Muscle).min(1).max(4).describe("Each counts 1 hard set toward its muscle."),
  secondary_muscles: z.array(Muscle).max(6).default([]).describe("Each counts half a set."),
  equipment: z.array(Equipment).min(1).max(4).describe("The main implement first."),
  loading_type: LoadingType.describe("What the load is: sets the weight steps the app rounds to."),
  mechanic: z.enum(["compound", "isolation"]).describe("compound: more than one joint moves."),
  laterality: z.enum(["bilateral", "unilateral"]).describe("unilateral: reps are logged per side."),
  tracking: Tracking.default("weight_reps").describe(
    "What each set records; weight and reps unless it is timed, carried or done for distance.",
  ),
  like_exercise_id: CatalogExerciseID.optional().describe(
    "A catalog lift it resembles, from search_exercises: the new one borrows its drawing. Left out, Topset picks one by pattern and equipment.",
  ),
  ...writeInput,
});

export const AddExerciseOutput = z.object({
  ...writeResult,
  exercise: z.object({ id: CustomExerciseID, name: z.string(), drawing_from: z.string() }),
});
