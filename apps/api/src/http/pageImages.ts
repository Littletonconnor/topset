// The pictures the pages' links use: Topset's icon, for Messages, browser tabs
// and the Home Screen, and the cards Messages shows for a friend link
// and for a program sent to a friend. Read from disk once, at start.
import { readFileSync } from "node:fs";
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";

const FILES = {
  "icon.png": readFileSync(new URL("topsetIcon.png", import.meta.url)),
  "program-link.png": readFileSync(new URL("programLinkPreview.png", import.meta.url)),
  "friend-link.png": readFileSync(new URL("friendLinkPreview.png", import.meta.url)),
} as const;

export const ICON_PATH = "/images/icon.png";
/** 1200 × 630, the shape link previews are drawn in. */
export const FRIEND_LINK_IMAGE_PATH = "/images/friend-link.png";
export const PROGRAM_LINK_IMAGE_PATH = "/images/program-link.png";

const isFile = (name: string): name is keyof typeof FILES => Object.hasOwn(FILES, name);

export function pageImageRoutes() {
  return new Hono<HttpEnv>().get("/images/:name", (c) => {
    const name = c.req.param("name");
    if (!isFile(name)) {
      return c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);
    }
    c.header("Cache-Control", "public, max-age=86400");
    return c.body(new Uint8Array(FILES[name]), 200, { "Content-Type": "image/png" });
  });
}
