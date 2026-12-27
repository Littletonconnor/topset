// The route sweep's cases for the pages that put every friend side by side:
// last month, the leaderboard and the challenges that start themselves.
import { AutomaticChallenges } from "@topset/schema/automaticChallenges.ts";
import { FriendLeaderboard } from "@topset/schema/friendLeaderboard.ts";
import { FriendsMonth } from "@topset/schema/friendMonth.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";
import type { SweepContext } from "./sweepCases.ts";

const switchOf = (ctx: SweepContext, kind: string) =>
  new Request(`${ctx.url}/v1/friends/automatic/${kind}`, {
    method: "PUT",
    headers: { ...ctx.headers, "content-type": "application/json" },
    body: JSON.stringify({ on: true }),
  });

export const FRIEND_BOARD_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/month": {
    budget: "mcp_read",
    status: 200,
    output: FriendsMonth,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/month`, { headers: ctx.headers }),
  },
  "GET /v1/friends/leaderboard": {
    budget: "mcp_read",
    status: 200,
    output: FriendLeaderboard,
    signedIn: true,
    make: async (ctx) => {
      await friendOf(ctx);
      return new Request(`${ctx.url}/v1/friends/leaderboard`, { headers: ctx.headers });
    },
  },
  "GET /v1/friends/automatic": {
    budget: "mcp_read",
    status: 200,
    output: AutomaticChallenges,
    signedIn: true,
    make: async (ctx) => {
      await friendOf(ctx);
      await fetch(switchOf(ctx, "miles"));
      return new Request(`${ctx.url}/v1/friends/automatic`, { headers: ctx.headers });
    },
  },
  "PUT /v1/friends/automatic/:kind": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => switchOf(ctx, "plan"),
  },
};
