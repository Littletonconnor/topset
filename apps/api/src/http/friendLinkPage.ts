// The page behind a friend link, mcp.gettopset.app/f/<code>, for when the
// app has not claimed the link: on a computer, or before Topset is installed.
// Its title is also what Messages shows in the link's preview.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { friendLinkOwner } from "../services/friendLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { linkPage } from "./pageStyle.ts";

const ESCAPES: Readonly<Record<string, string>> = {
  "&": "&amp;",
  "<": "&lt;",
  ">": "&gt;",
  '"': "&quot;",
  "'": "&#39;",
};

const escaped = (text: string): string => text.replaceAll(/[&<>"']/g, (char) => ESCAPES[char] ?? char);

/** "Add Sam as a friend?", with a button into the app. */
export function friendLinkPage(name: string, code: string): string {
  const title = `Add ${escaped(name)} as a friend?`;
  return linkPage({
    title,
    text: "See each other's workouts and set challenges in Topset, the strength training log for iPhone.",
    button: { label: "Open in Topset", href: `topset://friends/${code}` },
    note: "On a computer, or new to Topset? Open this link on your iPhone once Topset is on it.",
    head: `<meta property="og:title" content="${title}"><meta property="og:site_name" content="Topset"><meta property="og:description" content="Train together on Topset.">`,
  });
}

/** For a link its owner has replaced, or one that was cut short. */
const GONE = linkPage({
  title: "This friend link has expired",
  text: "Ask your friend to send a new one from Topset, under You › Friends.",
});

export function friendLinkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/f/:code", async (c) => {
    const code = FriendCode.safeParse(c.req.param("code"));
    const name = code.success ? await friendLinkOwner(deps, code.data) : null;
    if (!code.success || name === null) {
      return c.html(GONE, 404);
    }
    return c.html(friendLinkPage(name, code.data));
  });
}
