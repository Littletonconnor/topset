// /v1/friends/automatic: the challenges that start themselves every week or
// month, and the switch for each. Thin: parse, call the service. Mounted under
// /v1/friends, whose middleware refuses an AI's token.
import { Hono } from "hono";
import { AutomaticKind, AutomaticSwitch } from "@topset/schema/automaticChallenges.ts";
import { getAutomatic, setAutomatic } from "../services/automaticChallenges.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { readBody } from "./readBody.ts";

export function automaticChallengeRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/automatic", async (c) => c.json(await getAutomatic(deps, c.get("caller"))))
    .put("/automatic/:kind", async (c) => {
      const kind = AutomaticKind.safeParse(c.req.param("kind"));
      if (!kind.success) {
        return c.json({ error: "not_found", message: "Topset has no such challenge." }, 404);
      }
      const body = await readBody(c, AutomaticSwitch);
      if (!body.success) {
        return c.json({ error: "invalid_input", message: "Send on as true or false." }, 400);
      }
      await setAutomatic(deps, c.get("caller"), { kind: kind.data, on: body.data.on });
      return c.body(null, 204);
    });
}
