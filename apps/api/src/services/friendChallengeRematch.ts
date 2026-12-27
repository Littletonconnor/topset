// A rematch repeats a finished challenge: the same kind, the same people and,
// in a duel or most reps, the same lift. Winning one against the person
// who won the first earns "Rematch won", so a start naming any other challenge
// as its first is refused.
import { and, eq } from "drizzle-orm";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { challengeResults } from "../db/challengeResults.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { optionsOf } from "./friendChallengeOptions.ts";

const notARematch = (): Failure =>
  failure("invalid_input", {
    message: "A rematch repeats a finished challenge with the same people.",
    fix: "Leave rematch_of empty, or name a finished challenge you were in with these friends.",
  });

/** Null when the spec names no first challenge, or names one it truly repeats. */
export async function rematchProblem(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  if (spec.rematch_of === null) {
    return null;
  }
  const first = spec.rematch_of;
  const [original, results, members] = await Promise.all([
    deps.db.select().from(challenges).where(eq(challenges.id, first)).limit(1),
    deps.db
      .select({ id: challengeResults.challengeId })
      .from(challengeResults)
      .where(and(eq(challengeResults.athleteId, caller.athleteId), eq(challengeResults.challengeId, first)))
      .limit(1),
    deps.db
      .select({ athleteId: challengeMembers.athleteId })
      .from(challengeMembers)
      .where(and(eq(challengeMembers.challengeId, first), eq(challengeMembers.state, "joined"))),
  ]);
  const [row] = original;
  const people = new Set(members.map((member) => member.athleteId));
  const same =
    row !== undefined &&
    results.length > 0 &&
    row.kind === spec.kind &&
    row.exerciseId === optionsOf(spec).exerciseId &&
    people.size === spec.friend_ids.length + 1 &&
    people.has(caller.athleteId) &&
    spec.friend_ids.every((id) => people.has(id));
  return same ? null : notARematch();
}
