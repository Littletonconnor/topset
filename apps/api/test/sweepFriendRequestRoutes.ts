// The route sweep's cases for asking a friend's friend or a workout's sender to be
// friends, and for answering someone who asked.
import { FindPeople } from "@topset/schema/findPeople.ts";
import { DEFAULT_SHARING } from "@topset/schema/friends.ts";
import { WorkoutSender } from "@topset/schema/workoutSender.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { featureTargets } from "../src/db/people.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite } from "../src/services/friendLinks.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { putWorkoutLink } from "../src/services/workoutLinks.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { lowerDay } from "./sharedLinkSpecs.ts";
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

/** A workout the friend's friend sent as a link. */
const SENT = "SENDER0001";

async function sentBy(ctx: SweepContext): Promise<string> {
  await putWorkoutLink(ctx.deps, userCaller(await askableOf(ctx)), { code: SENT, spec: lowerDay() });
  return `${ctx.url}/v1/friends/senders/${SENT}`;
}

/** Find people on for everyone. */
async function findPeopleOn(ctx: SweepContext): Promise<void> {
  const meta = writeMeta(userCaller(ctx.athleteId), ctx.deps.now());
  await ctx.deps.db
    .insert(featureTargets)
    .values({ ...meta, feature: "find_people", target: "everyone" })
    .onConflictDoNothing();
}

export const FRIEND_REQUEST_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/people": {
    budget: "mcp_read",
    status: 200,
    output: FindPeople,
    signedIn: true,
    make: async (ctx) => {
      await findPeopleOn(ctx);
      return new Request(`${ctx.url}/v1/friends/people`, { headers: ctx.headers });
    },
  },
  "GET /v1/friends/senders/:code": {
    budget: "mcp_read",
    status: 200,
    output: WorkoutSender,
    signedIn: true,
    make: async (ctx) => new Request(await sentBy(ctx), { headers: ctx.headers }),
  },
  "PUT /v1/friends/senders/:code": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => new Request(await sentBy(ctx), { method: "PUT", headers: ctx.headers }),
  },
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
