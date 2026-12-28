// The route sweep's cases for asking a friend's friend to be friends, and for
// answering someone who asked.
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite } from "../src/services/friendLinks.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { SweepContext } from "./sweepCases.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";

let friendOfPal: Promise<AthleteID> | null = null;

async function makeFriendOfPal(ctx: SweepContext): Promise<AthleteID> {
  const { id, code } = await friendOf(ctx);
  const other = newId("ath", AthleteID);
  await seedWeek3(ctx.deps, { id: other, name: "Cam" });
  await acceptFriendInvite(ctx.deps, userCaller(other), code);
  const told = { ...DEFAULT_SHARING, friends_of_friends: true };
  await Promise.all([id, other].map(async (each) => putFriendSharing(ctx.deps, userCaller(each), told)));
  return other;
}

/** A friend of the sweep lifter's friend, for them to ask, made on first use. */
async function askableOf(ctx: SweepContext): Promise<AthleteID> {
  friendOfPal ??= makeFriendOfPal(ctx);
  return friendOfPal;
}

export const FRIEND_REQUEST_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "PUT /v1/friends/requests/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const id = await askableOf(ctx);
      return new Request(`${ctx.url}/v1/friends/requests/${id}`, { method: "PUT", headers: ctx.headers });
    },
  },
  "POST /v1/friends/requests/:id/accept": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { id } = await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/requests/${id}/accept`, { method: "POST", headers: ctx.headers });
    },
  },
  "DELETE /v1/friends/requests/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/friends/requests/${newId("ath", AthleteID)}`, {
        method: "DELETE",
        headers: ctx.headers,
      }),
  },
};
