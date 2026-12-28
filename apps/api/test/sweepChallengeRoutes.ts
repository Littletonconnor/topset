// The route sweep's cases for the challenge routes. Each call makes its own
// week, with the sweep lifter's friend and a second friend made once, and
// ends the one before it, because the same people have one week on at a time.
import { isNull } from "drizzle-orm";
import { Challenge, Challenges } from "@topset/schema/challenges.ts";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { challenges } from "../src/db/challenges.ts";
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

const week = (friendIds: AthleteID[]): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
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

const endTheRest = async (ctx: SweepContext) =>
  ctx.deps.db.update(challenges).set({ pausedBy: ctx.athleteId }).where(isNull(challenges.pausedBy));

/** A week the sweep lifter started (joined) or was invited to by their friend; "pair" is started with one friend. */
async function challengeFor(ctx: SweepContext, as: Answer["as"]): Promise<ChallengeID> {
  const pal = await friendOf(ctx);
  const others = as === "pair" ? [] : [await secondFriend(ctx)];
  const starter = as === "invited" ? pal.id : ctx.athleteId;
  const spec = week([as === "invited" ? ctx.athleteId : pal.id, ...others]);
  await endTheRest(ctx);
  const refused = await startChallenge(ctx.deps, userCaller(starter), spec);
  if (refused !== null) {
    throw new Error(`Sweep setup could not start a week: ${refused.error.message}`);
  }
  return spec.id;
}

interface Answer {
  readonly path: string;
  readonly as: "starter" | "invited" | "pair";
  readonly status: number;
  readonly output?: typeof Challenge;
}

const answer = ({ path, as, status, output }: Answer): RouteCase => ({
  budget: "sync_push",
  status,
  ...(output === undefined ? {} : { output }),
  signedIn: true,
  make: async (ctx) => {
    const id = await challengeFor(ctx, as);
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
      await endTheRest(ctx);
      const spec = week([(await friendOf(ctx)).id, await secondFriend(ctx)]);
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
    // A week still waiting for its answers has nothing to play, so the play is read, looked up and turned down.
    status: 404,
    signedIn: true,
    make: async (ctx) =>
      new Request(`${ctx.url}/v1/friends/challenges/${await challengeFor(ctx, "starter")}/play`, {
        method: "POST",
        headers: { ...ctx.headers, "content-type": "application/json" },
        body: JSON.stringify({ kind: "letter", round: 1 }),
      }),
  },
  "POST /v1/friends/challenges/:challengeId/decline": answer({ path: "decline", as: "invited", status: 204 }),
  "POST /v1/friends/challenges/:challengeId/pause": answer({ path: "pause", as: "pair", status: 204 }),
  "POST /v1/friends/challenges/:challengeId/leave": answer({ path: "leave", as: "starter", status: 204 }),
};
