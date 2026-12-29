// A lifter's friend link and adding someone through theirs.
// Each lifter has one live link; making a new one retires the old. Accepting a
// link makes the friendship both ways at once, so neither side has a request
// to answer; asking a friend's friend is in friendRequests.ts.
import { randomBytes } from "node:crypto";
import { and, count, eq, isNull } from "drizzle-orm";
import { FRIENDS_MAX } from "@topset/schema/friends.ts";
import type { Friend, FriendInvite, FriendLink } from "@topset/schema/friends.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { friendLinks, friendships } from "../db/friends.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { isBlockedBetween } from "./friendBlocks.ts";
import { forgetAsks } from "./friendships.ts";
import { dropPictures } from "./linkPictures.ts";
import { APP_ORIGIN } from "./openLink.ts";
import { writeMeta } from "./rows.ts";

/** Crockford's base32 letters: no I, L, O or U to misread off a screen. */
const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

const newCode = (): string => Array.from(randomBytes(10), (byte) => ALPHABET[byte & 31]).join("");

/** A code as stored: upper case, with the letters people misread for digits read as those digits. */
export const normalCode = (code: string): string => code.toUpperCase().replaceAll(/[IL]/g, "1").replaceAll("O", "0");

const linkOf = (code: string): FriendLink => ({ code, url: `${APP_ORIGIN}/f/${code}` });

const noLink = (): Failure =>
  failure("not_found", {
    message: "This friend link isn't working any more.",
    fix: "Ask your friend to send their link again.",
  });

/**
 * Why a caller can't have friends yet, or null. A lifter signs in before
 * setup's first questions make their profile, and links and friendships
 * belong to a profile.
 */
export async function needsProfile(deps: Deps, caller: Caller): Promise<Failure | null> {
  const [row] = await deps.db.select({ id: athletes.id }).from(athletes).where(eq(athletes.id, caller.athleteId));
  return row === undefined
    ? failure("not_found", {
        message: "Your profile isn't on Topset yet.",
        fix: "Finish setting up the app, then try again.",
      })
    : null;
}

async function storeCode(deps: Deps, caller: Caller): Promise<FriendLink> {
  const code = newCode();
  const meta = writeMeta(caller, deps.now());
  await dropPictures(deps, caller, { links: friendLinks });
  await deps.db
    .insert(friendLinks)
    .values({ ...meta, code })
    .onConflictDoUpdate({ target: friendLinks.athleteId, set: { code, updatedAt: meta.updatedAt } });
  return linkOf(code);
}

/** The caller's link, made the first time they ask. */
export async function getFriendLink(deps: Deps, caller: Caller): Promise<FriendLink> {
  const [row] = await deps.db
    .select({ code: friendLinks.code })
    .from(friendLinks)
    .where(eq(friendLinks.athleteId, caller.athleteId));
  return row === undefined ? storeCode(deps, caller) : linkOf(row.code);
}

/** A new link for the caller; the old one stops working at once. */
export const replaceFriendLink = async (deps: Deps, caller: Caller): Promise<FriendLink> => storeCode(deps, caller);

async function ownerOf(deps: Deps, code: string): Promise<{ id: AthleteID; name: string } | null> {
  const [row] = await deps.db
    .select({ id: athletes.id, name: athletes.displayName })
    .from(friendLinks)
    .innerJoin(athletes, eq(athletes.id, friendLinks.athleteId))
    .where(and(eq(friendLinks.code, normalCode(code)), isNull(athletes.deletedAt)));
  return row ?? null;
}

async function friendSince(deps: Deps, caller: Caller, other: AthleteID): Promise<Date | null> {
  const [row] = await deps.db
    .select({ at: friendships.createdAt })
    .from(friendships)
    .where(and(eq(friendships.athleteId, caller.athleteId), eq(friendships.friendId, other)));
  return row?.at ?? null;
}

/**
 * The name on a live link, for the page and the Messages preview a
 * signed-out visitor sees: the owner sent the link to show it. null for no such
 * link.
 */
export async function friendLinkOwner(deps: Deps, code: string): Promise<string | null> {
  return (await ownerOf(deps, code))?.name ?? null;
}

/** Who a link belongs to, for "Add Sam as a friend?". A block hides the link, unannounced. */
export async function getFriendInvite(deps: Deps, caller: Caller, code: string): Promise<FriendInvite | Failure> {
  const owner = await ownerOf(deps, code);
  if (owner === null || (await isBlockedBetween(deps, caller, owner.id))) {
    return noLink();
  }
  const since = await friendSince(deps, caller, owner.id);
  return { athlete_id: owner.id, display_name: owner.name, already_friends: since !== null };
}

async function friendCount(deps: Deps, athleteId: AthleteID): Promise<number> {
  const [row] = await deps.db.select({ n: count() }).from(friendships).where(eq(friendships.athleteId, athleteId));
  return row?.n ?? 0;
}

async function refusal(deps: Deps, caller: Caller, owner: AthleteID): Promise<Failure | null> {
  if (owner === caller.athleteId) {
    return failure("not_allowed", { message: "That's your own friend link.", fix: "Send it to a friend instead." });
  }
  const unready = await needsProfile(deps, caller);
  if (unready !== null) {
    return unready;
  }
  const [mine, theirs] = await Promise.all([friendCount(deps, caller.athleteId), friendCount(deps, owner)]);
  if (mine >= FRIENDS_MAX || theirs >= FRIENDS_MAX) {
    return failure("not_allowed", {
      message: `A lifter can have ${FRIENDS_MAX} friends at most.`,
      fix: "Remove a friend you no longer train with, then open the link again.",
    });
  }
  return null;
}

/**
 * Makes the owner of a link the caller opened their friend, both ways; one they already have stays as it is.
 * `asked` is for someone who asked the caller instead, and is told the caller said yes.
 */
export async function befriend(
  deps: Deps,
  caller: Caller,
  owner: { readonly id: AthleteID; readonly name: string; readonly asked?: boolean },
): Promise<Friend | Failure> {
  const known = await friendSince(deps, caller, owner.id);
  if (known === null) {
    const refused = await refusal(deps, caller, owner.id);
    if (refused !== null) {
      return refused;
    }
    const meta = writeMeta(caller, deps.now());
    const news = owner.asked === true ? { saidYes: true } : { joinedYou: true };
    await deps.db.transaction(async (tx) => {
      await tx
        .insert(friendships)
        .values([
          { ...meta, friendId: owner.id },
          { ...meta, athleteId: owner.id, friendId: caller.athleteId, ...news },
        ])
        .onConflictDoNothing();
      await forgetAsks(tx, caller.athleteId, owner.id);
    });
  }
  const since = known ?? (await friendSince(deps, caller, owner.id));
  return {
    athlete_id: owner.id,
    display_name: owner.name,
    me: false,
    friends_since: since?.toISOString() ?? null,
    joined_you: false,
    said_yes: false,
    week: null,
    days: [],
    best_days: [],
    lifts: [],
    usual_week_m: null,
  };
}

/** Adds the link's owner as a friend, both ways. Opening the same link again answers the same friend. */
export async function acceptFriendInvite(deps: Deps, caller: Caller, code: string): Promise<Friend | Failure> {
  const owner = await ownerOf(deps, code);
  if (owner === null || (await isBlockedBetween(deps, caller, owner.id))) {
    return noLink();
  }
  return befriend(deps, caller, owner);
}
