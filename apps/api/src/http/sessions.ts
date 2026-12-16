// /v1/sessions: the app's workouts. Thin: parse, call a service, shape the reply.
import { Hono } from "hono";
import { SessionID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { DateWindow } from "@topset/schema/primitives.ts";
import { deleteSession, saveSession } from "../services/logSession.ts";
import { measuredSession } from "../services/setMeasures.ts";
import { earlierSessionDate, getSession, listSessions } from "../services/sessions.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";

export function sessionRoutes(options: Pick<HttpOptions, "deps" | "logger">) {
  const { deps, logger } = options;
  return new Hono<HttpEnv>()
    .get("/", async (c) => {
      const window = DateWindow.safeParse(c.req.query());
      if (!window.success) {
        return c.json({ error: "invalid_input", message: "Give from and to as local dates." }, 400);
      }
      const caller = c.get("caller");
      const [sessions, earlier] = await Promise.all([
        listSessions(deps, caller, window.data),
        earlierSessionDate(deps, caller, window.data.from),
      ]);
      return c.json({ sessions, earlier });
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
      const { session: measured, gaps } = measuredSession(session.data);
      if (gaps.count > 0) {
        logger.log("warn", "sets missing their measure", { count: gaps.count, trackings: gaps.trackings.join(",") });
      }
      const refused = await saveSession(deps, c.get("caller"), measured);
      if (refused !== null) {
        return c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));
      }
      return c.body(null, 204);
    })
    .delete("/:id", async (c) => {
      const id = SessionID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteSession(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}
