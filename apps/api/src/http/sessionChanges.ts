// /v1/sessions/changes: the workouts that changed since a phone last asked.
// Thin: parse, call the service.
import { Hono } from "hono";
import { SessionChangesQuery } from "@topset/schema/sessionChanges.ts";
import { addToEvent } from "../requestEvent.ts";
import { sessionChanges } from "../services/sessionChanges.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

export function sessionChangeRoutes(options: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>().get("/", async (c) => {
    const query = SessionChangesQuery.safeParse(c.req.query());
    const changes = query.success ? await sessionChanges(options.deps, c.get("caller"), query.data.since) : null;
    if (changes === null) {
      return c.json({ error: "invalid_input", message: "since is a marker, as the last read gave it." }, 400);
    }
    addToEvent({ sessions: changes.sessions.length, deleted: changes.deleted.length });
    return c.json(changes);
  });
}
