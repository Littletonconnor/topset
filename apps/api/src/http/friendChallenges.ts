// /v1/friends/challenges: the lifter's challenges, and
// starting, accepting, playing, declining, pausing and leaving one. Thin: parse, call
// a service. Mounted under /v1/friends, whose middleware refuses an AI's token.
import { Hono } from "hono";
import type { Context } from "hono";
import { ChallengePlay } from "@topset/schema/challengeGames.ts";
import { ChallengeSpec } from "@topset/schema/challenges.ts";
import type { Challenge } from "@topset/schema/challenges.ts";
import { ChallengeID } from "@topset/schema/ids.ts";
import type { Caller, Deps } from "../services/caller.ts";
import {
  acceptChallenge,
  declineChallenge,
  leaveChallenge,
  pauseChallenge,
} from "../services/friendChallengeAnswers.ts";
import { getChallenges } from "../services/friendChallengeReads.ts";
import { startChallenge } from "../services/friendChallengeStart.ts";
import { playChallenge } from "../services/friendGamePlay.ts";
import type { Failure } from "../services/failures.ts";
import { addToEvent } from "../requestEvent.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { knownChallenges } from "./friendChallengeKinds.ts";
import { readBody } from "./readBody.ts";

type Answer = (deps: Deps, caller: Caller, id: ChallengeID) => Promise<Failure | null>;

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

async function challengeNamed(deps: Deps, caller: Caller, id: ChallengeID): Promise<Challenge | null> {
  const { invites, running } = await getChallenges(deps, caller);
  return [...invites, ...running].find((challenge) => challenge.id === id) ?? null;
}

export function challengeRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  const answer = (act: Answer) => async (c: Context<HttpEnv>) => {
    const id = ChallengeID.safeParse(c.req.param("challengeId"));
    if (!id.success) {
      return notFound(c);
    }
    const refused = await act(deps, c.get("caller"), id.data);
    return refused === null ? c.body(null, 204) : refuse(c, refused);
  };
  return new Hono<HttpEnv>()
    .get("/challenges", async (c) => c.json(knownChallenges(c, await getChallenges(deps, c.get("caller")))))
    .put("/challenges/:challengeId", async (c) => {
      const id = ChallengeID.safeParse(c.req.param("challengeId"));
      const spec = await readBody(c, ChallengeSpec);
      if (!id.success || !spec.success || spec.data.id !== id.data) {
        return c.json({ error: "invalid_input", message: "Send a ChallengeSpec whose id matches the path." }, 400);
      }
      addToEvent({ friends_asked: spec.data.friend_ids.length });
      const refused = await startChallenge(deps, c.get("caller"), spec.data);
      if (refused !== null) {
        return refuse(c, refused);
      }
      const challenge = await challengeNamed(deps, c.get("caller"), id.data);
      return challenge === null ? notFound(c) : c.json(challenge);
    })
    .post("/challenges/:challengeId/accept", async (c) => {
      const id = ChallengeID.safeParse(c.req.param("challengeId"));
      if (!id.success) {
        return notFound(c);
      }
      const refused = await acceptChallenge(deps, c.get("caller"), id.data);
      if (refused !== null) {
        return refuse(c, refused);
      }
      const challenge = await challengeNamed(deps, c.get("caller"), id.data);
      return challenge === null ? notFound(c) : c.json(challenge);
    })
    .post("/challenges/:challengeId/play", async (c) => {
      const id = ChallengeID.safeParse(c.req.param("challengeId"));
      const play = await readBody(c, ChallengePlay);
      if (!id.success) {
        return notFound(c);
      }
      if (!play.success) {
        return c.json({ error: "invalid_input", message: "Send a ChallengePlay." }, 400);
      }
      addToEvent({ play: play.data.kind });
      const refused = await playChallenge(deps, c.get("caller"), { id: id.data, play: play.data });
      if (refused !== null) {
        return refuse(c, refused);
      }
      const challenge = await challengeNamed(deps, c.get("caller"), id.data);
      return challenge === null ? notFound(c) : c.json(challenge);
    })
    .post("/challenges/:challengeId/decline", answer(declineChallenge))
    .post("/challenges/:challengeId/pause", answer(pauseChallenge))
    .post("/challenges/:challengeId/leave", answer(leaveChallenge));
}
