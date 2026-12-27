// /v1/friends/leaderboard: the lifter and their friends across trophies,
// records, weeks and new bests. Thin: call the service. Mounted under
// /v1/friends, whose middleware refuses an AI's token.
import { Hono } from "hono";
import { friendLeaderboard } from "../services/friendLeaderboard.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { knownTrophies } from "./friendChallengeKinds.ts";

export function friendLeaderboardRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/leaderboard", async (c) => {
    const board = await friendLeaderboard(deps, c.get("caller"));
    const people = board.people.map((person) => ({ ...person, trophies: knownTrophies(c, person.trophies) }));
    return c.json({ ...board, people });
  });
}
