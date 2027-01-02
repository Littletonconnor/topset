// /v1/friends: the lifter's friend link, adding through someone
// else's or by asking a friend's friend or a workout's sender, the Friends tab, a friend's page, the sharing switches, and
// remove, block and report, and challenges. Thin: parse, call a service. An AI's token is
// refused on every route, and MCP has no friends tools.
import { Hono } from "hono";
import type { Context } from "hono";
import { FriendCode, FriendReportSpec, FriendSharing } from "@topset/schema/friends.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import {
  acceptFriendInvite,
  getFriendInvite,
  getFriendLink,
  needsProfile,
  replaceFriendLink,
} from "../services/friendLinks.ts";
import { findPeople } from "../services/findPeople.ts";
import { friendPage, friendsTab } from "../services/friendReads.ts";
import { acceptAsk, askFriend, declineAsk } from "../services/friendRequests.ts";
import { blockFriend, reportFriend, unblockFriend } from "../services/friendBlocking.ts";
import { getFriendSharing, putFriendSharing, removeFriend } from "../services/friendships.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { knownTrophies } from "./friendChallengeKinds.ts";
import { automaticChallengeRoutes } from "./automaticChallenges.ts";
import { challengeRoutes } from "./friendChallenges.ts";
import { friendPhotoRoutes } from "./friendPhotos.ts";
import { friendLeaderboardRoutes } from "./friendLeaderboard.ts";
import { friendLiftRoutes } from "./friendLifts.ts";
import { friendMonthRoutes } from "./friendMonth.ts";
import { workoutSenderRoutes } from "./workoutSender.ts";
import { ranWithRoutes } from "./ranWith.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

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
      const sharing = await readBody(c, FriendSharing);
      if (!sharing.success) {
        return c.json(
          {
            error: "invalid_input",
            message:
              "Send the switches: days, workouts, strength, weights, and friends_of_friends and listed once they are known.",
          },
          400,
        );
      }
      await putFriendSharing(deps, c.get("caller"), sharing.data);
      return c.body(null, 204);
    });
}

/** Finding people by name, asking them or a friend's friend, and answering someone who asked. */
function requestRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/people", async (c) => {
      const found = await findPeople(deps, c.get("caller"));
      return isFailure(found) ? refuse(c, found) : c.json(found);
    })
    .put("/requests/:id", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (!id.success) {
        return notFound(c);
      }
      const refused = await askFriend(deps, c.get("caller"), id.data);
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    })
    .post("/requests/:id/accept", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (!id.success) {
        return notFound(c);
      }
      const refused = await acceptAsk(deps, c.get("caller"), id.data);
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    })
    .delete("/requests/:id", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (id.success) {
        await declineAsk(deps, c.get("caller"), id.data);
      }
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
      return isFailure(page) ? refuse(c, page) : c.json({ ...page, trophies: knownTrophies(c, page.trophies) });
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
    .delete("/:id/block", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (id.success) {
        await unblockFriend(deps, c.get("caller"), id.data);
      }
      return c.body(null, 204);
    })
    .put("/:id/report", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      const spec = await readBody(c, FriendReportSpec);
      if (!id.success || !spec.success) {
        return c.json({ error: "invalid_input", message: "Send a FriendReportSpec with an id and a reason." }, 400);
      }
      await reportFriend(deps, c.get("caller"), { other: id.data, spec: spec.data });
      // The developer reads reports like feedback; the line says one arrived.
      logger.log("info", "friend reported", { reason: spec.data.reason });
      return c.body(null, 204);
    });
}

/**
 * Cheers and running clubs are gone. An app from before still sends a cheer and reads its clubs, so a
 * cheer answers as done, and the clubs as none: a missing list would stop that app's other friends reads.
 */
const retiredRoutes = new Hono<HttpEnv>()
  .get("/clubs", (c) => c.json({ clubs: [] }))
  .put("/:id/workouts/:sessionId/cheer", (c) => c.body(null, 204))
  .delete("/:id/workouts/:sessionId/cheer", (c) => c.body(null, 204));

export function friendsRoutes(options: Pick<HttpOptions, "deps" | "logger">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json(await friendsTab(deps, c.get("caller"))))
    .route("/", challengeRoutes(options))
    .route("/", automaticChallengeRoutes(options))
    .route("/", friendMonthRoutes(options))
    .route("/", friendLeaderboardRoutes(options))
    .route("/", friendLiftRoutes(options))
    .route("/", friendPhotoRoutes(options))
    .route("/", ranWithRoutes(options))
    .route("/", linkRoutes(options))
    .route("/", requestRoutes(options))
    .route("/", workoutSenderRoutes(options))
    .route("/", retiredRoutes)
    .route("/", friendRoutes(options));
}
