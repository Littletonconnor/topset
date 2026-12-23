// Profile photos between friends (RFC 0030). A row here is the lifter's yes:
// the app sends a photo only while they show it to friends, and taking it back
// deletes it. Only friends read it, so removing or blocking hides it at once.
import { createHash } from "node:crypto";
import { eq, inArray } from "drizzle-orm";
import { PHOTO_MAX_BYTES } from "@topset/schema/friendPhotos.ts";
import type { FriendPhoto, FriendPhotos, PhotoSpec } from "@topset/schema/friendPhotos.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { profilePhotos } from "../db/profilePhotos.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { areFriends, friendIdsOf } from "./friendships.ts";
import { writeMeta } from "./rows.ts";

/** How every JPEG file starts: the bytes FF D8 FF. */
const JPEG_START = Buffer.from("/9j/", "base64");

const versionOf = (jpeg: Buffer): string => createHash("sha256").update(jpeg).digest("hex").slice(0, 16);

/** Stores the caller's photo for their friends, in place of any before it. */
export async function putPhoto(deps: Deps, caller: Caller, spec: PhotoSpec): Promise<Failure | null> {
  const jpeg = Buffer.from(spec.jpeg_base64, "base64");
  if (jpeg.length > PHOTO_MAX_BYTES || !jpeg.subarray(0, JPEG_START.length).equals(JPEG_START)) {
    return failure("invalid_input", {
      message: "That isn't a photo Topset can show.",
      fix: "Send a JPEG of at most 200 KB.",
    });
  }
  const meta = writeMeta(caller, deps.now());
  const photo = { jpeg, version: versionOf(jpeg) };
  await deps.db
    .insert(profilePhotos)
    .values({ ...meta, ...photo })
    .onConflictDoUpdate({
      target: profilePhotos.athleteId,
      set: { ...photo, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
  return null;
}

/** Deletes the caller's photo from the server; friends see their initial again. */
export async function deletePhoto(deps: Deps, caller: Caller): Promise<void> {
  await deps.db.delete(profilePhotos).where(eq(profilePhotos.athleteId, caller.athleteId));
}

/** The version of the caller's photo and of each friend's who shows one. */
export async function photoVersions(deps: Deps, caller: Caller): Promise<FriendPhotos> {
  const friends = await friendIdsOf(deps, caller);
  const rows = await deps.db
    .select({ athlete_id: profilePhotos.athleteId, version: profilePhotos.version })
    .from(profilePhotos)
    .where(inArray(profilePhotos.athleteId, [caller.athleteId, ...friends]));
  return {
    mine: rows.find((row) => row.athlete_id === caller.athleteId) ?? null,
    friends: rows.filter((row) => row.athlete_id !== caller.athleteId),
  };
}

/** A friend's photo, or the caller's own. A stranger's answers as if there were none. */
export async function friendPhoto(deps: Deps, caller: Caller, of: AthleteID): Promise<FriendPhoto | Failure> {
  const allowed = of === caller.athleteId || (await areFriends(deps, caller, of));
  const [row] = allowed
    ? await deps.db
        .select({ version: profilePhotos.version, jpeg: profilePhotos.jpeg })
        .from(profilePhotos)
        .where(eq(profilePhotos.athleteId, of))
    : [];
  return row === undefined
    ? failure("not_found", { message: "There is no photo to show.", fix: "Show their initial instead." })
    : { version: row.version, jpeg_base64: row.jpeg.toString("base64") };
}
