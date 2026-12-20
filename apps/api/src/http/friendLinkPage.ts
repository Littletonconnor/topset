// The page behind a friend link, mcp.gettopset.app/f/<code>, for when the
// app has not claimed the link: on a computer, or before Topset is installed.
// Its title is also what Messages shows in the link's preview.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { friendLinkOwner } from "../services/friendLinks.ts";
import { STYLE } from "./appLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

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
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title><meta property="og:title" content="${title}"><meta property="og:site_name" content="Topset">
<meta property="og:description" content="Train together on Topset."><style>${STYLE}</style></head><body><main>
<h1>${title}</h1><p>On your iPhone with Topset, open this link to add them.</p>
<a class="go" href="topset://friends/${code}">Open in Topset</a>
</main></body></html>`;
}

export function friendLinkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/f/:code", async (c) => {
    const code = FriendCode.safeParse(c.req.param("code"));
    const name = code.success ? await friendLinkOwner(deps, code.data) : null;
    if (!code.success || name === null) {
      return c.json({ error: "not_found", message: "This friend link isn't working any more." }, 404);
    }
    return c.html(friendLinkPage(name, code.data));
  });
}
