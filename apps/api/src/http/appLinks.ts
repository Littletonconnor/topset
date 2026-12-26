// App links: the file that lets the iPhone app claim /open/*, /f/* and /p/* links on this
// domain, and the page such a link shows where the app has not claimed it,
// such as on a computer or before the app is installed.
import { Hono } from "hono";
import { LINK_KINDS, schemeLink } from "../services/openLink.ts";
import type { LinkKind } from "../services/openLink.ts";
import type { HttpEnv } from "./context.ts";
import { linkPage } from "./pageStyle.ts";

/** Team id and bundle id of the iPhone app, as Apple's App ID names it. */
const IPHONE_APP_ID = "ZB22VWXUUQ.app.topset.Topset";

/** Apple reads this to let the app open /open/* links, friend links and program links itself. */
export const APPLE_APP_SITE_ASSOCIATION = {
  applinks: {
    details: [{ appIDs: [IPHONE_APP_ID], components: [{ "/": "/open/*" }, { "/": "/f/*" }, { "/": "/p/*" }] }],
  },
} as const;

const ID = /^[a-z]{3}_[0-9A-HJKMNP-TV-Z]{26}$/;

const TITLES: Readonly<Record<LinkKind, string>> = {
  proposals: "A draft from your AI",
  reports: "A recap of your training",
};

const isKind = (kind: string): kind is LinkKind => LINK_KINDS.some((known) => known === kind);

/** The page behind a link: a button into the app. */
export function openPage(kind: LinkKind, id: string): string {
  return linkPage({
    title: TITLES[kind],
    text: "It's waiting in Topset on your iPhone.",
    button: { label: "Open in Topset", href: schemeLink(kind, id) },
    note: 'On a computer? Open this link on your iPhone. <a href="/support">Get help</a>',
  });
}

export function appLinkRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/.well-known/apple-app-site-association", (c) => c.json(APPLE_APP_SITE_ASSOCIATION));
  app.get("/open/:kind/:id", (c) => {
    const { kind, id } = c.req.param();
    if (!isKind(kind) || !ID.test(id)) {
      return c.html(
        linkPage({
          title: "Check this link",
          text: 'It may have been cut short when it was sent. Open Topset to see your drafts and recaps, or <a href="/support">get help</a>.',
        }),
        404,
      );
    }
    return c.html(openPage(kind, id));
  });
  return app;
}
