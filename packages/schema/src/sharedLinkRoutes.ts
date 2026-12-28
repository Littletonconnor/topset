// The routes that give a link its look in Messages, part of the ROUTES table
// in routes.ts. The pages and pictures themselves are public and live outside
// /v1. MCP never reads these.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const answers: Record<number, RouteResponse> = {
  204: { description: "Stored." },
  400: { description: "Not a JPEG, too large, or a field is wrong.", body: "HttpError" },
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const SHARED_LINK_ROUTES: readonly Route[] = [
  {
    operationId: "putLinkPicture",
    method: "put",
    path: "/v1/links/{code}/picture",
    summary: "Sets the picture Messages shows for the lifter's friend link or one of their program links. Idempotent.",
    pathParams: { code: "FriendCode" },
    body: "PhotoSpec",
    responses: { ...answers, 404: { description: "No such link of the lifter's.", body: "HttpError" } },
  },
  {
    operationId: "putWorkoutLink",
    method: "put",
    path: "/v1/links/{code}/workout",
    summary: "Makes a link to a finished workout or a PR, under a code the phone chose. Idempotent.",
    pathParams: { code: "FriendCode" },
    body: "WorkoutLinkSpec",
    responses: {
      ...answers,
      404: { description: "The lifter's profile isn't on the server yet.", body: "HttpError" },
      409: { description: "Another link has this code.", body: "HttpError" },
    },
  },
];
