// /v1/friends/photo and /v1/friends/photos (RFC 0030): the lifter's photo, as
// friends see it, and friends' photos. Mounted in friends.ts, behind its check
// that the lifter is the one asking.
import { Hono } from "hono";
import { PhotoSpec } from "@topset/schema/friendPhotos.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { deletePhoto, friendPhoto, photoVersions, putPhoto } from "../services/friendPhotos.ts";
import { isFailure } from "../services/failures.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { readBody } from "./readBody.ts";

export function friendPhotoRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/photos", async (c) => c.json(await photoVersions(deps, c.get("caller"))))
    .put("/photo", async (c) => {
      const spec = await readBody(c, PhotoSpec);
      if (!spec.success) {
        return c.json({ error: "invalid_input", message: "Send jpeg_base64, a JPEG of at most 200 KB." }, 400);
      }
      const refused = await putPhoto(deps, c.get("caller"), spec.data);
      return refused === null
        ? c.body(null, 204)
        : c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));
    })
    .delete("/photo", async (c) => {
      await deletePhoto(deps, c.get("caller"));
      return c.body(null, 204);
    })
    .get("/:id/photo", async (c) => {
      const id = AthleteID.safeParse(c.req.param("id"));
      if (!id.success) {
        return c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);
      }
      const photo = await friendPhoto(deps, c.get("caller"), id.data);
      return isFailure(photo)
        ? c.json({ error: photo.error.code, message: photo.error.message }, failureStatus(photo))
        : c.json(photo);
    });
}
