// The page behind a program sent to a friend, mcp.gettopset.app/p/<code>, for
// when the app has not claimed the link: on a computer, or before Topset is
// installed. It lists the whole program, and its title and picture are what
// Messages shows in the link's preview. The sender's weights are never on it.
import { Hono } from "hono";
import { FriendCode } from "@topset/schema/friends.ts";
import type { Prescription } from "@topset/schema/program.ts";
import { firstName } from "../services/firstName.ts";
import { exerciseById } from "../services/catalog.ts";
import { openProgramLink } from "../services/friendProgramPlan.ts";
import type { ProgramLink, SharedPlan } from "../services/friendProgramPlan.ts";
import { pictureVersion } from "../services/linkPictures.ts";
import { programLink } from "../services/openLink.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { justSent } from "./justSent.ts";
import { linkPicturePath, PROGRAM_LINK_IMAGE_PATH } from "./pageImages.ts";
import { escaped, linkPage } from "./pageStyle.ts";
import { sendPage } from "./sentPage.ts";
import type { SentPage } from "./sentPage.ts";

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

/** The page for a program: how long it runs and every day of it. */
export function programLinkPage({ name, code, plan }: ProgramLink, image: string): SentPage {
  const sender = firstName(name);
  const own = new Map<string, string>(plan.exercises.map((exercise) => [exercise.id, exercise.name]));
  const nameOf = (id: string): string => escaped(exerciseById(id)?.name ?? own.get(id) ?? "Your own lift");
  const days = plan.days
    .map((day) => {
      const lifts = day.prescriptions.map((slot) => `<li>${nameOf(slot.exercise_id)}<span>${dose(slot)}</span></li>`);
      return `<h2>${escaped(day.name)}</h2><ul class="card">${lifts.join("")}</ul>`;
    })
    .join("");
  return {
    title: `Train ${escaped(plan.name)} with ${escaped(sender)}`,
    description: lengthOf(plan),
    line: `${lengthOf(plan)}. Topset finds your weights.`,
    image,
    link: programLink(code),
    opens: `topset://p/${code}`,
    sender,
    more: days,
  };
}

/** For a link its sender stopped, or one that was cut short. */
const GONE = linkPage({
  title: "This program link has expired",
  text: "Ask your friend to send the program again from Topset.",
});

/** How long after a link is made its picture may still be on the way. */
const JUST_SENT_MS = 20_000;

export function programLinkRoutes(options: Pick<HttpOptions, "deps" | "installUrl">) {
  const { deps, installUrl } = options;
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
    const image = linkPicturePath(link.code, version) ?? PROGRAM_LINK_IMAGE_PATH;
    return sendPage(c, programLinkPage(link, image), installUrl);
  });
}
