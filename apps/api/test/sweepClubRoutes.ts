// The route sweep's cases for the running club routes. Each call makes its
// own club with the sweep lifter's friend, and first leaves the sweep
// lifter's other clubs, because a lifter is in at most 3.
import { Club, Clubs } from "@topset/schema/clubs.ts";
import type { ClubSpec } from "@topset/schema/clubs.ts";
import { ClubID } from "@topset/schema/ids.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import { makeClub } from "../src/services/clubActions.ts";
import { leaveClub } from "../src/services/clubEnd.ts";
import { getClubs } from "../src/services/clubReads.ts";
import { newId } from "../src/services/ids.ts";
import type { SweepContext } from "./sweepCases.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const spec = (friendIds: AthleteID[]): ClubSpec => ({
  id: newId("clb", ClubID),
  name: "Dawn milers",
  friend_ids: friendIds,
});

/** Leaves every club the lifter is in, so their next make or join has room. */
async function roomFor(ctx: SweepContext, id: AthleteID = ctx.athleteId): Promise<void> {
  const caller = userCaller(id);
  const { clubs } = await getClubs(ctx.deps, caller);
  await Promise.all(clubs.filter((c) => c.state === "joined").map(async (c) => leaveClub(ctx.deps, caller, c.id)));
}

/** A club the sweep lifter made (joined) or was invited to by their friend. */
async function clubFor(ctx: SweepContext, as: "maker" | "alone" | "invited"): Promise<ClubID> {
  const pal = await friendOf(ctx);
  await Promise.all([roomFor(ctx), roomFor(ctx, pal.id)]);
  const made = spec({ maker: [pal.id], alone: [], invited: [ctx.athleteId] }[as]);
  const refused = await makeClub(ctx.deps, userCaller(as === "invited" ? pal.id : ctx.athleteId), made);
  if (refused !== null) {
    throw new Error(`Sweep setup could not make a club: ${refused.error.message}`);
  }
  return made.id;
}

interface Act {
  readonly path: string;
  readonly as: "maker" | "alone" | "invited";
  readonly status: number;
  readonly method?: "POST" | "PUT" | "DELETE";
  readonly body?: (ctx: SweepContext) => Promise<unknown>;
}

const act = ({ path, as, status, method = "POST", body }: Act): RouteCase => ({
  budget: "sync_push",
  status,
  ...(status === 200 ? { output: Club } : {}),
  signedIn: true,
  make: async (ctx) => {
    const id = await clubFor(ctx, as);
    return new Request(`${ctx.url}/v1/friends/clubs/${id}${path === "" ? "" : `/${path}`}`, {
      method,
      headers: { ...ctx.headers, "content-type": "application/json" },
      ...(body === undefined ? {} : { body: JSON.stringify(await body(ctx)) }),
    });
  },
});

export const CLUB_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/clubs": {
    budget: "mcp_read",
    status: 200,
    output: Clubs,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/clubs`, { headers: ctx.headers }),
  },
  "PUT /v1/friends/clubs/:clubId": {
    budget: "sync_push",
    status: 200,
    output: Club,
    signedIn: true,
    make: async (ctx) => {
      await roomFor(ctx);
      const made = spec([(await friendOf(ctx)).id]);
      return new Request(`${ctx.url}/v1/friends/clubs/${made.id}`, {
        method: "PUT",
        headers: { ...ctx.headers, "content-type": "application/json" },
        body: JSON.stringify(made),
      });
    },
  },
  "POST /v1/friends/clubs/:clubId/invite": act({
    path: "invite",
    as: "alone",
    status: 200,
    body: async (ctx) => ({ friend_ids: [(await friendOf(ctx)).id] }),
  }),
  "POST /v1/friends/clubs/:clubId/join": act({ path: "join", as: "invited", status: 200 }),
  "POST /v1/friends/clubs/:clubId/decline": act({ path: "decline", as: "invited", status: 204 }),
  "POST /v1/friends/clubs/:clubId/leave": act({ path: "leave", as: "maker", status: 204 }),
  "PUT /v1/friends/clubs/:clubId/name": act({
    path: "name",
    as: "maker",
    status: 200,
    method: "PUT",
    body: () => Promise.resolve({ name: "Track Tuesdays" }),
  }),
  "DELETE /v1/friends/clubs/:clubId": act({ path: "", as: "maker", status: 204, method: "DELETE" }),
  "PUT /v1/friends/clubs/:clubId/goal": act({
    path: "goal",
    as: "maker",
    status: 200,
    method: "PUT",
    body: () => Promise.resolve({ goal_m: 40_000 }),
  }),
};
