// Whether a rematch turned the first one round, which is what its trophy is for.
import type { AthleteID } from "@topset/schema/ids.ts";
import type { ChallengeRow, ChallengeWorld } from "./friendChallengeLoad.ts";

/** Whether the member lost the challenge this one is a rematch of. */
export function lostTheFirst(world: ChallengeWorld, challenge: ChallengeRow, athleteId: AthleteID): boolean {
  return world.results.some(
    (r) => r.challengeId === challenge.rematchOf && r.athleteId === athleteId && r.outcome === "lost",
  );
}
