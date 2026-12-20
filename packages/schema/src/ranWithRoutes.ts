// The Ran with routes (RFC 0030, part 10): asks waiting on the lifter and who
// they ran with, naming friends on a run, answering an ask and removing a
// link. Part of the ROUTES table in routes.ts. The app reads them with the
// lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const RAN_WITH_ROUTES: readonly Route[] = [
  {
    operationId: "getRunsTogether",
    method: "get",
    path: "/v1/friends/runs",
    summary: "Ran with asks waiting on the lifter, and who they ran with on their own runs.",
    responses: { 200: { description: "Runs together.", body: "RunsTogether" }, ...lifterOnly },
  },
  {
    operationId: "getRunNearby",
    method: "get",
    path: "/v1/friends/runs/{sessionId}/nearby",
    summary: "Friends whose own run started within 30 minutes of this run, to list first.",
    pathParams: { sessionId: "SessionID" },
    responses: {
      200: { description: "Those friends.", body: "RunNearby" },
      404: { description: "No such run of the lifter's.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "askRanWith",
    method: "put",
    path: "/v1/friends/runs/{sessionId}/with",
    summary: "Asks friends whether they ran this run with the lifter. One ask each; asking again changes nothing.",
    pathParams: { sessionId: "SessionID" },
    body: "RanWithSpec",
    responses: {
      200: { description: "Runs together, with the new asks.", body: "RunsTogether" },
      400: { description: "Not a RanWithSpec.", body: "HttpError" },
      404: { description: "No such run, or someone named is not a friend.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "answerRanWith",
    method: "post",
    path: "/v1/friends/runs/asks/{askId}/answer",
    summary: "Says yes or no to a friend's ask. Yes links the lifter's own run, or adds one.",
    pathParams: { askId: "RanWithID" },
    body: "RanWithAnswer",
    responses: {
      200: { description: "Runs together.", body: "RunsTogether" },
      400: { description: "Not a RanWithAnswer.", body: "HttpError" },
      404: { description: "No such ask for this lifter.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "removeRanWith",
    method: "delete",
    path: "/v1/friends/runs/asks/{askId}",
    summary: "Removes a Ran with link from both runs. Either runner can. Idempotent.",
    pathParams: { askId: "RanWithID" },
    responses: { 204: { description: "Removed." }, ...lifterOnly },
  },
];
