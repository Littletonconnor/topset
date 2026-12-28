// The profile photo routes, part of the ROUTES table in routes.ts:
// show the lifter's photo to friends, take it back, and read friends' photos.
// The app reads them with the lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const FRIEND_PHOTO_ROUTES: readonly Route[] = [
  {
    operationId: "getFriendPhotos",
    method: "get",
    path: "/v1/friends/photos",
    summary: "Which friends, and people asking to be friends, show a photo, and each photo's version.",
    responses: { 200: { description: "The versions.", body: "FriendPhotos" }, ...lifterOnly },
  },
  {
    operationId: "putPhoto",
    method: "put",
    path: "/v1/friends/photo",
    summary: "Shows the lifter's photo to their friends. Idempotent.",
    body: "PhotoSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a JPEG, or too large.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deletePhoto",
    method: "delete",
    path: "/v1/friends/photo",
    summary: "Stops showing the lifter's photo, and deletes it from the server. Idempotent.",
    responses: { 204: { description: "Deleted." }, ...lifterOnly },
  },
  {
    operationId: "getFriendPhoto",
    method: "get",
    path: "/v1/friends/{id}/photo",
    summary:
      "The photo of a friend, of someone in a friend's list or who asked to add the lifter, or the lifter's own.",
    pathParams: { id: "AthleteID" },
    responses: {
      200: { description: "The photo.", body: "FriendPhoto" },
      404: { description: "Nobody the lifter can see, or they show no photo.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
