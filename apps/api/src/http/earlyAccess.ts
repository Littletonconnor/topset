// POST /early-access: an email left on gettopset.app, by someone with no
// account. The answer is the same for an email already on the list. Thin:
// parse, call a service.
import { Hono } from "hono";
import { cors } from "hono/cors";
import { JoinEarlyAccess } from "@topset/schema/earlyAccess.ts";
import { addToEvent } from "../requestEvent.ts";
import { joinEarlyAccess } from "../services/earlyAccess.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { readBody } from "./readBody.ts";

export const EARLY_ACCESS_PATH = "/early-access";

const A_DAY_S = 86_400;

/**
 * Lets the website's page read the answer. Any site may: the route carries no
 * sign-in and says nothing about anyone, so naming one site would protect nothing.
 */
export const fromTheWebsite = cors({
  origin: "*",
  allowMethods: ["POST"],
  allowHeaders: ["Content-Type"],
  maxAge: A_DAY_S,
});

export function earlyAccessRoutes({ deps }: Pick<HttpOptions, "deps">) {
  return new Hono<HttpEnv>().post(EARLY_ACCESS_PATH, async (c) => {
    const join = await readBody(c, JoinEarlyAccess);
    if (!join.success) {
      return c.json({ error: "invalid_input", message: "Send an email address." }, 400);
    }
    const refused = await joinEarlyAccess(deps, join.data);
    if (refused !== null) {
      return c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));
    }
    addToEvent({ joined_from: join.data.from ?? "no_link" });
    return c.body(null, 204);
  });
}
