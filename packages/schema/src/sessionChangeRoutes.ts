// The route a phone keeps its workouts current with. Part of the ROUTES table
// in routes.ts; the shapes are in sessionChanges.ts.
import { signedOut } from "./route.ts";
import type { Route } from "./route.ts";
import { SessionChangesQuery } from "./sessionChanges.ts";

export const SESSION_CHANGE_ROUTES = [
  {
    operationId: "listSessionChanges",
    method: "get",
    path: "/v1/sessions/changes",
    summary: "Sessions saved or deleted since a marker, whatever their date.",
    query: SessionChangesQuery,
    responses: {
      200: { description: "The changes, oldest first, and the marker for the next read.", body: "SessionChanges" },
      400: { description: "Not a marker this server gave out.", body: "HttpError" },
      ...signedOut,
    },
  },
] as const satisfies readonly Route[];
