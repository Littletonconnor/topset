// You: who the lifter is, how the app behaves, and what each gym can load.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { AthleteID, ExerciseID, GymID, SettingsID } from "./ids.ts";
import { Goal, Lb, LocalDate, LocalTime, TimeZone, Weekday, WeightUnit } from "./primitives.ts";
import { ProgressionRule } from "./program.ts";
import { Equipment } from "./equipment.ts";

/** "left shoulder, no overhead pressing". AIs must read and respect these. */
export const Constraint = z.object({
  area: z.string().min(1).max(40),
  note: z.string().min(1).max(280),
  since: LocalDate.nullable(),
});

/**
 * A note pinned to one exercise, shown under its name every time it comes up:
 * machine settings and cues ("Seat 4, pin 6"). AIs read these with the lifter.
 */
export const ExerciseNote = z.object({
  exercise_id: ExerciseID,
  note: z.string().min(1).max(280),
});

/** Every pinned note, one per exercise at most. */
export const ExerciseNotes = z
  .array(ExerciseNote)
  .max(500)
  .refine((notes) => new Set(notes.map((pinned) => pinned.exercise_id)).size === notes.length, {
    message: "One note per exercise.",
  });

export const Athlete = z.object({
  id: AthleteID,
  ...rowMeta,
  /** Shown to AIs so reports can address the lifter. */
  display_name: z.string().min(1).max(40),
  /** Home time zone for weeks and readiness days. */
  tz: TimeZone,
  experience: z.enum(["new", "intermediate", "advanced"]),
  goal: Goal,
  /**
   * False until the lifter says what they train for and how long they have
   * lifted: signing up asks neither, and until then experience and goal hold
   * defaults. Phones that asked at sign-up send none.
   */
  basics_answered: z.boolean().default(true),
  /** The lifter's own words: "bench 275 by summer". */
  goal_note: z.string().max(280).nullable(),
  schedule: z.object({
    days: z.array(Weekday).max(7),
    session_minutes: z.number().int().min(10).max(240),
  }),
  constraints: z.array(Constraint).max(20),
  exercise_notes: ExerciseNotes.default([]),
  /** Latest value, mirrored from Metric. Used for bodyweight sets. */
  bodyweight_lb: Lb.nullable(),
  /** Optional, never required. Helps readiness baselines. */
  birth_year: z.number().int().min(1900).max(2100).nullable(),
  sex: z.enum(["female", "male", "other"]).nullable(),
});

/** Default "next weight up" per loading type. */
export const StepsLb = z.object({ barbell: Lb, dumbbell: Lb, machine: Lb, cable: Lb });

export const Notify = z.object({
  rest_done: z.boolean(),
  ai_drafts: z.boolean(),
  reminder: z.boolean(),
  reminder_time: LocalTime.nullable(),
  still_running: z.boolean(),
  new_bests: z.boolean(),
  weekly_summary: z.boolean(),
  /** "Your week with Alex is in", once when a challenge ends. */
  challenge_results: z.boolean().default(true),
});

/** One per athlete. Auto-accept is not here: it lives on each AiConnection. */
export const Settings = z.object({
  id: SettingsID,
  ...rowMeta,
  /** Used when a prescription has no rest. */
  rest_compound_s: z.number().int().min(15).max(600),
  rest_accessory_s: z.number().int().min(15).max(600),
  /** Start the timer when a set is logged. */
  rest_autostart: z.boolean(),
  /** Never asked on warm-ups. */
  rpe_prompt: z.enum(["never", "working", "every"]),
  /** Copied into each new program. */
  default_progression: ProgressionRule,
  steps_lb: StepsLb,
  suggest_warmups: z.boolean(),
  /** Does nothing. Kept so app builds from before 16 Dec, which require it, still read settings; drop it once they are gone. */
  show_last_time: z.boolean().default(true),
  keep_awake: z.boolean(),
  appearance: z.enum(["system", "light", "dark"]),
  /** Full plays every set; minimal keeps rest over, new bests, workout done and errors. */
  haptics: z.enum(["full", "minimal", "off"]),
  /** The rest-over, new-best and workout-done sounds. Phones from before sounds send none. */
  sounds: z.boolean().default(true),
  notify: Notify,
  live_activity: z.boolean(),
  /** How loads read and are typed. Phones from before units existed send none. */
  units: WeightUnit.default("lb"),
});

/** Any suggested load snaps to something this gym can load. */
export const Gym = z.object({
  id: GymID,
  ...rowMeta,
  name: z.string().min(1).max(40),
  /** Exactly one per athlete. */
  is_default: z.boolean(),
  bar_lb: Lb,
  /** Plate sizes owned in pairs: [45, 35, 25, 10, 5, 2.5, 1.25]. */
  plates_lb: z.array(Lb.positive()).max(20),
  dumbbells: z.object({ min_lb: Lb, max_lb: Lb, step_lb: Lb.positive() }),
  /** Smallest stack jump; also used for cables. */
  machine_step_lb: Lb.positive(),
  /** Filters search and validates AI programs. */
  equipment: z.array(Equipment),
  /** Equipment the full list doesn't have, in the lifter's own words. AIs read it with the lifter. */
  own_equipment: z.array(z.string().min(1).max(60)).max(50).optional(),
  /** Exercises the lifter took out. Search, swaps and new programs leave them out; past workouts keep them. */
  removed_exercises: z.array(ExerciseID).max(3000).optional(),
});

/** The server owns these on every row; a phone's upload leaves them out. */
const META_KEYS = {
  athlete_id: true,
  created_at: true,
  created_by: true,
  updated_at: true,
  updated_by: true,
  rev: true,
  deleted_at: true,
} as const;

/**
 * What the phone sends for the lifter: everything but the id, which comes from
 * sign-in. A phone from before pinned notes sends no exercise_notes, and one
 * that asked the basics at sign-up no basics_answered; the saved ones stay.
 */
export const AthleteProfile = Athlete.omit({ id: true, ...META_KEYS }).extend({
  basics_answered: z.boolean().optional(),
  exercise_notes: ExerciseNotes.optional(),
});

/**
 * The lifter's settings as the phone sends them, whole. A phone from before a
 * setting existed leaves it out, and the saved one stays as it is.
 */
export const SettingsSpec = Settings.omit(META_KEYS).extend({
  show_last_time: z.boolean().optional(),
  sounds: z.boolean().optional(),
  units: WeightUnit.optional(),
});

/** One gym as the phone sends it, whole, under the id the phone made. */
export const GymSpec = Gym.omit(META_KEYS);

export type Constraint = z.infer<typeof Constraint>;
export type ExerciseNote = z.infer<typeof ExerciseNote>;
export type Athlete = z.infer<typeof Athlete>;
export type Settings = z.infer<typeof Settings>;
export type Gym = z.infer<typeof Gym>;
export type AthleteProfile = z.infer<typeof AthleteProfile>;
export type SettingsSpec = z.infer<typeof SettingsSpec>;
export type GymSpec = z.infer<typeof GymSpec>;

/** Delete account's first step for a lifter who signed in with Apple: a fresh code that lets Topset end Apple's grant. */
export const AppleRevoke = z.object({
  /** ASAuthorizationAppleIDCredential.authorizationCode, as UTF-8 text. Single use, valid five minutes. */
  authorization_code: z.string().min(1).max(2000),
});
export type AppleRevoke = z.infer<typeof AppleRevoke>;
