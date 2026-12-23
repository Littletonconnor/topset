// The route sweep's cases for profile photos between friends. The sweep's
// lifter reads their own photo, stored first; the photo is the bytes a JPEG
// starts with, padded to the size the app sends.
import { FriendPhoto, FriendPhotos } from "@topset/schema/friendPhotos.ts";
import { userCaller } from "../src/services/caller.ts";
import { putPhoto } from "../src/services/friendPhotos.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const PHOTO = {
  jpeg_base64: Buffer.concat([Buffer.from("/9j/", "base64"), Buffer.alloc(50_000, 7)]).toString("base64"),
};

const own = (ctx: SweepContext) => userCaller(ctx.athleteId);

export const FRIEND_PHOTO_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/friends/photos": {
    budget: "mcp_read",
    status: 200,
    output: FriendPhotos,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/photos`, { headers: ctx.headers }),
  },
  "PUT /v1/friends/photo": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/friends/photo`, {
        method: "PUT",
        headers: { ...ctx.headers, "content-type": "application/json" },
        body: JSON.stringify(PHOTO),
      }),
  },
  "DELETE /v1/friends/photo": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/friends/photo`, { method: "DELETE", headers: ctx.headers }),
  },
  "GET /v1/friends/:id/photo": {
    budget: "mcp_read",
    status: 200,
    output: FriendPhoto,
    signedIn: true,
    make: async (ctx) => {
      await putPhoto(ctx.deps, own(ctx), PHOTO);
      return new Request(`${ctx.url}/v1/friends/${ctx.athleteId}/photo`, { headers: ctx.headers });
    },
  },
};
