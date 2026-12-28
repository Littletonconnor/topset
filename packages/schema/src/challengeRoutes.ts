// The challenge routes: the lifter's challenges, past
// results and trophies, and starting, answering, pausing and leaving one.
// Part of the ROUTES table in routes.ts. The app reads them with the
// lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

const notMember: Record<number, RouteResponse> = {
  404: { description: "No such challenge for this lifter.", body: "HttpError" },
  ...lifterOnly,
};

export const CHALLENGE_ROUTES: readonly Route[] = [
  {
    operationId: "getChallenges",
    method: "get",
    path: "/v1/friends/challenges",
    summary: "Invites, running challenges, past results and the lifter's trophies. Finishes any result now due.",
    responses: { 200: { description: "The challenges.", body: "Challenges" }, ...lifterOnly },
  },
  {
    operationId: "startChallenge",
    method: "put",
    path: "/v1/friends/challenges/{challengeId}",
    summary: "Invites friends to a challenge. Idempotent by id.",
    pathParams: { challengeId: "ChallengeID" },
    body: "ChallengeSpec",
    responses: {
      200: { description: "The challenge, waiting on the friends.", body: "Challenge" },
      400: { description: "Not a ChallengeSpec, or the wrong number of friends for its kind.", body: "HttpError" },
      404: { description: "Someone invited is not a friend.", body: "HttpError" },
      409: {
        description: "One of this kind already runs between you, or the lift can't be dueled on.",
        body: "HttpError",
      },
      ...lifterOnly,
    },
  },
  {
    operationId: "acceptChallenge",
    method: "post",
    path: "/v1/friends/challenges/{challengeId}/accept",
    summary: "Joins a challenge the lifter was invited to. Idempotent.",
    pathParams: { challengeId: "ChallengeID" },
    responses: {
      200: { description: "The challenge.", body: "Challenge" },
      409: { description: "The invite ran out, or one of this kind already runs between you.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "declineChallenge",
    method: "post",
    path: "/v1/friends/challenges/{challengeId}/decline",
    summary: "Says no to an invite, silently. Idempotent.",
    pathParams: { challengeId: "ChallengeID" },
    responses: { 204: { description: "Declined." }, ...notMember },
  },
  {
    operationId: "playChallenge",
    method: "post",
    path: "/v1/friends/challenges/{challengeId}/play",
    summary: "Throws the ball on, calls or answers a set in Match me, or adds push-ups, a hang or a deck. Idempotent.",
    pathParams: { challengeId: "ChallengeID" },
    body: "ChallengePlay",
    responses: {
      200: { description: "The challenge, after the play.", body: "Challenge" },
      400: { description: "Not a ChallengePlay.", body: "HttpError" },
      409: {
        description:
          "It isn't this lifter's turn, they haven't trained since the ball came, or someone got there first.",
        body: "HttpError",
      },
      ...notMember,
    },
  },
  {
    operationId: "pauseChallenge",
    method: "post",
    path: "/v1/friends/challenges/{challengeId}/pause",
    summary: "Ends a running challenge with no result, for illness or injury. Once per member.",
    pathParams: { challengeId: "ChallengeID" },
    responses: {
      204: { description: "Ended with no result." },
      409: { description: "This lifter already paused one of its challenges, or it has ended.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "leaveChallenge",
    method: "post",
    path: "/v1/friends/challenges/{challengeId}/leave",
    summary: "Leaves a challenge with several friends, which goes on without them. Idempotent.",
    pathParams: { challengeId: "ChallengeID" },
    responses: {
      204: { description: "Left." },
      409: { description: "A week or duel can only be paused.", body: "HttpError" },
      ...notMember,
    },
  },
];
