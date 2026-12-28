// The page behind a workout or PR a lifter sent, mcp.gettopset.app/w/<code>.
// The app doesn't claim it, so it opens in the browser for everyone: the
// picture Messages showed, then every lift. Its words are the ones the lifter
// saw when they sent it, so hidden weights are not here to show.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import type { WorkoutLinkLine } from "@topset/schema/sharedLinks.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { workoutLink } from "../services/openLink.ts";
import { openWorkoutLink } from "../services/workoutLinks.ts";
import type { WorkoutLink } from "../services/workoutLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { firstName, previewTags } from "./friendLinkPage.ts";
import { justSent } from "./justSent.ts";
import { linkPicturePath, WORKOUT_LINK_IMAGE_PATH } from "./pageImages.ts";
import { escaped, linkPage, page, TOP_PICTURE } from "./pageStyle.ts";

const STYLE = `main{max-width:420px;margin:0 auto;padding:0 20px 48px}${TOP_PICTURE}
section{background:var(--card);border-radius:24px;padding:6px 20px;margin-top:20px}.note{font-size:15px;margin:16px 0 0}
ul{list-style:none;margin:0;padding:0}li{display:flex;align-items:center;gap:8px;padding:13px 0;font-weight:600}li+li{border-top:1px solid var(--line)}
li span{margin-left:auto;color:var(--ink2);font-weight:400;white-space:nowrap}li i{font:700 12px/20px inherit;font-style:normal;font-size:12px;color:#6B4A00;background:#FFE9A8;border-radius:5px;padding:0 6px}`;

/** "a Back Squat PR", "an Overhead Press PR". */
const withArticle = (name: string): string => `${/^[aeiou]/i.test(name) ? "an" : "a"} ${name}`;

/** "Connor finished Lower" or "Connor hit a Back Squat PR", already escaped. */
const titleOf = ({ sender, kind, name }: WorkoutLink): string => {
  const who = escaped(firstName(sender));
  return kind === "best" ? `${who} hit ${withArticle(escaped(name))} PR` : `${who} finished ${escaped(name)}`;
};

const lineOf = ({ name, figure, best }: WorkoutLinkLine): string =>
  `<li>${escaped(name)}${best ? "<i>PR</i>" : ""}<span>${escaped(figure)}</span></li>`;

/** The workout as it was sent: its picture, how much was done, and each lift with its top set. */
export function workoutLinkPage(link: WorkoutLink, image: string): string {
  const title = titleOf(link);
  const detail = link.detail === null ? "" : escaped(link.detail);
  const head = previewTags({ title, description: detail, image, opens: workoutLink(link.code) });
  const lifts = link.lines.length === 0 ? "" : `<section><ul>${link.lines.map(lineOf).join("")}</ul></section>`;
  const under = detail === "" ? "" : `<p>${detail}</p>`;
  const body = `<main><img class="top" src="${image}" width="1200" height="630" alt=""><h1>${title}</h1>${under}${lifts}<p class="note">Logged with Topset</p></main>`;
  return page({ title, style: STYLE, head, body });
}

/** For a workout its sender deleted, or a link that was cut short. */
const GONE = linkPage({
  title: "This workout link has expired",
  text: "Ask your friend to send the workout again from Topset.",
});

export function workoutLinkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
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
    return c.html(workoutLinkPage(link, linkPicturePath(link.code, version) ?? WORKOUT_LINK_IMAGE_PATH));
  });
}
