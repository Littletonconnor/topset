// What a challenge answer leaves out for an older app. One from before cardio
// minutes reads a list whole or not at all, so a kind or trophy it doesn't know
// would empty its Friends screen; one from before challenges with several
// friends would show only the first of them, and one from before the games knows neither them nor their trophies. An app that knows them says so in a header.
import type { Context } from "hono";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { Challenges } from "@topset/schema/challenges.ts";
import { isGame } from "../services/friendGames.ts";
import type { HttpEnv } from "./context.ts";

export const KNOWS_HEADER = "X-Topset-Knows";

const knows = (c: Context<HttpEnv>, what: "minutes" | "several" | "games"): boolean =>
  (c.req.header(KNOWS_HEADER) ?? "").split(",").some((name) => name.trim() === what);

const GAME_TROPHIES: ReadonlySet<string> = new Set([
  "ball_won",
  "bingo_won",
  "sun_kept",
  "relay_finished",
  "match_won",
]);

export function knownTrophies(c: Context<HttpEnv>, trophies: readonly TrophyCount[]): TrophyCount[] {
  const [minutes, games] = [knows(c, "minutes"), knows(c, "games")];
  return trophies.filter(({ kind }) => (minutes || kind !== "cardio_won") && (games || !GAME_TROPHIES.has(kind)));
}

export function knownChallenges(c: Context<HttpEnv>, all: Challenges): Challenges {
  const [minutes, several, games] = [knows(c, "minutes"), knows(c, "several"), knows(c, "games")];
  const known = (challenge: { kind: string; several: boolean }) =>
    (minutes || challenge.kind !== "minutes") && (several || !challenge.several) && (games || !isGame(challenge.kind));
  return {
    invites: all.invites.filter(known),
    running: all.running.filter(known),
    past: all.past.filter(known),
    trophies: knownTrophies(c, all.trophies),
  };
}
