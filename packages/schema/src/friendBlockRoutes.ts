// Blocking a lifter, taking it back, and reporting them. Part of the ROUTES
// table in routes.ts. The app calls them with the lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const FRIEND_BLOCK_ROUTES: readonly Route[] = [
  {
    operationId: "blockFriend",
    method: "post",
    path: "/v1/friends/{id}/block",
    summary: "Removes the friend and keeps the two apart, in group challenges too. Never announced. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: { 204: { description: "Blocked." }, ...lifterOnly },
  },
  {
    operationId: "unblockFriend",
    method: "delete",
    path: "/v1/friends/{id}/block",
    summary: "Takes back the lifter's own block, so either can add the other again. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: { 204: { description: "Unblocked." }, ...lifterOnly },
  },
  {
    operationId: "reportFriend",
    method: "put",
    path: "/v1/friends/{id}/report",
    summary: "Reports a friend to Topset's developer, and blocks them. Idempotent by report id.",
    pathParams: { id: "AthleteID" },
    body: "FriendReportSpec",
    responses: {
      204: { description: "Reported and blocked." },
      400: { description: "Not a FriendReportSpec.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
