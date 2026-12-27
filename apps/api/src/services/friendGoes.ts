// A go a lifter enters themselves, on trust: push-ups added, a hang or a deck
// timed, and taking one back. The phone says when it was done, so a go sent
// twice counts once and one made with no signal still counts from when it was.
import type { ChallengePlay } from "@topset/schema/challengeGames.ts";
import type { Challenge } from "@topset/schema/challenges.ts";
import { and, eq, inArray } from "drizzle-orm";
import { challengePlays } from "../db/challengePlays.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { todayOf } from "./friendChallengeRunning.ts";
import { writeMeta } from "./rows.ts";

type Go = Extract<ChallengePlay, { at: string }>;
type NewGo = Exclude<Go, { kind: "undo" }>;

const GO_KINDS = ["add", "hang", "deck"] as const;
/** The challenge each go is made in. */
const PLAYED_IN: Readonly<Record<NewGo["kind"], Challenge["kind"]>> = { add: "push_ups", hang: "hang", deck: "deck" };
/** How far ahead of ours a phone's clock can be. */
const AHEAD_MS = 5 * 60_000;

export const isGo = (play: ChallengePlay): play is Go => "at" in play;

const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });

/** Why a go doesn't count, or null. */
async function goProblem(deps: Deps, caller: Caller, asked: { challenge: Challenge; go: NewGo }) {
  const { challenge, go } = asked;
  const at = new Date(go.at);
  if (PLAYED_IN[go.kind] !== challenge.kind) {
    return refused("That isn't how this challenge is played.", "Pull to refresh your challenges.");
  }
  if (at.getTime() > deps.now().getTime() + AHEAD_MS) {
    return refused("That go is in the future.", "Set your phone's date and time to automatic.");
  }
  const day = await todayOf({ ...deps, now: () => at }, caller);
  if (day < challenge.starts_on || day > challenge.ends_on) {
    return refused("That go is outside the challenge's days.", "Pull to refresh your challenges.");
  }
  return challenge.first !== null && at > new Date(challenge.first.at)
    ? refused("Someone got there first.", "Pull to refresh your challenges.")
    : null;
}

/** Saves a go or takes one back, or says why it can't. */
export async function playGo(
  deps: Deps,
  caller: Caller,
  asked: { readonly challenge: Challenge; readonly go: Go },
): Promise<Failure | null> {
  const { challenge, go } = asked;
  const playedAt = new Date(go.at);
  if (go.kind === "undo") {
    await deps.db
      .delete(challengePlays)
      .where(
        and(
          eq(challengePlays.athleteId, caller.athleteId),
          eq(challengePlays.challengeId, challenge.id),
          eq(challengePlays.playedAt, playedAt),
          inArray(challengePlays.kind, [...GO_KINDS]),
        ),
      );
    return null;
  }
  const problem = await goProblem(deps, caller, { challenge, go });
  if (problem !== null) {
    return problem;
  }
  await deps.db
    .insert(challengePlays)
    .values({
      ...writeMeta(caller, deps.now()),
      challengeId: challenge.id,
      playedAt,
      kind: go.kind,
      amount: go.kind === "add" ? go.reps : go.seconds,
    })
    .onConflictDoNothing();
  return null;
}
