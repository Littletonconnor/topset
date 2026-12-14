// The switches the lifter sets on one AI connection, in You › AI connections.
import type { z } from "zod";
import { AiConnection } from "./audit.ts";

/**
 * Sent whole, so a missing switch can't reset to a default. The one
 * exception is posts_to_home: app builds from before that switch leave it
 * out, and the connection then keeps what it has.
 */
export const ConnectionPreferences = AiConnection.pick({
  auto_accept: true,
  save_reports: true,
  shares_health: true,
  posts_to_home: true,
}).partial({ posts_to_home: true });

export type ConnectionPreferences = z.infer<typeof ConnectionPreferences>;
