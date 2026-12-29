// The routes behind the free week and paying. Part of the ROUTES table in
// routes.ts; the shapes are in membership.ts.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const MEMBERSHIP_ROUTES: readonly Route[] = [
  {
    operationId: "getMembership",
    method: "get",
    path: "/v1/membership",
    summary: "Whether the lifter is on a free period, paying, or neither.",
    responses: { 200: { description: "The membership.", body: "Membership" }, ...lifterOnly },
  },
  {
    operationId: "putMembership",
    method: "put",
    path: "/v1/membership",
    summary: "Stores the subscription Apple signed for this lifter. Idempotent; older facts never replace newer ones.",
    body: "MembershipProof",
    responses: {
      200: { description: "The membership it gives.", body: "Membership" },
      400: { description: "Not signed by Apple for Topset.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
