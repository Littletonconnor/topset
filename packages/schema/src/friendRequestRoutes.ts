// Asking a friend's friend to be friends, and answering someone who asked.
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
    operationId: "askFriend",
    method: "put",
    path: "/v1/friends/requests/{id}",
    summary:
      "Asks a friend's friend to be friends. If they already asked the lifter, it makes the friendship. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: {
      204: { description: "Asked, or friends already." },
      404: { description: "Nobody the lifter can see in a friend's list.", body: "HttpError" },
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
];
