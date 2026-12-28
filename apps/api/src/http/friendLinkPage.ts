// The page behind a friend link, mcp.gettopset.app/f/<code>, for when the
// app has not claimed the link: on a computer, or before Topset is installed.
// Its title and picture are also what Messages shows in the link's preview.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { friendLinkOwner, normalCode } from "../services/friendLinks.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { APP_ORIGIN } from "../services/openLink.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { FRIEND_LINK_IMAGE_PATH, linkPicturePath } from "./pageImages.ts";
import { escaped, linkPage, page, STACK } from "./pageStyle.ts";

/**
 * Topset's Apple ID, from App Store Connect › App Information. It is Topset's from the day the app was registered;
 * Safari shows its own Open or View bar for it once the app is on the App Store, and nothing before.
 */
const APP_STORE_ID = "6846258646";

const STYLE = `main{max-width:420px;min-height:100vh;min-height:100dvh;margin:0 auto;padding:48px 20px;display:flex;flex-direction:column;justify-content:center}
.mark{margin-bottom:24px}h1{margin-bottom:24px}dl{margin:0 0 24px;background:var(--card);border-radius:24px;padding:4px 20px}
dl>div{padding:14px 0}dl>div+div{border-top:1px solid var(--line)}dt{font-weight:600}dd{margin:0;color:var(--ink2);font-size:15px}
.note{font-size:15px;margin:20px 0 0}`;

/** What two friends get, in the order they will meet it. */
const TOGETHER = [
  ["See each other’s week", "Days trained against your own plans"],
  ["Compare your lifts", "Your level beside theirs on the lifts you both do"],
  ["Set a challenge", "On workouts, one lift, or walks and runs"],
];

/** "Sam Lee" to "Sam", with a capital, for a page and a preview that greet a friend. */
export function firstName(name: string): string {
  const [first = ""] = name.trim().split(/\s+/);
  return first.charAt(0).toUpperCase() + first.slice(1);
}

/** What Messages shows for a link: its title, a line and a picture, all already escaped. */
export function previewTags(link: { title: string; description: string; image: string; opens: string }): string {
  return [
    `<meta property="og:title" content="${link.title}">`,
    `<meta property="og:site_name" content="Topset">`,
    `<meta property="og:description" content="${link.description}">`,
    `<meta property="og:image" content="${APP_ORIGIN}${link.image}">`,
    `<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">`,
    `<meta name="twitter:card" content="summary_large_image">`,
    `<meta name="apple-itunes-app" content="app-id=${APP_STORE_ID}, app-argument=${link.opens}">`,
  ].join("");
}

/** "Train with Sam on Topset": what the two get, a button into the app, and what to do without it. */
export function friendLinkPage(name: string, code: string, image: string): string {
  const title = `Train with ${escaped(firstName(name))} on Topset`;
  const rows = TOGETHER.map(([what, how]) => `<div><dt>${what}</dt><dd>${how}</dd></div>`).join("");
  const head = previewTags({
    title,
    description: "See each other’s week, compare lifts and set challenges.",
    image,
    opens: `${APP_ORIGIN}/f/${code}`,
  });
  const body = `<main>${STACK}<h1>${title}</h1><dl>${rows}</dl><a class="go" href="topset://friends/${code}">Open in Topset</a><p class="note">New to Topset? Put it on your iPhone, then open this link again to add ${escaped(firstName(name))}. You each choose what the other sees.</p></main>`;
  return page({ title, style: STYLE, head, body });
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
    const picture = linkPicturePath(code.data, await pictureVersion(deps, normalCode(code.data)));
    return c.html(friendLinkPage(name, code.data, picture ?? FRIEND_LINK_IMAGE_PATH));
  });
}
