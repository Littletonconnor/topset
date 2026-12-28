// Profile photos between friends: the lifter's own goes up while
// they show it to friends, and friends' come down. A photo's version is made
// from its bytes, so the phone asks for one again only when it changed.
// Nothing here reaches MCP.
import { z } from "zod";
import { AthleteID } from "./ids.ts";

/** The largest photo stored, in bytes. The app sends a 320-pixel square, well under it. */
export const PHOTO_MAX_BYTES = 200_000;

/** The first 16 hex digits of the JPEG's SHA-256. */
export const PhotoVersion = z.string().regex(/^[0-9a-f]{16}$/, "Expected a photo version");

/** Four base64 characters carry three bytes. */
export const PhotoSpec = z.object({ jpeg_base64: z.base64().max(Math.ceil(PHOTO_MAX_BYTES / 3) * 4) });

export const FriendPhoto = z.object({ version: PhotoVersion, jpeg_base64: z.base64() });

export const FriendPhotoVersion = z.object({ athlete_id: AthleteID, version: PhotoVersion });

export const FriendPhotos = z.object({
  /** The lifter's own photo, as their friends see it; null when they show none. */
  mine: FriendPhotoVersion.nullable(),
  /** Each friend who shows one, and each person asking to be a friend. */
  friends: z.array(FriendPhotoVersion),
});

export type PhotoSpec = z.infer<typeof PhotoSpec>;
export type FriendPhoto = z.infer<typeof FriendPhoto>;
export type FriendPhotos = z.infer<typeof FriendPhotos>;
