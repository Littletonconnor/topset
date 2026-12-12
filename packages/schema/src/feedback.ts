// Feedback: one message a lifter sends about the app from Settings › Send
// feedback, with the app version, device and screen it was sent from. The
// lifter writes it; only the developer reads it, through list_feedback.
import { z } from "zod";
import { rowMeta } from "./attribution.ts";
import { FeedbackID } from "./ids.ts";
import { Instant } from "./primitives.ts";

/** The most a lifter types in one message. */
export const FEEDBACK_MAX_CHARS = 2000;

export const Feedback = z.object({
  id: FeedbackID,
  ...rowMeta,
  /** What the lifter typed. */
  body: z.string().trim().min(1).max(FEEDBACK_MAX_CHARS),
  /** "1.0 (42)": the app's version and build. */
  app_version: z.string().min(1).max(40),
  /** "iPhone17,1 · iOS 26.2". */
  device: z.string().min(1).max(80),
  /** The screen the lifter sent it from, such as "settings". */
  screen: z.string().min(1).max(60).nullable(),
  /** When the lifter tapped Send, by the phone's clock; it may reach the server later. */
  sent_at: Instant,
});

/** A message as the phone sends it: its own id, so a retry stores it once. */
export const FeedbackSpec = Feedback.pick({
  id: true,
  body: true,
  app_version: true,
  device: true,
  screen: true,
  sent_at: true,
});

export type Feedback = z.infer<typeof Feedback>;
export type FeedbackSpec = z.infer<typeof FeedbackSpec>;
