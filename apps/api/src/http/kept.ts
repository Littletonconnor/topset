// /v1/kept and /v1/kept/file: what the app keeps for the lifter, their
// profile photo and their runs' routes, so signing out or a new phone loses nothing. Thin:
// parse, call a service.
import { Hono } from "hono";
import { KeptFileQuery, KeptFileSpec, KeptItemsSpec, KeptQuery } from "@topset/schema/kept.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import { getKept, getKeptFile, putKeptFile, putKeptItems } from "../services/kept.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

const said = ({ error }: Failure) => ({ error: error.code, message: error.message });

export function keptRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => {
      const query = KeptQuery.safeParse(c.req.query());
      if (!query.success) {
        return c.json({ error: "invalid_input", message: "since is an instant, as as_of gave it." }, 400);
      }
      const { since } = query.data;
      return c.json(await getKept(deps, c.get("caller"), since === undefined ? null : new Date(since)));
    })
    .put("/", async (c) => {
      const spec = await readBody(c, KeptItemsSpec);
      if (!spec.success) {
        return c.json({ error: "invalid_input", message: "Send a whole KeptItemsSpec: 1 to 500 items." }, 400);
      }
      await putKeptItems(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    })
    .get("/file", async (c) => {
      const query = KeptFileQuery.safeParse(c.req.query());
      if (!query.success) {
        return c.json({ error: "invalid_input", message: "Name the file by its key." }, 400);
      }
      const file = await getKeptFile(deps, c.get("caller"), query.data.key);
      return isFailure(file) ? c.json(said(file), failureStatus(file)) : c.json(file);
    })
    .put("/file", async (c) => {
      const spec = await readBody(c, KeptFileSpec);
      if (!spec.success) {
        return c.json({ error: "invalid_input", message: "Send a key and bytes_base64, at most 700 KB." }, 400);
      }
      const refused = await putKeptFile(deps, c.get("caller"), spec.data);
      return refused === null ? c.body(null, 204) : c.json(said(refused), failureStatus(refused));
    });
}
