// The features on for the lifter, asked on its own or as a part of
// GET /v1/latest. Part of the ROUTES table in routes.ts.
import { signedOut } from "./route.ts";
import type { Route } from "./route.ts";

export const FEATURE_ROUTES: readonly Route[] = [
  {
    operationId: "listFeatures",
    method: "get",
    path: "/v1/features",
    summary: "The features turned on for the lifter.",
    responses: {
      200: { description: "Their names. One left out is off.", body: "FeatureList" },
      403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
      ...signedOut,
    },
  },
];
