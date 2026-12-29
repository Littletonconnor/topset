// The page behind a workout or PR a lifter sent, mcp.gettopset.app/w/<code>.
// The app doesn't claim it, so it opens in the browser for everyone: the
// picture Messages showed, then every lift. Its words are the ones the lifter
// saw when they sent it, so hidden weights are not here to show.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import type { WorkoutLinkLine } from "@topset/schema/sharedLinks.ts";
import { firstName } from "../services/firstName.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { workoutLink } from "../services/openLink.ts";
import { openWorkoutLink } from "../services/workoutLinks.ts";
import type { WorkoutLink } from "../services/workoutLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { justSent } from "./justSent.ts";
import { linkPicturePath, WORKOUT_LINK_IMAGE_PATH } from "./pageImages.ts";
import { escaped, linkPage, STACK } from "./pageStyle.ts";
import { sendPage } from "./sentPage.ts";
import type { SentPage } from "./sentPage.ts";

const PR = "<i>PR</i>";

/** What sent it, for someone who has never heard of Topset. */
const FROM_TOPSET = `<div class="card from">${STACK}<div><b>Topset</b><p>The strength training log for iPhone</p></div></div>`;

/** "a Back Squat PR", "an Overhead Press PR". */
const withArticle = (name: string): string => `${/^[aeiou]/i.test(name) ? "an" : "a"} ${name}`;

/** "Connor finished Lower" or "Connor hit a Back Squat PR", already escaped. */
const titleOf = ({ sender, kind, name }: WorkoutLink): string => {
  const who = escaped(firstName(sender));
  return kind === "best" ? `${who} hit ${withArticle(escaped(name))} PR` : `${who} finished ${escaped(name)}`;
};

const lineOf = ({ name, figure, best }: WorkoutLinkLine): string =>
  `<li>${escaped(name)}${best ? PR : ""}<span>${escaped(figure)}</span></li>`;

/** The page for a workout as it was sent: how much was done, each lift with its top set, and where it was logged. */
export function workoutLinkPage(link: WorkoutLink, image: string): SentPage {
  const lifts = link.lines.length === 0 ? "" : `<ul class="card">${link.lines.map(lineOf).join("")}</ul>`;
  return {
    title: titleOf(link),
    description: link.detail === null ? "" : escaped(link.detail),
    image,
    link: workoutLink(link.code),
    opens: `topset://w/${link.code}`,
    sender: firstName(link.sender),
    more: `${lifts}${FROM_TOPSET}`,
  };
}

/** For a workout its sender deleted, or a link that was cut short. */
const GONE = linkPage({
  title: "This workout link has expired",
  text: "Ask your friend to send the workout again from Topset.",
});

export function workoutLinkRoutes(options: Pick<HttpOptions, "deps" | "installUrl">) {
  const { deps, installUrl } = options;
  return new Hono<HttpEnv>().get("/w/:code", async (c) => {
    const code = FriendCode.safeParse(c.req.param("code"));
    const link = code.success
      ? await justSent(
          async () => openWorkoutLink(deps, code.data),
          (found) => found !== null,
        )
      : null;
    if (link === null) {
      return c.html(GONE, 404);
    }
    const version = await pictureVersion(deps, link.code);
    const image = linkPicturePath(link.code, version) ?? WORKOUT_LINK_IMAGE_PATH;
    return sendPage(c, workoutLinkPage(link, image), installUrl);
  });
}
