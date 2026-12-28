// What a link looks like in Messages: the picture the phone draws for a friend
// link, a program or a workout, and the page a workout or PR link opens. A
// page's words are written on the phone, where Show weights was answered, so a
// weight kept private never leaves it. MCP never reads this.
import { z } from "zod";
import { PhotoSpec } from "./friendPhotos.ts";
import { SessionID } from "./ids.ts";

/** One lift on a workout link's page. */
export const WorkoutLinkLine = z.object({
  /** "Back Squat". */
  name: z.string().trim().min(1).max(100),
  /** "255 lb × 6", or "5 sets" with weights hidden. */
  figure: z.string().trim().min(1).max(60),
  /** A new best in the workout, tagged PR. */
  best: z.boolean(),
});

/** A finished workout, or one PR from it, sent as a link. */
export const WorkoutLinkSpec = z.object({
  session_id: SessionID,
  kind: z.enum(["workout", "best"]),
  /** The workout, "Lower", or for a PR its lift, "Back Squat". */
  name: z.string().trim().min(1).max(100),
  /** "14 sets, 2 PRs" or "255 lb × 6"; null for a PR with weights hidden. */
  detail: z.string().trim().min(1).max(100).nullable(),
  /** Every lift in the order done; empty for a PR. */
  lines: z.array(WorkoutLinkLine).max(60),
  /** The picture Messages shows, 1200 × 630. */
  jpeg_base64: PhotoSpec.shape.jpeg_base64,
});

export type WorkoutLinkLine = z.infer<typeof WorkoutLinkLine>;
export type WorkoutLinkSpec = z.infer<typeof WorkoutLinkSpec>;
