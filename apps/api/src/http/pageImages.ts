// The pictures the pages' links use: Topset's icon, for Messages, browser tabs
// and the Home Screen, the picture a phone drew for one link, and the ones
// Topset shows for a link that has none, read from disk once, at start.
import { readFileSync } from "node:fs";
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { normalCode } from "../services/friendLinks.ts";
import { linkPicture } from "../services/linkPictures.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

const FILES = {
  "icon.png": readFileSync(new URL("topsetIcon.png", import.meta.url)),
  "program-link.png": readFileSync(new URL("programLinkPreview.png", import.meta.url)),
  "friend-link.png": readFileSync(new URL("friendLinkPreview.png", import.meta.url)),
  "friend-cards.webp": readFileSync(new URL("friendCards.webp", import.meta.url)),
} as const;

export const ICON_PATH = "/images/icon.png";
/** 1200 × 630, the shape link previews are drawn in. */
export const FRIEND_LINK_IMAGE_PATH = "/images/friend-link.png";
/** Two of the app's own cards, shown under a friend link at 370 × 302. */
export const FRIEND_CARDS_IMAGE_PATH = "/images/friend-cards.webp";
export const PROGRAM_LINK_IMAGE_PATH = "/images/program-link.png";
/** The same loaded bar as a program's: a workout link always carries its own picture. */
export const WORKOUT_LINK_IMAGE_PATH = PROGRAM_LINK_IMAGE_PATH;

/** Where a link's own picture is, or null for a link without one. A new picture has a new address. */
export const linkPicturePath = (code: string, version: string | null): string | null =>
  version === null ? null : `/images/links/${code}?v=${version}`;

const NOTHING = { error: "not_found", message: "Topset has nothing at this path." } as const;

const isFile = (name: string): name is keyof typeof FILES => Object.hasOwn(FILES, name);

export function pageImageRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .get("/images/links/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      const jpeg = code.success ? await linkPicture(deps, normalCode(code.data)) : null;
      if (jpeg === null) {
        return c.json(NOTHING, 404);
      }
      c.header("Cache-Control", "public, max-age=86400");
      return c.body(new Uint8Array(jpeg), 200, { "Content-Type": "image/jpeg" });
    })
    .get("/images/:name", (c) => {
      const name = c.req.param("name");
      if (!isFile(name)) {
        return c.json(NOTHING, 404);
      }
      c.header("Cache-Control", "public, max-age=86400");
      return c.body(new Uint8Array(FILES[name]), 200, {
        "Content-Type": name.endsWith(".webp") ? "image/webp" : "image/png",
      });
    });
}
