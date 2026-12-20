// The running club routes (RFC 0030, part 10): the lifter's clubs and
// invites, making one, inviting friends, answering, leaving and setting the
// month's goal. Part of the ROUTES table in routes.ts. The app reads them
// with the lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

const notMember: Record<number, RouteResponse> = {
  404: { description: "No such club for this lifter.", body: "HttpError" },
  ...lifterOnly,
};

const club = { 200: { description: "The club.", body: "Club" } } satisfies Record<number, RouteResponse>;

export const CLUB_ROUTES: readonly Route[] = [
  {
    operationId: "getClubs",
    method: "get",
    path: "/v1/friends/clubs",
    summary: "Club invites and the clubs the lifter is in, each with this month's goal and distance.",
    responses: { 200: { description: "The clubs.", body: "Clubs" }, ...lifterOnly },
  },
  {
    operationId: "makeClub",
    method: "put",
    path: "/v1/friends/clubs/{clubId}",
    summary: "Makes a club and invites friends to it. Idempotent by id.",
    pathParams: { clubId: "ClubID" },
    body: "ClubSpec",
    responses: {
      ...club,
      400: { description: "Not a ClubSpec whose id matches the path.", body: "HttpError" },
      404: { description: "Someone invited is not a friend.", body: "HttpError" },
      409: { description: "The lifter is already in 3 clubs.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "inviteToClub",
    method: "post",
    path: "/v1/friends/clubs/{clubId}/invite",
    summary: "Invites more of the lifter's own friends. Already invited or joined ones change nothing.",
    pathParams: { clubId: "ClubID" },
    body: "ClubInvite",
    responses: {
      ...club,
      409: { description: "The club would pass 30 people.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "joinClub",
    method: "post",
    path: "/v1/friends/clubs/{clubId}/join",
    summary: "Joins a club the lifter was invited to. Idempotent.",
    pathParams: { clubId: "ClubID" },
    responses: {
      ...club,
      409: { description: "The lifter is already in 3 clubs.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "declineClub",
    method: "post",
    path: "/v1/friends/clubs/{clubId}/decline",
    summary: "Says no to a club invite, silently. Idempotent.",
    pathParams: { clubId: "ClubID" },
    responses: { 204: { description: "Declined." }, ...notMember },
  },
  {
    operationId: "leaveClub",
    method: "post",
    path: "/v1/friends/clubs/{clubId}/leave",
    summary:
      "Leaves a club; what the lifter ran this month still counts. The last member leaving ends the club. Idempotent.",
    pathParams: { clubId: "ClubID" },
    responses: { 204: { description: "Left." }, ...notMember },
  },
  {
    operationId: "renameClub",
    method: "put",
    path: "/v1/friends/clubs/{clubId}/name",
    summary: "Renames a club. Only its maker, or its earliest member once the maker left.",
    pathParams: { clubId: "ClubID" },
    body: "ClubRename",
    responses: {
      ...club,
      400: { description: "Not a ClubRename.", body: "HttpError" },
      409: { description: "Someone else names this club.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "deleteClub",
    method: "delete",
    path: "/v1/friends/clubs/{clubId}",
    summary: "Ends a club for everyone and removes its months. Only its maker, while a member.",
    pathParams: { clubId: "ClubID" },
    responses: {
      204: { description: "Deleted." },
      409: { description: "Only the club's maker can delete it.", body: "HttpError" },
      ...notMember,
    },
  },
  {
    operationId: "setClubGoal",
    method: "put",
    path: "/v1/friends/clubs/{clubId}/goal",
    summary: "Sets this month's goal. Only the club's maker, or its longest member once the maker left.",
    pathParams: { clubId: "ClubID" },
    body: "ClubGoal",
    responses: {
      ...club,
      400: { description: "Not a ClubGoal.", body: "HttpError" },
      409: { description: "Someone else sets this club's goal.", body: "HttpError" },
      ...notMember,
    },
  },
];
