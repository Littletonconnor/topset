// The route sweep's cases for the Friends routes. The sweep's lifter gets one
// friend, a second week3 lifter, made once through the friend's link; cases
// that end a friendship use a lifter who was never added.
import { FriendPage } from "@topset/schema/friendPage.ts";
import { Friend, FriendInvite, FriendLink, FriendSharing } from "@topset/schema/friends.ts";
import { FriendsTab, RetiredClubs } from "@topset/schema/friendsTab.ts";
import { FriendLifts } from "@topset/schema/friendLifts.ts";
import { AthleteID, FriendReportID } from "@topset/schema/ids.ts";
import type { SessionID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

interface Pal {
  readonly id: AthleteID;
  readonly code: string;
  readonly sessionId: SessionID;
}

let pal: Promise<Pal> | null = null;

async function makePal(ctx: SweepContext): Promise<Pal> {
  const id = newId("ath", AthleteID);
  await seedWeek3(ctx.deps, { id, name: "Alex" });
  const { code } = await getFriendLink(ctx.deps, userCaller(id));
  const added = await acceptFriendInvite(ctx.deps, userCaller(ctx.athleteId), code);
  if (isFailure(added)) {
    throw new Error(`Sweep setup could not add a friend: ${added.error.message}`);
  }
  const [session] = await listSessions(ctx.deps, userCaller(id), { from: "2026-12-01", to: "2026-12-31" });
  if (session === undefined) {
    throw new Error("week3 seeds sessions");
  }
  return { id, code, sessionId: session.id };
}

/** The sweep lifter's one friend, made on first use. */
export async function friendOf(ctx: SweepContext): Promise<Pal> {
  pal ??= makePal(ctx);
  return pal;
}

/** A cheer sent or taken back, on the friend's workout. */
async function cheer(ctx: SweepContext, method: "PUT" | "DELETE") {
  const { id, sessionId } = await friendOf(ctx);
  return new Request(`${ctx.url}/v1/friends/${id}/workouts/${sessionId}/cheer`, { method, headers: ctx.headers });
}

const stranger = () => newId("ath", AthleteID);
const SHARING = { days: true, workouts: true, strength: true, weights: false };

export const FRIEND_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /f/:code": {
    budget: "mcp_read",
    status: 200,
    signedIn: false,
    make: async (ctx) => {
      const { code } = await friendOf(ctx);
      return new Request(`${ctx.url}/f/${code}`);
    },
  },
  "GET /v1/friends": {
    budget: "mcp_read",
    status: 200,
    output: FriendsTab,
    signedIn: true,
    make: async (ctx) => {
      await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends`, { headers: ctx.headers });
    },
  },
  "GET /v1/friends/link": {
    budget: "mcp_read",
    status: 200,
    output: FriendLink,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/link`, { headers: ctx.headers }),
  },
  "POST /v1/friends/link": {
    budget: "sync_push",
    status: 200,
    output: FriendLink,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/link`, { method: "POST", headers: ctx.headers }),
  },
  "GET /v1/friends/invites/:code": {
    budget: "mcp_read",
    status: 200,
    output: FriendInvite,
    signedIn: true,
    make: async (ctx) => {
      const { code } = await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/invites/${code}`, { headers: ctx.headers });
    },
  },
  "POST /v1/friends/invites/:code": {
    budget: "sync_push",
    status: 200,
    output: Friend,
    signedIn: true,
    make: async (ctx) => {
      const { code } = await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/invites/${code}`, { method: "POST", headers: ctx.headers });
    },
  },
  "GET /v1/friends/sharing": {
    budget: "mcp_read",
    status: 200,
    output: FriendSharing,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/sharing`, { headers: ctx.headers }),
  },
  "PUT /v1/friends/sharing": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/friends/sharing`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify(SHARING),
      }),
  },
  "GET /v1/friends/lifts/:exerciseId": {
    budget: "mcp_read",
    status: 200,
    output: FriendLifts,
    signedIn: true,
    make: async (ctx) => {
      await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/lifts/barbell-bench-press`, { headers: ctx.headers });
    },
  },
  "GET /v1/friends/:id": {
    budget: "mcp_read",
    status: 200,
    output: FriendPage,
    signedIn: true,
    make: async (ctx) => {
      const { id } = await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/${id}`, { headers: ctx.headers });
    },
  },
  "DELETE /v1/friends/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/${stranger()}`, { method: "DELETE", headers: ctx.headers }),
  },
  "POST /v1/friends/:id/block": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/${stranger()}/block`, { method: "POST", headers: ctx.headers }),
  },
  "DELETE /v1/friends/:id/block": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/${stranger()}/block`, { method: "DELETE", headers: ctx.headers }),
  },
  "PUT /v1/friends/:id/report": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/friends/${stranger()}/report`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify({ id: newId("frp", FriendReportID), reason: "spam" }),
      }),
  },
  "GET /v1/friends/clubs": {
    budget: "mcp_read",
    status: 200,
    output: RetiredClubs,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/clubs`, { headers: ctx.headers }),
  },
  "PUT /v1/friends/:id/workouts/:sessionId/cheer": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => cheer(ctx, "PUT"),
  },
  "DELETE /v1/friends/:id/workouts/:sessionId/cheer": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => cheer(ctx, "DELETE"),
  },
};
