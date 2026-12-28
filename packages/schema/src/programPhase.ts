// A program of several phases, such as four weeks of building and then four
// heavier ones. Each phase is kept as a program of its own, with its own weeks,
// days and history; these fields join them in order.
import { z } from "zod";
import { ProgramID } from "./ids.ts";

/** A year of 6-week phases, and as many as fit under one picture. */
export const MAX_PHASES = 8;

/** "Build", "Heavier": what the phase is for. */
export const PhaseName = z.string().min(1).max(24);

/** Where a program sits in its phases: "phase 2 of 3". */
export const ProgramPhase = z.object({
  /** The first phase's program id, the same on every phase. */
  series_id: ProgramID,
  number: z.number().int().min(1).max(MAX_PHASES),
  of: z.number().int().min(2).max(MAX_PHASES),
  name: PhaseName,
});

export type ProgramPhase = z.infer<typeof ProgramPhase>;
