// Find people: how many lifters use Topset and, by first name and last initial,
// everyone the caller can ask to be friends. Nobody is named before their own
// app has told them, or once they switch it off, and nothing but the name leaves
// here. An account named into the "test" group is nobody: it is never counted.
import { and, arrayContains, eq, isNotNull, isNull, notInArray } from "drizzle-orm";
import type { FindPeople, ListedLifter } from "@topset/schema/findPeople.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { friendRequests, friendSharing, friendships } from "../db/friends.ts";
import { namedPeople } from "../db/people.ts";
import { isUnnamed } from "./athletes.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { featuresOf } from "./features.ts";
import { shortName } from "./firstName.ts";
import { isBlockedBetween, keptApartFrom } from "./friendBlocks.ts";
import { mutualFriends } from "./friendsOfFriends.ts";

const TEST_GROUP = "test";

const isOn = async (deps: Deps, caller: Caller): Promise<boolean> =>
  (await featuresOf(deps, caller)).includes("find_people");

/** A name of their own to list. One typed as an email address is never shown. */
const hasName = (name: string): boolean => !isUnnamed({ display_name: name }) && !name.includes("@");

/** The lifters behind Topset's own test accounts. */
const testLifters = (deps: Deps) =>
  deps.db
    .select({ id: namedPeople.lifterId })
    .from(namedPeople)
    .where(and(isNotNull(namedPeople.lifterId), arrayContains(namedPeople.groups, [TEST_GROUP])));

/** Everyone with an account but the test ones, with where the caller stands with each. */
async function everyone(deps: Deps, caller: Caller) {
  const me = caller.athleteId;
  return deps.db
    .select({
      id: athletes.id,
      name: athletes.displayName,
      listed: friendSharing.listed,
      showsFriends: friendSharing.friendsOfFriends,
      friend: friendships.friendId,
      asked: friendRequests.askedId,
    })
    .from(athletes)
    .leftJoin(friendSharing, eq(friendSharing.athleteId, athletes.id))
    .leftJoin(friendships, and(eq(friendships.athleteId, me), eq(friendships.friendId, athletes.id)))
    .leftJoin(friendRequests, and(eq(friendRequests.athleteId, me), eq(friendRequests.askedId, athletes.id)))
    .where(and(isNull(athletes.deletedAt), notInArray(athletes.id, testLifters(deps))));
}

type Row = Awaited<ReturnType<typeof everyone>>[number];

function standingOf(row: Row): ListedLifter["standing"] {
  if (row.friend !== null) {
    return "friend";
  }
  return row.asked === null ? "stranger" : "asked";
}

/** The names more than one row shows. */
function sharedNames(rows: readonly Row[]): Set<string> {
  const seen = new Set<string>();
  const shared = new Set<string>();
  for (const name of rows.map((row) => shortName(row.name))) {
    (seen.has(name) ? shared : seen).add(name);
  }
  return shared;
}

/** The count and the list, for a lifter who has Find people. */
export async function findPeople(deps: Deps, caller: Caller): Promise<FindPeople | Failure> {
  if (!(await isOn(deps, caller))) {
    return failure("not_found", {
      message: "Find people isn't on for you yet.",
      fix: "Send a friend your link to add them.",
    });
  }
  const [rows, apart] = await Promise.all([everyone(deps, caller), keptApartFrom(deps, caller)]);
  const others = rows.filter((row) => row.id !== caller.athleteId && !apart.has(row.id) && hasName(row.name));
  const listed = others.filter((row) => row.listed === true);
  const shared = sharedNames(listed);
  // Who knows whom is theirs to keep: only for someone friends of friends can find already.
  const alike = listed.filter((row) => row.showsFriends === true && shared.has(shortName(row.name)));
  const mutual = await mutualFriends(deps, caller, { of: alike.map((row) => row.id) });
  const people = listed
    .map((row) => ({
      athlete_id: row.id,
      name: shortName(row.name),
      standing: standingOf(row),
      also: mutual.get(row.id) ?? [],
    }))
    .toSorted((a, b) => a.name.localeCompare(b.name) || a.athlete_id.localeCompare(b.athlete_id));
  return { lifters: rows.length, people, to_come: others.filter((row) => row.listed === null).length };
}

/** Whether the caller can see this lifter in Find people. */
export async function isListedFor(deps: Deps, caller: Caller, other: AthleteID): Promise<boolean> {
  if (other === caller.athleteId || !(await isOn(deps, caller))) {
    return false;
  }
  const [[row], blocked] = await Promise.all([
    deps.db
      .select({ name: athletes.displayName })
      .from(athletes)
      .innerJoin(friendSharing, and(eq(friendSharing.athleteId, athletes.id), eq(friendSharing.listed, true)))
      .where(and(eq(athletes.id, other), isNull(athletes.deletedAt), notInArray(athletes.id, testLifters(deps)))),
    isBlockedBetween(deps, caller, other),
  ]);
  return row !== undefined && hasName(row.name) && !blocked;
}
