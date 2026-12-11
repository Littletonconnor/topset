// Who did something, and the fields every user row carries for attribution and sync.
import { z } from "zod";
import { AthleteID, ConnectionID } from "./ids.ts";
import { Instant } from "./primitives.ts";

export const ActorKind = z.enum(["user", "ai", "system", "import"]);

/** You, an AI connection, the system (progression, auto-accept) or an import. */
export const Actor = z
  .object({
    kind: ActorKind,
    /** Set exactly when kind is ai. */
    connection_id: ConnectionID.nullable(),
    /** "You", "Claude", "Strong import". */
    name: z.string().min(1).max(40),
  })
  .refine((actor) => (actor.kind === "ai") === (actor.connection_id !== null), {
    message: "connection_id is required for an ai actor and must be null otherwise",
    path: ["connection_id"],
  });

/**
 * On every user row. Nothing is hard-deleted: rows get deleted_at.
 * rev increases on each write and is what sync pushes are based on.
 */
export const rowMeta = {
  athlete_id: AthleteID,
  created_at: Instant,
  created_by: Actor,
  updated_at: Instant,
  updated_by: Actor,
  rev: z.number().int().min(0),
  deleted_at: Instant.nullable(),
};

export type Actor = z.infer<typeof Actor>;
