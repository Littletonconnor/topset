// The features on for the lifter, asked on its own or as a part of
// GET /v1/latest. Part of the ROUTES table in routes.ts.
import { signedOut } from "./route.ts";
import type { Route } from "./route.ts";

export const FEATURE_ROUTES: readonly Route[] = [
  {
    operationId: "listFeatures",
    method: "get",
    path: "/v1/features",
    summary: "The features turned on for the lifter, and the oldest app build that still works well.",
    responses: {
      200: { description: "The features by name, one left out being off, and the build.", body: "FeatureList" },
      403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "listFeaturesForEveryone",
    method: "get",
    path: "/features",
    summary: "The features on for everyone, for a phone with no account. Needs no sign-in.",
    responses: { 200: { description: "As /v1/features answers, with nothing about a lifter.", body: "FeatureList" } },
  },
];
