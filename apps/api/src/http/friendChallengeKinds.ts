// What a challenge answer leaves out for an app from before cardio minutes. It
// reads a list whole or not at all, so one kind or trophy it doesn't know would
// empty its Friends screen. An app that knows them says so in a header.
import type { Context } from "hono";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { Challenges } from "@topset/schema/challenges.ts";
import type { HttpEnv } from "./context.ts";

export const KNOWS_HEADER = "X-Topset-Knows";

const knowsMinutes = (c: Context<HttpEnv>): boolean =>
  (c.req.header(KNOWS_HEADER) ?? "").split(",").some((name) => name.trim() === "minutes");

export const knownTrophies = (c: Context<HttpEnv>, trophies: readonly TrophyCount[]): TrophyCount[] =>
  knowsMinutes(c) ? [...trophies] : trophies.filter((trophy) => trophy.kind !== "cardio_won");

export function knownChallenges(c: Context<HttpEnv>, all: Challenges): Challenges {
  if (knowsMinutes(c)) {
    return all;
  }
  return {
    invites: all.invites.filter((challenge) => challenge.kind !== "minutes"),
    running: all.running.filter((challenge) => challenge.kind !== "minutes"),
    past: all.past.filter((result) => result.kind !== "minutes"),
    trophies: knownTrophies(c, all.trophies),
  };
}
