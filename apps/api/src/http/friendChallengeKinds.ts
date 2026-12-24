// What a challenge answer leaves out for an older app. One from before cardio
// minutes reads a list whole or not at all, so a kind or trophy it doesn't know
// would empty its Friends screen; one from before challenges with several
// friends would show only the first of them. An app that knows them says so in a header.
import type { Context } from "hono";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { Challenges } from "@topset/schema/challenges.ts";
import type { HttpEnv } from "./context.ts";

export const KNOWS_HEADER = "X-Topset-Knows";

const knows = (c: Context<HttpEnv>, what: "minutes" | "several"): boolean =>
  (c.req.header(KNOWS_HEADER) ?? "").split(",").some((name) => name.trim() === what);

export const knownTrophies = (c: Context<HttpEnv>, trophies: readonly TrophyCount[]): TrophyCount[] =>
  knows(c, "minutes") ? [...trophies] : trophies.filter((trophy) => trophy.kind !== "cardio_won");

export function knownChallenges(c: Context<HttpEnv>, all: Challenges): Challenges {
  const [minutes, several] = [knows(c, "minutes"), knows(c, "several")];
  const known = (challenge: { kind: string; several: boolean }) =>
    (minutes || challenge.kind !== "minutes") && (several || !challenge.several);
  return {
    invites: all.invites.filter(known),
    running: all.running.filter(known),
    past: all.past.filter(known),
    trophies: knownTrophies(c, all.trophies),
  };
}
