// The route sweep's cases for the challenge routes. Each call makes its own
// goal together, with the sweep lifter's friend and a second friend made once,
// because a goal has no limit on how many run at a time.
import { Challenge, Challenges } from "@topset/schema/challenges.ts";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import type { SweepContext } from "./sweepCases.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";

let second: Promise<AthleteID> | null = null;

/** A second friend of both the sweep lifter and their first friend. */
async function secondFriend(ctx: SweepContext): Promise<AthleteID> {
  second ??= (async () => {
    const id = newId("ath", AthleteID);
    await seedWeek3(ctx.deps, { id, name: "Jordan Lee" });
    const { code } = await getFriendLink(ctx.deps, userCaller(id));
    const pal = await friendOf(ctx);
    const added = await Promise.all(
      [ctx.athleteId, pal.id].map(async (friend) => acceptFriendInvite(ctx.deps, userCaller(friend), code)),
    );
    const refused = added.find(isFailure);
    if (refused !== undefined) {
      throw new Error(`Sweep setup could not add a friend: ${refused.error.message}`);
    }
    return id;
  })();
  return second;
}

const goal = (friendIds: AthleteID[]): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "goal",
  friend_ids: friendIds,
  exercise_id: null,
  weeks: null,
  starts: "now",
  starts_on: null,
  ends_on: null,
  rematch_of: null,
  goal_m: null,
  target: null,
  load_lb: null,
  even: false,
  head_start: false,
  playing_for: null,
});

/** A goal the sweep lifter started (joined) or was invited to by their friend. */
async function goalFor(ctx: SweepContext, as: "starter" | "invited"): Promise<ChallengeID> {
  const pal = await friendOf(ctx);
  const other = await secondFriend(ctx);
  const starter = as === "starter" ? ctx.athleteId : pal.id;
  const spec = goal(as === "starter" ? [pal.id, other] : [ctx.athleteId, other]);
  const refused = await startChallenge(ctx.deps, userCaller(starter), spec);
  if (refused !== null) {
    throw new Error(`Sweep setup could not start a goal: ${refused.error.message}`);
  }
  return spec.id;
}

interface Answer {
  readonly path: string;
  readonly as: "starter" | "invited";
  readonly status: number;
  readonly output?: typeof Challenge;
}

const answer = ({ path, as, status, output }: Answer): RouteCase => ({
  budget: "sync_push",
  status,
  ...(output === undefined ? {} : { output }),
  signedIn: true,
  make: async (ctx) => {
    const id = await goalFor(ctx, as);
    return new Request(`${ctx.url}/v1/friends/challenges/${id}/${path}`, { method: "POST", headers: ctx.headers });
  },
});

export const CHALLENGE_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/challenges": {
    budget: "mcp_read",
    status: 200,
    output: Challenges,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/challenges`, { headers: ctx.headers }),
  },
  "PUT /v1/friends/challenges/:challengeId": {
    budget: "sync_push",
    status: 200,
    output: Challenge,
    signedIn: true,
    make: async (ctx) => {
      const spec = goal([(await friendOf(ctx)).id, await secondFriend(ctx)]);
      return new Request(`${ctx.url}/v1/friends/challenges/${spec.id}`, {
        method: "PUT",
        headers: { ...ctx.headers, "content-type": "application/json" },
        body: JSON.stringify(spec),
      });
    },
  },
  "POST /v1/friends/challenges/:challengeId/accept": answer({
    path: "accept",
    as: "invited",
    status: 200,
    output: Challenge,
  }),
  "POST /v1/friends/challenges/:challengeId/play": {
    budget: "sync_push",
    // A goal still waiting for its answers has nothing to play, so the play is read, looked up and turned down.
    status: 404,
    signedIn: true,
    make: async (ctx) =>
      new Request(`${ctx.url}/v1/friends/challenges/${await goalFor(ctx, "starter")}/play`, {
        method: "POST",
        headers: { ...ctx.headers, "content-type": "application/json" },
        body: JSON.stringify({ kind: "letter", round: 1 }),
      }),
  },
  "POST /v1/friends/challenges/:challengeId/decline": answer({ path: "decline", as: "invited", status: 204 }),
  "POST /v1/friends/challenges/:challengeId/pause": answer({ path: "pause", as: "starter", status: 204 }),
  "POST /v1/friends/challenges/:challengeId/leave": answer({ path: "leave", as: "starter", status: 204 }),
};
