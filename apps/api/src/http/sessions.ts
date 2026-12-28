// /v1/sessions: the app's workouts. Thin: parse, call a service, shape the reply.
import { Hono } from "hono";
import { SessionID } from "@topset/schema/ids.ts";
import { Session } from "@topset/schema/log.ts";
import { DateWindow } from "@topset/schema/primitives.ts";
import { SessionBase } from "@topset/schema/routes.ts";
import { deleteSession, saveSessionOn } from "../services/logSession.ts";
import type { BaseRev } from "../services/logSession.ts";
import { markerNow } from "../services/sessionChanges.ts";
import { measuredSession } from "../services/setMeasures.ts";
import { earlierSessionDate, getSession, listSessions } from "../services/sessions.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { readBody } from "./readBody.ts";
import { addToEvent } from "../requestEvent.ts";

/** What `base_rev` names. An app that leaves it out replaces whatever is stored. */
function baseOf(text: string | undefined): BaseRev {
  return text === undefined || text === "any" || text === "none" ? (text ?? "any") : Number(text);
}

export function sessionRoutes(options: Pick<HttpOptions, "deps" | "logger">) {
  const { deps, logger } = options;
  return new Hono<HttpEnv>()
    .get("/", async (c) => {
      const window = DateWindow.safeParse(c.req.query());
      if (!window.success) {
        return c.json({ error: "invalid_input", message: "Give from and to as local dates." }, 400);
      }
      const caller = c.get("caller");
      // Before the read, so a change that lands during it is heard again rather than missed.
      const marker = markerNow(deps);
      const [sessions, earlier] = await Promise.all([
        listSessions(deps, caller, window.data),
        earlierSessionDate(deps, caller, window.data.from),
      ]);
      return c.json({ sessions, earlier, marker });
    })
    .get("/:id", async (c) => {
      const id = SessionID.safeParse(c.req.param("id"));
      const session = id.success ? await getSession(deps, c.get("caller"), id.data) : null;
      return session === null ? c.json({ error: "not_found" }, 404) : c.json(session);
    })
    .put("/:id", async (c) => {
      const session = await readBody(c, Session);
      if (!session.success || session.data.id !== c.req.param("id")) {
        return c.json({ error: "invalid_input", message: "Send a whole Session whose id matches the path." }, 400);
      }
      const query = SessionBase.safeParse(c.req.query());
      if (!query.success) {
        return c.json({ error: "invalid_input", message: "base_rev is a revision, none or any." }, 400);
      }
      const { session: measured, gaps } = measuredSession(session.data);
      if (gaps.count > 0) {
        logger.log("warn", "sets missing their measure", { count: gaps.count, trackings: gaps.trackings.join(",") });
      }
      const base = baseOf(query.data.base_rev);
      const saved = await saveSessionOn(deps, c.get("caller"), { session: measured, base });
      if ("error" in saved) {
        return c.json({ error: saved.error.code, message: saved.error.message }, failureStatus(saved));
      }
      if ("stale" in saved) {
        addToEvent({ stale_base: true });
        return c.json({ error: "stale_base", message: "Another phone changed this workout. Read it first." }, 412);
      }
      return query.data.base_rev === undefined ? c.body(null, 204) : c.json({ rev: saved.rev });
    })
    .delete("/:id", async (c) => {
      const id = SessionID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteSession(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}
