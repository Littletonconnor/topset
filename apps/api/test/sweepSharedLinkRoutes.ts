// The route sweep's cases for a link's picture and for a workout sent as a
// link: the sweep's lifter sends both, and anyone opens them.
import { userCaller } from "../src/services/caller.ts";
import { getFriendLink } from "../src/services/friendLinks.ts";
import { putWorkoutLink } from "../src/services/workoutLinks.ts";
import { jpegOf, lowerDay } from "./sharedLinkSpecs.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

/** About the size the app sends. */
const PICTURE = jpegOf(7, 100_000);

const put = (ctx: SweepContext, path: string, body: object) =>
  new Request(`${ctx.url}${path}`, {
    method: "PUT",
    headers: { ...ctx.headers, "content-type": "application/json" },
    body: JSON.stringify(body),
  });

async function sentWorkout(ctx: SweepContext): Promise<string> {
  const code = "SWEEP00003";
  await putWorkoutLink(ctx.deps, userCaller(ctx.athleteId), { code, spec: lowerDay({ jpeg_base64: PICTURE }) });
  return code;
}

export const SHARED_LINK_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "PUT /v1/links/:code/picture": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { code } = await getFriendLink(ctx.deps, userCaller(ctx.athleteId));
      return put(ctx, `/v1/links/${code}/picture`, { jpeg_base64: PICTURE });
    },
  },
  "PUT /v1/links/:code/workout": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => put(ctx, "/v1/links/SWEEP00004/workout", lowerDay({ jpeg_base64: PICTURE })),
  },
  "GET /w/:code": {
    budget: "mcp_read",
    status: 200,
    signedIn: false,
    make: async (ctx) => new Request(`${ctx.url}/w/${await sentWorkout(ctx)}`),
  },
  "GET /images/links/:code": {
    budget: "mcp_read",
    status: 200,
    signedIn: false,
    make: async (ctx) => new Request(`${ctx.url}/images/links/${await sentWorkout(ctx)}`),
  },
};
