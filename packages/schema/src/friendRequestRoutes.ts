// Asking a friend's friend, or whoever sent a workout link, to be friends, and
// answering someone who asked.
// Part of the ROUTES table in routes.ts. The app sends them with the lifter's
// session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const FRIEND_REQUEST_ROUTES: readonly Route[] = [
  {
    operationId: "findPeople",
    method: "get",
    path: "/v1/friends/people",
    summary: "How many lifters use Topset, and the names of those the lifter can ask to be friends.",
    responses: {
      200: { description: "The count and the list, A to Z.", body: "FindPeople" },
      404: { description: "Find people isn't on for this lifter.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "askFriend",
    method: "put",
    path: "/v1/friends/requests/{id}",
    summary:
      "Asks a friend's friend, or someone in Find people, to be friends. If they already asked the lifter, it makes the friendship. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: {
      204: { description: "Asked, or friends already." },
      404: { description: "Nobody the lifter can see in a friend's list or in Find people.", body: "HttpError" },
      409: { description: "Asked too many people today, or a friend limit reached.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "acceptFriendAsk",
    method: "post",
    path: "/v1/friends/requests/{id}/accept",
    summary: "Says yes to someone who asked: friends, both ways. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: {
      204: { description: "Friends." },
      404: { description: "They never asked, or took it back by leaving.", body: "HttpError" },
      409: { description: "A friend limit reached.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "declineFriendAsk",
    method: "delete",
    path: "/v1/friends/requests/{id}",
    summary: "Says no to someone who asked. They aren't told. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: { 204: { description: "Declined." }, ...lifterOnly },
  },
  {
    operationId: "getWorkoutSender",
    method: "get",
    path: "/v1/friends/senders/{code}",
    summary: "Who sent a workout link, for “Ask Sam to be friends?”.",
    pathParams: { code: "FriendCode" },
    responses: {
      200: { description: "The sender's first name, and whether the lifter knows them.", body: "WorkoutSender" },
      404: { description: "No such link, or its workout was deleted.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "askWorkoutSender",
    method: "put",
    path: "/v1/friends/senders/{code}",
    summary: "Asks whoever sent a workout link to be friends. Nothing is shared until they say yes. Idempotent.",
    pathParams: { code: "FriendCode" },
    responses: {
      204: { description: "Asked, or friends already." },
      404: { description: "No such link, or the lifter's profile isn't on the server yet.", body: "HttpError" },
      409: { description: "Your own link, or asked too many people today.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
