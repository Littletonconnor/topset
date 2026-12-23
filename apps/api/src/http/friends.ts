// /v1/friends (RFC 0030): the lifter's friend link, adding through someone
// else's, the Friends tab, a friend's page, cheers, the sharing switches, and
// remove, block and report, challenges and running clubs. Thin: parse, call a service. An AI's token is
// refused on every route, and MCP has no friends tools.
import { Hono } from "hono";
import type { Context } from "hono";
import { FriendCode, FriendReportSpec, FriendSharing } from "@topset/schema/friends.ts";
import { AthleteID, SessionID } from "@topset/schema/ids.ts";
import {
  acceptFriendInvite,
  getFriendInvite,
  getFriendLink,
  needsProfile,
  replaceFriendLink,
} from "../services/friendLinks.ts";
import { cheerWorkout, uncheerWorkout } from "../services/friendCheers.ts";
import { friendPage, friendsTab } from "../services/friendReads.ts";
import {
  blockFriend,
  getFriendSharing,
  putFriendSharing,
  removeFriend,
  reportFriend,
} from "../services/friendships.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { challengeRoutes } from "./friendChallenges.ts";
import { clubRoutes } from "./clubs.ts";
import { friendPhotoRoutes } from "./friendPhotos.ts";
import { friendMonthRoutes } from "./friendMonth.ts";
import { ranWithRoutes } from "./ranWith.ts";
import { lifterOnly } from "./lifterOnly.ts";

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

function linkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/link", async (c) => {
      const refused = await needsProfile(deps, c.get("caller"));
      return refused === null ? c.json(await getFriendLink(deps, c.get("caller"))) : refuse(c, refused);
    })
    .post("/link", async (c) => {
      const refused = await needsProfile(deps, c.get("caller"));
      return refused === null ? c.json(await replaceFriendLink(deps, c.get("caller"))) : refuse(c, refused);
    })
    .get("/invites/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!code.success) {
        return notFound(c);
      }
      const invite = await getFriendInvite(deps, c.get("caller"), code.data);
      return isFailure(invite) ? refuse(c, invite) : c.json(invite);
    })
    .post("/invites/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!code.success) {
        return notFound(c);
      }
      const friend = await acceptFriendInvite(deps, c.get("caller"), code.data);
      return isFailure(friend) ? refuse(c, friend) : c.json(friend);
    })
    .get("/sharing", async (c) => c.json(await getFriendSharing(deps, c.get("caller"))))
    .put("/sharing", async (c) => {
      const sharing = FriendSharing.safeParse(await c.req.json().catch(() => null));
      if (!sharing.success) {
        return c.json(
          { error: "invalid_input", message: "Send all four switches: days, workouts, strength, weights." },
          400,
        );
      }
      await putFriendSharing(deps, c.get("caller"), sharing.data);
      return c.body(null, 204);
    });
}

function friendRoutes(options: Pick<HttpOptions, "deps" | "logger">) {
  const { deps, logger } = options;
  return new Hono<HttpEnv>()
    .get("/:id", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (!id.success) {
        return notFound(c);
      }
      const page = await friendPage(deps, c.get("caller"), id.data);
      return isFailure(page) ? refuse(c, page) : c.json(page);
    })
    .delete("/:id", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (id.success) {
        await removeFriend(deps, c.get("caller"), id.data);
      }
      return c.body(null, 204);
    })
    .post("/:id/block", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (!id.success) {
        return notFound(c);
      }
      await blockFriend(deps, c.get("caller"), id.data);
      return c.body(null, 204);
    })
    .put("/:id/report", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      const spec = FriendReportSpec.safeParse(await c.req.json().catch(() => null));
      if (!id.success || !spec.success) {
        return c.json({ error: "invalid_input", message: "Send a FriendReportSpec with an id and a reason." }, 400);
      }
      await reportFriend(deps, c.get("caller"), { other: id.data, spec: spec.data });
      // The developer reads reports like feedback; the line says one arrived.
      logger.log("info", "friend reported", { reason: spec.data.reason });
      return c.body(null, 204);
    });
}

function target(c: Context<HttpEnv>) {
  const owner = AthleteID.safeParse(c.req.param("id"));
  const sessionId = SessionID.safeParse(c.req.param("sessionId"));
  return owner.success && sessionId.success ? { owner: owner.data, sessionId: sessionId.data } : null;
}

function cheerRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .put("/:id/workouts/:sessionId/cheer", async (c) => {
      const found = target(c);
      if (found === null) {
        return notFound(c);
      }
      const refused = await cheerWorkout(deps, c.get("caller"), found);
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    })
    .delete("/:id/workouts/:sessionId/cheer", async (c) => {
      const found = target(c);
      if (found !== null) {
        await uncheerWorkout(deps, c.get("caller"), found);
      }
      return c.body(null, 204);
    });
}

export function friendsRoutes(options: Pick<HttpOptions, "deps" | "logger">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json(await friendsTab(deps, c.get("caller"))))
    .route("/", challengeRoutes(options))
    .route("/", friendMonthRoutes(options))
    .route("/", friendPhotoRoutes(options))
    .route("/", clubRoutes(options))
    .route("/", ranWithRoutes(options))
    .route("/", linkRoutes(options))
    .route("/", cheerRoutes(options))
    .route("/", friendRoutes(options));
}
