// Profile photos between friends. A row here is the lifter's yes:
// the app sends a photo only while they show it to friends, and taking it back
// deletes it. Friends read it, people in a friend's list of friends while the lifter lets them, and
// someone the lifter asked to be friends, so removing or blocking hides it at once.
import { eq, inArray } from "drizzle-orm";
import type { FriendPhoto, FriendPhotos, PhotoSpec } from "@topset/schema/friendPhotos.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { profilePhotos } from "../db/profilePhotos.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { areFriends, friendIdsOf } from "./friendships.ts";
import { askerIds } from "./friendRequests.ts";
import { isFriendOfFriend } from "./friendsOfFriends.ts";
import { readJpeg } from "./jpeg.ts";
import { writeMeta } from "./rows.ts";

/** Stores the caller's photo for their friends, in place of any before it. */
export async function putPhoto(deps: Deps, caller: Caller, spec: PhotoSpec): Promise<Failure | null> {
  const photo = readJpeg(spec);
  if (isFailure(photo)) {
    return photo;
  }
  const meta = writeMeta(caller, deps.now());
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

/** The version of the caller's photo and of each one shown by a friend or someone asking to be one. */
export async function photoVersions(deps: Deps, caller: Caller): Promise<FriendPhotos> {
  const [friends, asking] = await Promise.all([friendIdsOf(deps, caller), askerIds(deps, caller)]);
  const rows = await deps.db
    .select({ athlete_id: profilePhotos.athleteId, version: profilePhotos.version })
    .from(profilePhotos)
    .where(inArray(profilePhotos.athleteId, [caller.athleteId, ...friends, ...asking]));
  return {
    mine: rows.find((row) => row.athlete_id === caller.athleteId) ?? null,
    friends: rows.filter((row) => row.athlete_id !== caller.athleteId),
  };
}

/** Whether the caller may see another lifter's name and photo: a friend, someone asking, or in a friend's list. */
async function maySee(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  if (await areFriends(deps, caller, other)) {
    return true;
  }
  const [asking, found] = await Promise.all([askerIds(deps, caller), isFriendOfFriend(deps, caller, other)]);
  return found || asking.includes(other);
}

/** The photo of someone the caller may see, or the caller's own. A stranger's answers as if there were none. */
export async function friendPhoto(deps: Deps, caller: Caller, of: AthleteID): Promise<FriendPhoto | Failure> {
  const allowed = of === caller.athleteId || (await maySee(deps, caller, of));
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
