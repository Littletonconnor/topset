// Who sent a workout link, and asking them to be friends. A workout can be
// posted where anyone finds it, so its link never makes a friend: the sender
// answers the request in the app. Only their first name shows before a yes, as
// on the link's page.
import type { WorkoutSender } from "@topset/schema/workoutSender.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { firstName } from "./firstName.ts";
import { isBlockedBetween } from "./friendBlocks.ts";
import { needsProfile } from "./friendLinks.ts";
import { alreadyAsked, askLifter } from "./friendRequests.ts";
import { areFriends } from "./friendships.ts";
import { openWorkoutLink } from "./workoutLinks.ts";
import type { WorkoutLink } from "./workoutLinks.ts";

const noWorkout = (): Failure =>
  failure("not_found", {
    message: "This workout link isn't working any more.",
    fix: "Ask your friend to send it again.",
  });

/** The link, unless it stopped or a block hides it, unannounced. */
async function openFor(deps: Deps, caller: Caller, code: string): Promise<WorkoutLink | null> {
  const link = await openWorkoutLink(deps, code);
  return link === null || (await isBlockedBetween(deps, caller, link.senderId)) ? null : link;
}

async function standingOf(deps: Deps, caller: Caller, { senderId }: WorkoutLink): Promise<WorkoutSender["standing"]> {
  if (senderId === caller.athleteId) {
    return "me";
  }
  if (await areFriends(deps, caller, senderId)) {
    return "friend";
  }
  return (await alreadyAsked(deps, caller, senderId)) ? "asked" : "stranger";
}

/** Who sent a workout, for "Ask Sam to be friends?". */
export async function getWorkoutSender(deps: Deps, caller: Caller, code: string): Promise<WorkoutSender | Failure> {
  const link = await openFor(deps, caller, code);
  return link === null
    ? noWorkout()
    : { first_name: firstName(link.sender), standing: await standingOf(deps, caller, link) };
}

/** Asks a workout's sender to be friends. Nothing is shared until they say yes. */
export async function askWorkoutSender(deps: Deps, caller: Caller, code: string): Promise<Failure | null> {
  const unready = await needsProfile(deps, caller);
  if (unready !== null) {
    return unready;
  }
  const link = await openFor(deps, caller, code);
  if (link === null) {
    return noWorkout();
  }
  return link.senderId === caller.athleteId
    ? failure("not_allowed", { message: "This is your own workout.", fix: "Send the link to a friend." })
    : askLifter(deps, caller, { other: link.senderId, find: () => "link" });
}
