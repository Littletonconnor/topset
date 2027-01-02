// Finding people to be friends with: a friend's friends, everyone by name in
// Find people, and who asked. A name, and a photo only through a friend; never training.
import { z } from "zod";
import { PhotoVersion } from "./friendPhotos.ts";
import { AthleteID } from "./ids.ts";
import { Instant } from "./primitives.ts";

/** Someone in a friend's list of friends: a name and a photo, never their training. */
export const FriendOfFriend = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  /** `asked` once the reader asked to add them, whatever they answered. */
  standing: z.enum(["me", "friend", "asked", "stranger"]),
  /** The version of the photo they show, for the app to read; null when they show none. */
  photo: PhotoVersion.nullable(),
  /** The reader's other friends who know them too, A to Z. */
  mutual: z.array(z.string()),
});

/** Someone who asked to be the reader's friend, waiting for an answer. */
export const FriendAsk = z.object({
  athlete_id: AthleteID,
  display_name: z.string(),
  asked_at: Instant,
  /** The friends they share, A to Z. */
  mutual: z.array(z.string()),
  /** They found the reader in Find people. */
  from_list: z.boolean().default(false),
});

/** One name in Find people: no photo, and nothing about them but the name. */
export const ListedLifter = z.object({
  athlete_id: AthleteID,
  /** First name and last initial: "Sam R.". */
  name: z.string(),
  /** `asked` once the reader asked to add them, whatever they answered. */
  standing: z.enum(["friend", "asked", "stranger"]),
  /** The reader's friends who know them too, A to Z, only where two names in the list read the same. */
  also: z.array(z.string()),
});

/** How many lifters use Topset, and those who can be asked to be friends. */
export const FindPeople = z.object({
  /** Every lifter with an account, the reader included. */
  lifters: z.number().int().nonnegative(),
  /** A to Z, without the reader. */
  people: z.array(ListedLifter),
  /** Lifters whose own app hasn't told them yet that their name will be listed. */
  to_come: z.number().int().nonnegative(),
});

export type ListedLifter = z.infer<typeof ListedLifter>;
export type FriendOfFriend = z.infer<typeof FriendOfFriend>;
export type FriendAsk = z.infer<typeof FriendAsk>;
export type FindPeople = z.infer<typeof FindPeople>;
