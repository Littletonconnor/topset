// /v1/sessions: the app's workouts. Thin: parse, call a service, shape the reply.
import { Hono } from "hono";
import { z } from "zod";
import { SessionID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { LocalDate } from "@topset/schema/primitives.ts";
import { deleteSession, saveSession } from "../services/log-session.ts";
import { getSession, listSessions } from "../services/sessions.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

const Window = z.object({ from: LocalDate, to: LocalDate });

export function sessionRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/", async (c) => {
      const window = Window.safeParse(c.req.query());
      if (!window.success) return c.json({ error: "invalid_input", message: "Give from and to as local dates." }, 400);
      return c.json({ sessions: await listSessions(deps, c.get("caller"), window.data) });
    })
    .get("/:id", async (c) => {
      const id = SessionID.safeParse(c.req.param("id"));
      const session = id.success ? await getSession(deps, c.get("caller"), id.data) : null;
      return session === null ? c.json({ error: "not_found" }, 404) : c.json(session);
    })
    .put("/:id", async (c) => {
      const body: unknown = await c.req.json().catch(() => null);
      const session = Session.safeParse(body);
      if (!session.success || session.data.id !== c.req.param("id")) {
        return c.json({ error: "invalid_input", message: "Send a whole Session whose id matches the path." }, 400);
      }
      await saveSession(deps, c.get("caller"), session.data);
      return c.body(null, 204);
    })
    .delete("/:id", async (c) => {
      const id = SessionID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteSession(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}
