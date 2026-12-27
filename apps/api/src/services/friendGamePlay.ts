// A play in a game: throwing the ball on, calling a set in Match me and
// answering one, or a go of the lifter's own (friendGoes.ts). Each is checked against where the game stands now, and
// sending the same one again changes nothing.
import type { Challenge, ChallengeMember } from "@topset/schema/challenges.ts";
import type { ChallengePlay, MatchNow } from "@topset/schema/challengeGames.ts";
import type { ChallengeID } from "@topset/schema/ids.ts";
import { eq } from "drizzle-orm";
import { challengePlays } from "../db/challengePlays.ts";
import { challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { getChallenges } from "./friendChallengeReads.ts";
import { isGo, playGo } from "./friendGoes.ts";
import { writeMeta } from "./rows.ts";

type NewPlay = Partial<typeof challengePlays.$inferInsert>;

const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });
const notYourTurn = () => refused("It isn't your turn any more.", "Pull to refresh your challenges.");
const isFailure = (play: NewPlay | Failure | null): play is Failure => play !== null && "error" in play;

/** The throw to save, null when it was already made, or why not. */
function throwOf(challenge: Challenge, caller: Caller, to: string): NewPlay | Failure | null {
  const { ball } = challenge;
  if (ball === null) {
    return notYourTurn();
  }
  if (ball.holder_id !== caller.athleteId) {
    return ball.holder_id === to && ball.from_id === caller.athleteId ? null : notYourTurn();
  }
  if (!ball.can_throw) {
    return refused("Train first, then throw it.", "Finish a workout, or 20 minutes of cardio.");
  }
  const toId = ball.to_ids.find((id) => id === to);
  return toId === undefined ? refused("They can't catch it.", "Pick someone else in the challenge.") : { toId };
}

type Turn = Extract<ChallengePlay, { round: number }>;

function callOf(match: MatchNow, me: ChallengeMember, play: Extract<Turn, { kind: "call" }>): NewPlay | Failure | null {
  if (match.caller_id !== me.athlete_id) {
    return notYourTurn();
  }
  if (match.move !== null) {
    return null;
  }
  const best = me.bests?.find((each) => each.move === play.move)?.best ?? play.amount;
  return { move: play.move, amount: play.amount, share: Math.min(1, play.amount / best) };
}

function answerOf(match: MatchNow, me: ChallengeMember, kind: "match" | "letter"): NewPlay | Failure | null {
  if (me.answer !== null) {
    return null;
  }
  if (me.target === null) {
    return notYourTurn();
  }
  // A match counts as something they have done, so it can become their best.
  return kind === "match" ? { move: match.move, amount: me.target } : {};
}

/** The call or answer to save, null when it was already made, or why not. */
function turnOf({ match, members }: Challenge, play: Turn): NewPlay | Failure | null {
  const me = members.find((m) => m.me);
  // An answer can settle the round, so sending it again finds the next one.
  if (match?.round === play.round + 1) {
    return null;
  }
  if (match?.round !== play.round || me === undefined) {
    return notYourTurn();
  }
  return play.kind === "call" ? callOf(match, me, play) : answerOf(match, me, play.kind);
}

/** Makes a play in a transaction that holds the game, or says why it can't be made. */
async function playHeld(
  deps: Deps,
  caller: Caller,
  { id, play }: { readonly id: ChallengeID; readonly play: ChallengePlay },
): Promise<Failure | null> {
  const { running } = await getChallenges(deps, caller);
  const challenge = running.find((each) => each.id === id);
  if (challenge === undefined) {
    return failure("not_found", { message: "You're not in this challenge.", fix: "Pull to refresh your challenges." });
  }
  if (isGo(play)) {
    return playGo(deps, caller, { challenge, go: play });
  }
  const made = play.kind === "throw" ? throwOf(challenge, caller, play.to) : turnOf(challenge, play);
  if (made === null || isFailure(made)) {
    return made;
  }
  await deps.db.insert(challengePlays).values({
    ...writeMeta(caller, deps.now()),
    challengeId: id,
    playedAt: deps.now(),
    kind: play.kind,
    ...made,
  });
  return null;
}

/**
 * Makes a play, or says why it can't be made. One play at a time in a game, so
 * a second tap finds the turn already taken instead of taking it twice.
 */
export async function playChallenge(
  deps: Deps,
  caller: Caller,
  play: { readonly id: ChallengeID; readonly play: ChallengePlay },
): Promise<Failure | null> {
  return deps.db.transaction(async (tx) => {
    await tx.select({ id: challenges.id }).from(challenges).where(eq(challenges.id, play.id)).for("update");
    return playHeld({ ...deps, db: tx }, caller, play);
  });
}
