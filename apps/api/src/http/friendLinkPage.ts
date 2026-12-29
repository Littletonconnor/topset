// The page behind a friend link, mcp.gettopset.app/f/<code>, for when the
// app has not claimed the link: on a computer, or before Topset is installed.
// Its title and picture are also what Messages shows in the link's preview.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import { firstName } from "../services/firstName.ts";
import { friendLinkOwner, normalCode } from "../services/friendLinks.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { APP_ORIGIN } from "../services/openLink.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { FRIEND_CARDS_IMAGE_PATH, FRIEND_LINK_IMAGE_PATH, linkPicturePath } from "./pageImages.ts";
import { escaped, linkPage } from "./pageStyle.ts";
import { sendPage } from "./sentPage.ts";
import type { SentPage } from "./sentPage.ts";

/** The page for a friend link: who sent it, and what the two of them get. */
export function friendLinkPage(name: string, code: string, image: string): SentPage {
  const sender = firstName(name);
  return {
    title: `Train with ${escaped(sender)} on Topset`,
    heading: `Train with ${escaped(sender)}`,
    description: "See each other’s workouts, compare lifts and set challenges.",
    image,
    link: `${APP_ORIGIN}/f/${code}`,
    opens: `topset://friends/${code}`,
    sender,
    more: `<img src="${FRIEND_CARDS_IMAGE_PATH}" width="370" height="302" alt="The leaderboard and a tug of war between two friends, in Topset">`,
  };
}

/** For a link its owner has replaced, or one that was cut short. */
const GONE = linkPage({
  title: "This friend link has expired",
  text: "Ask your friend to send a new one from Topset, under You › Friends.",
});

export function friendLinkRoutes(options: Pick<HttpOptions, "deps" | "installUrl">) {
  const { deps, installUrl } = options;
  return new Hono<HttpEnv>().get("/f/:code", async (c) => {
    const code = FriendCode.safeParse(c.req.param("code"));
    const name = code.success ? await friendLinkOwner(deps, code.data) : null;
    if (!code.success || name === null) {
      return c.html(GONE, 404);
    }
    const picture = linkPicturePath(code.data, await pictureVersion(deps, normalCode(code.data)));
    return sendPage(c, friendLinkPage(name, code.data, picture ?? FRIEND_LINK_IMAGE_PATH), installUrl);
  });
}
