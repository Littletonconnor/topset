// Set styles: how each set of a prescription is done, and the settings that
// rest-pause, myo-reps and drop sets take.
import { z } from "zod";

/**
 * How each set is done. top_backoff: one top set, the rest at −backoff_pct.
 * rest_pause: each set, then mini_sets more at the same load after pause_s.
 * myo_reps: an activation set, then minis of 3–5 at the same load until one
 * comes in under 3 (or mini_sets of them). drop: each set, then mini_sets
 * drops at −drop_pct each, with no rest.
 */
export const SetScheme = z.enum(["straight", "top_backoff", "rest_pause", "myo_reps", "drop"]);

/** The settings rest-pause, myo-reps and drop sets read. */
export const setStyleFields = {
  /** Minis after each set: rest-pause and drop 1–3 (validate_program refuses more); myo-reps up to 5, null = until one comes in under 3. */
  mini_sets: z.number().int().min(1).max(5).nullable(),
  /** Seconds between a set's parts: rest-pause 10–30, myo-reps about 5. */
  pause_s: z.number().int().min(3).max(30).nullable(),
  /** How much lighter each drop is. */
  drop_pct: z.number().int().min(10).max(40).nullable(),
};

/** The same settings, null when left out. */
export const setStyleDefaults = {
  mini_sets: setStyleFields.mini_sets.default(null),
  pause_s: setStyleFields.pause_s.default(null),
  drop_pct: setStyleFields.drop_pct.default(null),
};

export type SetScheme = z.infer<typeof SetScheme>;
