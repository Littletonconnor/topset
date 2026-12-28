// /v1/membership, the lifter's free week or subscription, and
// /apple/notifications, where Apple says that one renewed, failed, was
// refunded or ended. Apple's messages carry no token: their signature is the
// proof. Thin: parse, call a service.
import { Hono } from "hono";
import { AppleNotification, MembershipProof } from "@topset/schema/membership.ts";
import { addToEvent } from "../requestEvent.ts";
import { isFailure } from "../services/failures.ts";
import { applyAppleNotice, getMembership, readProof, saveMembership } from "../services/membership.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

type Options = Pick<HttpOptions, "deps" | "appStore">;

export function membershipRoutes({ deps, appStore }: Options) {
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json(await getMembership(deps, c.get("caller"))))
    .put("/", async (c) => {
      const proof = await readBody(c, MembershipProof);
      if (!proof.success) {
        return c.json({ error: "invalid_input", message: "Send a whole MembershipProof." }, 400);
      }
      const read = await readProof(appStore, proof.data);
      return isFailure(read)
        ? c.json({ error: read.error.code, message: read.error.message }, failureStatus(read))
        : c.json(await saveMembership(deps, c.get("caller"), read));
    });
}

export function appleNotificationRoutes({ deps, appStore }: Options) {
  return new Hono<HttpEnv>().post("/apple/notifications", async (c) => {
    const sent = await readBody(c, AppleNotification);
    const notice = sent.success ? await appStore.notice(sent.data.signedPayload) : null;
    if (notice === null) {
      return c.json({ error: "invalid_input", message: "Not signed by Apple for Topset." }, 400);
    }
    // Apple sends anything but a 200 again for three days, and a subscription nobody here holds never will be.
    addToEvent({ apple_notice: notice.kind, matched: await applyAppleNotice(deps, notice) });
    return c.body(null, 200);
  });
}
