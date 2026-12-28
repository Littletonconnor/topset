// The page behind a program sent to a friend, mcp.gettopset.app/p/<code>, for
// when the app has not claimed the link: on a computer, or before Topset is
// installed. It lists the whole program, and its title and picture are what
// Messages shows in the link's preview. The sender's weights are never on it.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import type { Prescription } from "@topset/schema/program.ts";
import { exerciseById } from "../services/catalog.ts";
import { openProgramLink } from "../services/friendProgramPlan.ts";
import type { ProgramLink, SharedPlan } from "../services/friendProgramPlan.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { programLink } from "../services/openLink.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { firstName, previewTags } from "./friendLinkPage.ts";
import { justSent } from "./justSent.ts";
import { linkPicturePath, PROGRAM_LINK_IMAGE_PATH } from "./pageImages.ts";
import { escaped, linkPage, page, STACK, TOP_PICTURE } from "./pageStyle.ts";

const STYLE = `main{max-width:420px;margin:0 auto;padding:0 20px 48px}${TOP_PICTURE}
.mark{margin:0 0 24px}.go{margin:24px 0 0}.note{font-size:15px;margin:16px 0 0}
section{background:var(--card);border-radius:24px;padding:16px 20px 6px;margin-top:16px}h2{font-size:20px;margin:0 0 4px}
ul{list-style:none;margin:0;padding:0}li{display:flex;justify-content:space-between;gap:16px;padding:11px 0}li+li{border-top:1px solid var(--line)}li span{color:var(--ink2);white-space:nowrap}`;

const span = (low: number, high: number): string => (low === high ? String(low) : `${low}–${high}`);

/** "3 × 6–8", "3 × 30 s" or "3 × 40 m". */
export function dose({ sets, reps, target }: Prescription): string {
  if (target.kind === "time") {
    return `${sets} × ${span(target.seconds, target.max_seconds ?? target.seconds)} s`;
  }
  if (target.kind === "distance") {
    return `${sets} × ${span(target.meters, target.max_meters ?? target.meters)} m`;
  }
  return reps === null ? `${sets} ${sets === 1 ? "set" : "sets"}` : `${sets} × ${span(reps.min, reps.max)}`;
}

const lengthOf = ({ days, weeks }: SharedPlan): string =>
  `${days.length} ${days.length === 1 ? "day" : "days"} a week, ${weeks} ${weeks === 1 ? "week" : "weeks"}`;

/** "Train Strength and Size with Connor": every day of it, a button into the app, and what to do without it. */
export function programLinkPage({ name, code, plan }: ProgramLink, image: string): string {
  const sender = escaped(firstName(name));
  const title = `Train ${escaped(plan.name)} with ${sender}`;
  const own = new Map<string, string>(plan.exercises.map((exercise) => [exercise.id, exercise.name]));
  const nameOf = (id: string): string => escaped(exerciseById(id)?.name ?? own.get(id) ?? "Your own lift");
  const days = plan.days
    .map((day) => {
      const lifts = day.prescriptions.map((slot) => `<li>${nameOf(slot.exercise_id)}<span>${dose(slot)}</span></li>`);
      return `<section><h2>${escaped(day.name)}</h2><ul>${lifts.join("")}</ul></section>`;
    })
    .join("");
  const head = previewTags({
    title,
    description: lengthOf(plan),
    image,
    opens: programLink(code),
  });
  const body = `<main><img class="top" src="${image}" width="1200" height="630" alt="">${STACK}<h1>${title}</h1><p>${lengthOf(plan)}. You start at week 1, and Topset finds your weights.</p><a class="go" href="topset://p/${code}">Open in Topset</a><p class="note">New to Topset? Put it on your iPhone, then open this link again to start with ${sender}.</p>${days}</main>`;
  return page({ title, style: STYLE, head, body });
}

/** For a link its sender stopped, or one that was cut short. */
const GONE = linkPage({
  title: "This program link has expired",
  text: "Ask your friend to send the program again from Topset.",
});

/** How long after a link is made its picture may still be on the way. */
const JUST_SENT_MS = 20_000;

export function programLinkRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().get("/p/:code", async (c) => {
    const code = FriendCode.safeParse(c.req.param("code"));
    const link = code.success
      ? await justSent(
          async () => openProgramLink(deps, code.data),
          (found) => found !== null,
        )
      : null;
    if (link === null) {
      return c.html(GONE, 404);
    }
    // One sent a moment ago may still be waiting for its picture.
    const isNew = deps.now().getTime() - link.sentAt.getTime() < JUST_SENT_MS;
    const version = await justSent(
      async () => pictureVersion(deps, link.code),
      (found) => found !== null || !isNew,
    );
    return c.html(programLinkPage(link, linkPicturePath(link.code, version) ?? PROGRAM_LINK_IMAGE_PATH));
  });
}
