// The log: workouts, the exercises in them, and the sets. Sets are the core
// record: edits are tracked, never silent.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { ExerciseID, ProgramID, ProposalID, SessionExerciseID, SessionID, SetID, VersionID } from "./ids.ts";
import { DayKey, Instant, Lb, LocalDate, NoteBody, Range, Rpe, SlotKey, StoredCount, TimeZone } from "./primitives.ts";

/**
 * failure: a rep was missed. mini: more reps after a short pause at the same
 * load (rest-pause, myo-reps); drop: more reps at a lighter load with no rest.
 * A mini or drop belongs to the working set logged before it.
 */
export const SetType = z.enum(["warmup", "working", "drop", "failure", "mini"]);

export const LoggedVia = z.enum(["row", "dock", "live_activity", "watch", "agent", "import"]);

export const ReadinessBand = z.enum(["green", "yellow", "red", "none"]);

/**
 * One set. Which fields must be present depends on the exercise's tracking
 * (weight_reps needs load_lb and reps, time needs duration_s); the API checks
 * that against the catalog, since the set alone does not know its exercise.
 */
export const LoggedSet = z.object({
  id: SetID,
  ...rowMeta,
  /** Order within the exercise, warm-ups first. */
  position: StoredCount.min(1),
  type: SetType.default("working"),
  amrap: z.boolean().default(false),
  /** External load. Added load for BW+ sets; assistance for assisted sets. */
  load_lb: Lb.nullable(),
  /**
   * The load looks mistyped (1,850 for 185) and the lifter hasn't fixed or confirmed it. The set's reps count;
   * its load stays out of bests, targets and what friends see.
   */
  load_in_doubt: z.boolean().default(false),
  /** Per side when unilateral. */
  reps: z.number().int().min(0).max(100).nullable(),
  /** Only when left and right are logged apart. */
  side: z.enum(["left", "right"]).nullable(),
  duration_s: StoredCount.min(1).nullable(),
  distance_m: z.number().min(0).nullable(),
  /** null = not logged. */
  rpe: Rpe.nullable(),
  /** When the check was tapped. */
  completed_at: Instant,
  logged_via: LoggedVia,
  /** The pre-filled target, so "as prescribed" and "nudged" can be told apart. */
  planned: z.object({ load_lb: Lb.nullable(), reps: z.number().int().min(0).nullable() }).nullable(),
  /** Each edit also writes a ChangeEvent with before and after. */
  edit_count: StoredCount.default(0),
});

/** One split of a run: a whole mile or km, the last one shorter. */
export const RunSplit = z.object({
  meters: z.number().min(1).max(50_000),
  seconds: z.number().int().min(1).max(86_400),
  /** Null when nothing measured heart rate. */
  avg_bpm: z.number().int().min(30).max(250).nullable(),
});

/** How hard a piece of cardio felt, in words. Never RPE, which is reps in reserve. */
export const CardioEffort = z.enum(["easy", "moderate", "hard", "all_out"]);

/**
 * What cardio adds to its distance and time: heart rate, how hard it felt and, on foot, splits. Every field
 * is null or empty when nothing measured it; a typed run may hold only an
 * average heart rate. Pace is computed, never stored.
 */
export const RunDetail = z.object({
  avg_bpm: z.number().int().min(30).max(250).nullable(),
  max_bpm: z.number().int().min(30).max(250).nullable(),
  elevation_gain_m: z.number().min(0).max(20_000).nullable(),
  /** Counted on a walk or a treadmill run; missing on runs saved before steps were kept. */
  steps: z.number().int().min(1).max(500_000).nullable().optional(),
  /** Null until the lifter says; missing on cardio saved before it was asked. */
  effort: CardioEffort.nullable().optional(),
  /** Seconds in heart rate zones 1 to 5; null when nothing measured heart rate. */
  zone_seconds: z.array(z.number().int().min(0).max(86_400)).length(5).nullable().optional(),
  /** Per mile for a lifter on pounds when it was recorded, per km on kilograms. */
  splits: z.array(RunSplit).max(200),
});

/** The plan for one exercise as it stood that day. Adherence compares against it. */
export const PrescriptionSnapshot = z.object({
  sets: z.number().int().min(1).max(10),
  reps: Range.nullable(),
  load_lb: Lb.nullable(),
  rpe: Range.nullable(),
  /** "3 × 6–8 @ 8 · 185 lb". */
  display: z.string().min(1).max(80),
});

/** A HIIT workout's rests, the same on each of its moves. The moves share a superset letter and are done in rounds. */
export const Circuit = z.object({
  /** Between one move and the next, in seconds. */
  move_rest_s: z.number().int().min(0).max(3600),
  /** After each round, in seconds. */
  round_rest_s: z.number().int().min(0).max(3600),
});

export const SessionExercise = z.object({
  id: SessionExerciseID,
  ...rowMeta,
  /** What was done, even if swapped mid-workout. */
  exercise_id: ExerciseID,
  /** The prescription it fulfilled. null if added on the fly. */
  slot_key: SlotKey.nullable(),
  position: StoredCount.min(1),
  superset: z.string().length(1).nullable(),
  prescribed: PrescriptionSnapshot.nullable(),
  /** As long as the phone lets a lifter write, so no note keeps a workout from saving. */
  note: z.string().max(1000).nullable(),
  /** Room for drop-set and back-off marathons: a workout over a limit is never saved at all. */
  sets: z.array(LoggedSet).max(100),
  /** Heart rate, effort and splits of a run, walk or any other cardio; null for a lift. */
  run: RunDetail.nullable().default(null),
  /** Set on a HIIT workout's moves; missing on workouts saved before it was kept, null for any other lift. */
  circuit: Circuit.nullable().optional(),
});

/** One workout. */
export const Session = z.object({
  id: SessionID,
  ...rowMeta,
  /** The day's name, or "Workout" when ad hoc. */
  name: z.string().min(1).max(40),
  /** Both null for an ad-hoc session. */
  program_id: ProgramID.nullable(),
  version_id: VersionID.nullable(),
  day_key: DayKey.nullable(),
  week: StoredCount.min(1).nullable(),
  status: z.enum(["in_progress", "completed", "discarded"]),
  /** Stored with tz so Monday's workout stays Monday after travel. */
  local_date: LocalDate,
  tz: TimeZone,
  started_at: Instant.nullable(),
  ended_at: Instant.nullable(),
  /** Total paused time. Duration = ended_at − started_at − paused_s. */
  paused_s: StoredCount.default(0),
  source: z.enum(["app", "watch", "agent", "import", "health"]),
  /** An accepted one-off session Proposal. */
  adjustment_id: ProposalID.nullable(),
  /** Frozen at the start. */
  readiness: z.object({ band: ReadinessBand, score: z.number().int().min(0).max(100).nullable() }).nullable(),
  /** At the time; bodyweight sets use it. */
  bodyweight_lb: Lb.nullable(),
  note: NoteBody.nullable(),
  /** The Apple Health workout written on finish. */
  health_workout_id: z.string().max(64).nullable(),
  exercises: z.array(SessionExercise).max(60),
});

export type SetType = z.infer<typeof SetType>;
export type LoggedSet = z.infer<typeof LoggedSet>;
export type SessionExercise = z.infer<typeof SessionExercise>;
export type CardioEffort = z.infer<typeof CardioEffort>;
export type RunDetail = z.infer<typeof RunDetail>;
export type Circuit = z.infer<typeof Circuit>;
export type Session = z.infer<typeof Session>;
