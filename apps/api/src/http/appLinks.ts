// App links: the file that lets the iPhone app claim /open/* and /f/* links on this
// domain, and the page such a link shows where the app has not claimed it,
// such as on a computer or before the app is installed.
import { Hono } from "hono";
import { LINK_KINDS, schemeLink } from "../services/openLink.ts";
import type { LinkKind } from "../services/openLink.ts";
import type { HttpEnv } from "./context.ts";

/** Team id and bundle id of the iPhone app, as Apple's App ID names it. */
const IPHONE_APP_ID = "ZB22VWXUUQ.app.topset.Topset";

/** Apple reads this to let the app open /open/* links and friend links itself. */
export const APPLE_APP_SITE_ASSOCIATION = {
  applinks: { details: [{ appIDs: [IPHONE_APP_ID], components: [{ "/": "/open/*" }, { "/": "/f/*" }] }] },
} as const;

const ID = /^[a-z]{3}_[0-9A-HJKMNP-TV-Z]{26}$/;

const TITLES: Readonly<Record<LinkKind, string>> = {
  proposals: "A draft from your AI",
  reports: "A progress report",
};

const isKind = (kind: string): kind is LinkKind => LINK_KINDS.some((known) => known === kind);

export const STYLE = `:root{color-scheme:dark light;--bg:#000;--ink:#fff;--ink2:rgba(235,235,245,.62);--accent:#0071E3;--on:#FFFFFF}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--ink:#000;--ink2:rgba(60,60,67,.78)}}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.4 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif}
main{max-width:420px;margin:0 auto;padding:64px 20px}h1{font-size:28px;line-height:1.15;margin:0 0 8px}p{margin:0 0 24px;color:var(--ink2)}
a.go{display:block;text-align:center;text-decoration:none;min-height:50px;line-height:50px;font-weight:600;border-radius:14px;background:var(--accent);color:var(--on)}`;

/** The page behind a link: a button into the app, and where to look otherwise. */
export function openPage(kind: LinkKind, id: string): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${TITLES[kind]} · Topset</title><style>${STYLE}</style></head><body><main>
<h1>${TITLES[kind]}</h1><p>On your iPhone, open it in Topset.</p>
<a class="go" href="${schemeLink(kind, id)}">Open in Topset</a>
</main></body></html>`;
}

export function appLinkRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/.well-known/apple-app-site-association", (c) => c.json(APPLE_APP_SITE_ASSOCIATION));
  app.get("/open/:kind/:id", (c) => {
    const { kind, id } = c.req.param();
    if (!isKind(kind) || !ID.test(id)) {
      return c.json({ error: "not_found", message: "Topset has no page at this link." }, 404);
    }
    return c.html(openPage(kind, id));
  });
  return app;
}
