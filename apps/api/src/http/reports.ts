// /v1/reports: the AI's saved reports, read by the phone. Thin: parse, call a service.
import { Hono } from "hono";
import { SavedReportQuery } from "@topset/schema/notes.ts";
import { savedReports } from "../services/savedReports.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { lifterOnly } from "./lifterOnly.ts";

export function reportRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().use(lifterOnly).get("/", async (c) => {
    const query = SavedReportQuery.safeParse(c.req.query());
    if (!query.success) {
      return c.json({ error: "invalid_input", message: "Give since as an ISO 8601 instant, or leave it out." }, 400);
    }
    const since = query.data.since === undefined ? null : new Date(query.data.since);
    return c.json({ reports: await savedReports(deps, c.get("caller"), since) });
  });
}
