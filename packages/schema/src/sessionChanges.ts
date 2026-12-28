// The workouts that changed since a phone last asked: saved on another phone,
// logged or taken back by the lifter's AI, or deleted, however old the workout
// itself is. A marker says where the last read ended.
import { z } from "zod";
import { SessionID } from "./ids.ts";
import { Session } from "./log.ts";

/** Where a read of changes ended. Only the server that made one can read it: send it back as it came. */
export const SyncMarker = z.string().regex(/^[\w-]{1,300}$/, "Expected a marker");

export const SessionChangesQuery = z.object({
  /** Leave it out for every workout the lifter has, a page at a time. */
  since: SyncMarker.optional(),
});

/** GET /v1/sessions/changes: one page, the oldest change first. */
export const SessionChanges = z.object({
  /** Workouts saved since, whole. */
  sessions: z.array(Session),
  /** Workouts deleted since, for the phone to take away too. */
  deleted: z.array(SessionID),
  /** Send it as `since` next time. */
  marker: SyncMarker,
  /** True while another page is waiting behind the marker. */
  more: z.boolean(),
});

export type SessionChanges = z.infer<typeof SessionChanges>;
