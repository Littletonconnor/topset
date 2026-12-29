// The one route a phone asks every minute it is open: everything an open app
// keeps fresh, in one answer that leaves out whatever hasn't changed. Part of
// the ROUTES table in routes.ts; the answer's shape is in latest.ts.
import { z } from "zod";
import { SavedReportQuery } from "./notes.ts";
import { signedOut } from "./route.ts";
import type { Route } from "./route.ts";

/** A part as the server last sent it. It differs whenever the part does, and means nothing else. */
export const LatestTag = z.string().regex(/^[0-9a-f]{16}$/);

/** The parts of the answer, each named after what its own route answers. */
export const LATEST_PARTS = [
  "proposals",
  "connections",
  "reports",
  "goals",
  "insights",
  "friends",
  "challenges",
  "features",
] as const;

/** The tag of each part the phone already holds. One left out is always sent whole. */
export const LatestQuery = z.object({
  proposals: LatestTag.optional(),
  connections: LatestTag.optional(),
  reports: LatestTag.optional(),
  goals: LatestTag.optional(),
  insights: LatestTag.optional(),
  friends: LatestTag.optional(),
  challenges: LatestTag.optional(),
  features: LatestTag.optional(),
  /** Only reports saved after this, as GET /v1/reports takes it. */
  reports_since: SavedReportQuery.shape.since,
});

export type LatestPart = (typeof LATEST_PARTS)[number];
export type LatestQuery = z.infer<typeof LatestQuery>;

export const LATEST_ROUTES: readonly Route[] = [
  {
    operationId: "getLatest",
    method: "get",
    path: "/v1/latest",
    summary:
      "Drafts of every status, connections, reports, goals, insights, friends, challenges and features, where they changed.",
    query: LatestQuery,
    responses: {
      200: { description: "Each part whole, or null where the tag sent still stands.", body: "Latest" },
      400: { description: "A tag or reports_since is not one the server sent.", body: "HttpError" },
      403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
      ...signedOut,
    },
  },
];
