// The log: workouts, the exercises in them, and their sets. Children carry the
// owner in their key and point at their parent through it, so a set can never
// hang under another athlete's session.
//
// Each table has one more index than Drizzle can write down, because Drizzle has
// no INCLUDE: sessions_history, session_exercises_history and sets_history, from
// the migration "history_indexes". They hold every column a lifter's training
// history is read from (services/historyQuery.ts), so it comes from a few pages in a
// row and not from a page of the table for each workout. A new column there goes
// in its index too, in a new migration; test/historyIndexes.test.ts fails until it does.
import {
  doublePrecision,
  foreignKey,
  integer,
  jsonb,
  primaryKey,
  text,
  boolean,
  date,
  index,
} from "drizzle-orm/pg-core";
import type { Circuit, PrescriptionSnapshot, RunDetail } from "@topset/schema/log.ts";
import type { z } from "zod";
import { athletes } from "./athletes.ts";
import { instant, rowColumns } from "./columns.ts";
import { topset } from "./namespace.ts";
import type {
  ExerciseID,
  ProgramID,
  ProposalID,
  SessionExerciseID,
  SessionID,
  SetID,
  VersionID,
} from "@topset/schema/ids.ts";
import type { Rpe } from "@topset/schema/primitives.ts";

interface Readiness {
  band: "green" | "yellow" | "red" | "none";
  score: number | null;
}

export const sessions = topset
  .table(
    "sessions",
    {
      id: text("id").$type<SessionID>().notNull(),
      ...rowColumns(),
      name: text("name").notNull(),
      programId: text("program_id").$type<ProgramID>(),
      versionId: text("version_id").$type<VersionID>(),
      dayKey: text("day_key"),
      week: integer("week"),
      status: text("status", { enum: ["in_progress", "completed", "discarded"] }).notNull(),
      localDate: date("local_date", { mode: "string" }).notNull(),
      tz: text("tz").notNull(),
      startedAt: instant("started_at"),
      endedAt: instant("ended_at"),
      pausedS: integer("paused_s").notNull().default(0),
      source: text("source", { enum: ["app", "watch", "agent", "import", "health"] }).notNull(),
      adjustmentId: text("adjustment_id").$type<ProposalID>(),
      readiness: jsonb("readiness").$type<Readiness>(),
      bodyweightLb: doublePrecision("bodyweight_lb"),
      note: text("note"),
      healthWorkoutId: text("health_workout_id"),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId], foreignColumns: [athletes.id] }),
      // What changed since a phone last asked (services/sessionChanges.ts).
      index().on(table.athleteId, table.updatedAt, table.id),
    ],
  )
  .enableRLS();

export const sessionExercises = topset
  .table(
    "session_exercises",
    {
      id: text("id").$type<SessionExerciseID>().notNull(),
      ...rowColumns(),
      sessionId: text("session_id").$type<SessionID>().notNull(),
      exerciseId: text("exercise_id").$type<ExerciseID>().notNull(),
      slotKey: text("slot_key"),
      position: integer("position").notNull(),
      superset: text("superset"),
      prescribed: jsonb("prescribed").$type<z.infer<typeof PrescriptionSnapshot>>(),
      note: text("note"),
      run: jsonb("run").$type<RunDetail>(),
      circuit: jsonb("circuit").$type<Circuit>(),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({ columns: [table.athleteId, table.sessionId], foreignColumns: [sessions.athleteId, sessions.id] }),
      index().on(table.athleteId, table.exerciseId),
    ],
  )
  .enableRLS();

export const sets = topset
  .table(
    "sets",
    {
      id: text("id").$type<SetID>().notNull(),
      ...rowColumns(),
      sessionExerciseId: text("session_exercise_id").$type<SessionExerciseID>().notNull(),
      position: integer("position").notNull(),
      type: text("type", { enum: ["warmup", "working", "drop", "failure", "mini"] }).notNull(),
      amrap: boolean("amrap").notNull().default(false),
      loadLb: doublePrecision("load_lb"),
      loadInDoubt: boolean("load_in_doubt").notNull().default(false),
      reps: integer("reps"),
      side: text("side", { enum: ["left", "right"] }),
      durationS: integer("duration_s"),
      distanceM: doublePrecision("distance_m"),
      rpe: doublePrecision("rpe").$type<Rpe>(),
      completedAt: instant("completed_at").notNull(),
      loggedVia: text("logged_via", { enum: ["row", "dock", "live_activity", "watch", "agent", "import"] }).notNull(),
      planned: jsonb("planned").$type<{ load_lb: number | null; reps: number | null }>(),
      editCount: integer("edit_count").notNull().default(0),
    },
    (table) => [
      primaryKey({ columns: [table.athleteId, table.id] }),
      foreignKey({
        columns: [table.athleteId, table.sessionExerciseId],
        foreignColumns: [sessionExercises.athleteId, sessionExercises.id],
      }),
    ],
  )
  .enableRLS();
