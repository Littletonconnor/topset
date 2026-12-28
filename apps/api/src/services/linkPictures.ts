// The picture Messages shows for a link. The phone draws it with the app's own
// illustrations and sends it once per link; a link without one, from an older
// app, shows Topset's own picture instead.
import { and, eq, inArray } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { PhotoSpec } from "@topset/schema/friendPhotos.ts";
import { friendLinks } from "../db/friends.ts";
import { programLinks } from "../db/programPeople.ts";
import { linkPictures } from "../db/sharedLinks.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { readJpeg } from "./jpeg.ts";
import type { Jpeg } from "./jpeg.ts";
import { writeMeta } from "./rows.ts";

/** Keeps the caller's picture for a code, in place of any before it. The caller must own the code. */
export async function storePicture(deps: Deps, caller: Caller, link: { code: string; picture: Jpeg }): Promise<void> {
  const { code, picture } = link;
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(linkPictures)
    .values({ ...meta, code, ...picture })
    .onConflictDoUpdate({
      target: [linkPictures.athleteId, linkPictures.code],
      set: { ...picture, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
}

/** Whether the caller's friend link, or a program they sent, has this code. */
async function ownsLink(deps: Deps, caller: Caller, code: string): Promise<boolean> {
  const mine = await Promise.all(
    [friendLinks, programLinks].map(async (links) =>
      deps.db
        .select({ code: links.code })
        .from(links)
        .where(and(eq(links.athleteId, caller.athleteId), eq(links.code, code))),
    ),
  );
  return mine.some((rows) => rows.length > 0);
}

/** Sets the picture of the caller's friend link, or of a program they sent. */
export async function putLinkPicture(
  deps: Deps,
  caller: Caller,
  link: { code: string; spec: PhotoSpec },
): Promise<Failure | null> {
  const picture = readJpeg(link.spec);
  if (isFailure(picture)) {
    return picture;
  }
  if (!(await ownsLink(deps, caller, link.code))) {
    return failure("not_found", { message: "This link isn't working any more.", fix: "Make a new link." });
  }
  await storePicture(deps, caller, { code: link.code, picture });
  return null;
}

/** Deletes the pictures of the caller's links in one table, before those links stop working. */
export async function dropPictures(
  deps: Deps,
  caller: Caller,
  { links, which }: { links: typeof friendLinks | typeof programLinks; which?: SQL },
): Promise<void> {
  const codes = deps.db
    .select({ code: links.code })
    .from(links)
    .where(and(eq(links.athleteId, caller.athleteId), which));
  await deps.db
    .delete(linkPictures)
    .where(and(eq(linkPictures.athleteId, caller.athleteId), inArray(linkPictures.code, codes)));
}

/** The version of a link's picture, or null while it has none. */
export async function pictureVersion(deps: Deps, code: string): Promise<string | null> {
  const [row] = await deps.db
    .select({ version: linkPictures.version })
    .from(linkPictures)
    .where(eq(linkPictures.code, code));
  return row?.version ?? null;
}

/** A link's picture, for anyone who has the link: it was sent to be seen. */
export async function linkPicture(deps: Deps, code: string): Promise<Buffer | null> {
  const [row] = await deps.db.select({ jpeg: linkPictures.jpeg }).from(linkPictures).where(eq(linkPictures.code, code));
  return row?.jpeg ?? null;
}
