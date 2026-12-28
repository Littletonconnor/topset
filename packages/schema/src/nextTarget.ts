// The load and reps the next session opens a slot with.
import { z } from "zod";
import { Actor, rowMeta } from "./attribution.ts";
import { ProgramID, SessionID } from "./ids.ts";
import { Lb, Range, SlotKey } from "./primitives.ts";

/** What the next session pre-fills: 190 × 6–8. Unique per program and slot. */
export const NextTarget = z.object({
  ...rowMeta,
  program_id: ProgramID,
  slot_key: SlotKey,
  load_lb: Lb.nullable(),
  /** null for exercises without reps. */
  reps: Range.nullable(),
  /** Seconds per set, for exercises with time. */
  seconds: Range.nullable().default(null),
  /** Metres per set, for exercises with distance. */
  distance_m: Range.nullable().default(null),
  decision: z.enum(["add_load", "add_reps", "add_time", "add_distance", "hold", "drop", "deload", "first_time"]),
  /** House voice: "Hit 8, 8, 8. Adding 5 lb." */
  because: z.string().min(1).max(80),
  set_by: Actor,
  from_session_id: SessionID.nullable(),
});

export type NextTarget = z.infer<typeof NextTarget>;
