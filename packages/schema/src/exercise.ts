// The exercise library: the catalog's fields, unchanged, plus ownership.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { AthleteID, CatalogExerciseID, CustomExerciseID, ExerciseID } from "./ids.ts";
import {
  DistanceUnit,
  Equipment,
  EquipmentBadge,
  ExerciseIcon,
  LoadingType,
  MovementPattern,
  Muscle,
  Tracking,
} from "./vocab.ts";

const exerciseFields = {
  name: z.string().min(1).max(80),
  aliases: z.array(z.string().min(1)),
  movement_pattern: MovementPattern,
  /** Count 1 hard set each toward volume. */
  primary_muscles: z.array(Muscle).min(1),
  /** Count 0.5 hard set each. */
  secondary_muscles: z.array(Muscle),
  /** The first item is the main implement. */
  equipment: z.array(Equipment).min(1),
  loading_type: LoadingType,
  mechanic: z.enum(["compound", "isolation"]),
  /** Unilateral reps are per side. */
  laterality: z.enum(["bilateral", "unilateral"]),
  tracking: Tracking,
  /** For exercises with distance: the scale it shows on. null for every other exercise. */
  distance_unit: DistanceUnit.nullable().default(null),
  icon: ExerciseIcon,
  equipment_badge: EquipmentBadge,
};

/** One row of packages/catalog/exercises.json, exactly as generated. */
export const CatalogExercise = z.object({
  id: CatalogExerciseID,
  ...exerciseFields,
  /** Two or three short form cues ("Brace, then sit down between your heels"); empty for most lifts. */
  cues: z.array(z.string().min(1).max(80)).max(3).default([]),
});

/** An exercise as the app and API see it: catalog rows are shared and read-only; custom rows belong to one athlete. */
export const Exercise = z.object({
  id: ExerciseID,
  source: z.enum(["catalog", "custom"]),
  /** null for catalog rows. */
  athlete_id: AthleteID.nullable(),
  ...exerciseFields,
  /** Paused bench → bench press. Groups progress. */
  variant_of: ExerciseID.nullable(),
  /** Per athlete: hide a catalog exercise from search. */
  hidden: z.boolean(),
  /** Lets the phone update its copy of the catalog. */
  catalog_version: z.string().regex(/^\d+\.\d+\.\d+$/),
});

/**
 * An exercise the lifter made, as the phone sends it: the catalog's fields, so
 * volume, progression and the drawings treat it like any catalog row.
 */
export const CustomExerciseSpec = z.object({ id: CustomExerciseID, ...exerciseFields });

/** A stored custom exercise. It belongs to one athlete; nobody else sees it. */
export const CustomExercise = z.object({ ...CustomExerciseSpec.shape, ...rowMeta });

export type CatalogExercise = z.infer<typeof CatalogExercise>;
export type Exercise = z.infer<typeof Exercise>;
export type CustomExerciseSpec = z.infer<typeof CustomExerciseSpec>;
export type CustomExercise = z.infer<typeof CustomExercise>;
