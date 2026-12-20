// Ran with a friend (RFC 0030, part 10): after a run, the runner names
// friends who ran with them; each says yes or no. A yes links the friend's own
// run that started within 30 minutes, or adds one to their log with the same
// distance and time. Friends see distance and time, never heart rate, splits
// or a route. Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID, RanWithID, SessionID } from "./ids.ts";
import { LocalDate } from "./primitives.ts";

/** PUT /v1/friends/runs/{sessionId}/with: the friends who ran with the caller. */
export const RanWithSpec = z.object({
  friend_ids: z.array(AthleteID).min(1).max(10),
});

/** POST /v1/friends/runs/asks/{id}/answer. */
export const RanWithAnswer = z.object({
  yes: z.boolean(),
});

/** A friend's ask, waiting on the reader: "Ana ran with you?" */
export const RanWithAsk = z.object({
  id: RanWithID,
  from_id: AthleteID,
  from_name: z.string(),
  local_date: LocalDate,
  metres: z.number(),
  /** Null when the run has no time. */
  seconds: z.number().nullable(),
  /** The reader's own run that started within 30 minutes, which a yes links; null means a yes adds one. */
  match: SessionID.nullable(),
});

/** One friend on one of the reader's runs: asked and waiting, or both said yes. */
export const RanWithLink = z.object({
  id: RanWithID,
  /** The reader's run. */
  session_id: SessionID,
  friend_id: AthleteID,
  display_name: z.string(),
  state: z.enum(["asked", "together"]),
});

/** GET /v1/friends/runs. */
export const RunsTogether = z.object({
  /** Asks waiting on the reader, newest first. */
  asks: z.array(RanWithAsk),
  /** Who the reader ran with, on their own runs of the last year. */
  links: z.array(RanWithLink),
});

/** GET /v1/friends/runs/{sessionId}/nearby: friends whose own run started within 30 minutes. */
export const RunNearby = z.object({
  friend_ids: z.array(AthleteID),
});

export type RanWithSpec = z.infer<typeof RanWithSpec>;
export type RanWithAnswer = z.infer<typeof RanWithAnswer>;
export type RanWithAsk = z.infer<typeof RanWithAsk>;
export type RanWithLink = z.infer<typeof RanWithLink>;
export type RunsTogether = z.infer<typeof RunsTogether>;
export type RunNearby = z.infer<typeof RunNearby>;
