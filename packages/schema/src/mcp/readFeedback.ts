// list_feedback: what lifters sent from Settings › Send feedback, for
// Topset's developer and their AI to read, sort and turn into work.
import { z } from "zod";
import { Feedback } from "../feedback.ts";
import { Instant } from "../primitives.ts";
import { Cursor, readEnvelope } from "./envelope.ts";

export const ListFeedbackInput = z.strictObject({
  /** Only feedback that reached Topset after this time: pass the received_at of the newest one you have seen. */
  since: Instant.optional(),
  limit: z.number().int().min(1).max(100).default(50),
  cursor: Cursor.optional(),
});

export const FeedbackItem = Feedback.pick({
  id: true,
  athlete_id: true,
  body: true,
  app_version: true,
  device: true,
  screen: true,
  sent_at: true,
}).extend({
  /** When it reached Topset. Newest first; use the first item's as the next since. */
  received_at: Instant,
});

export const ListFeedbackOutput = z.object({
  ...readEnvelope,
  feedback: z.array(FeedbackItem),
});
