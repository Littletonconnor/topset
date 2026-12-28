// What a challenge answer leaves out for an older app. One from before cardio
// minutes reads a list whole or not at all, so a kind or trophy it doesn't know
// would empty its Friends screen; one from before challenges with several
// friends would show only the first of them, and one from before the games, or before the feats such as
// first to 100 push-ups, knows neither them nor their trophies. One from before challenges that start
// themselves doesn't know the two cups only those give. An app that knows them says so in a header.
import type { Context } from "hono";
import type { TrophyCount } from "@topset/schema/challengeParts.ts";
import type { Challenges } from "@topset/schema/challenges.ts";
import { isGame } from "../services/friendGames.ts";
import type { HttpEnv } from "./context.ts";

export const KNOWS_HEADER = "X-Topset-Knows";

const knows = (c: Context<HttpEnv>, what: "minutes" | "several" | "games" | "feats" | "automatic"): boolean =>
  (c.req.header(KNOWS_HEADER) ?? "").split(",").some((name) => name.trim() === what);

const GAME_TROPHIES: ReadonlySet<string> = new Set([
  "ball_won",
  "bingo_won",
  "sun_kept",
  "relay_finished",
  "match_won",
]);

/** Challenges named after the feat that wins them. */
const FEATS: ReadonlySet<string> = new Set(["push_ups", "most_reps", "deck", "hang", "fastest_mile", "first_miles"]);

/** Cups only a challenge that starts itself gives. */
const AUTOMATIC_TROPHIES: ReadonlySet<string> = new Set(["plan_won", "bests_won"]);

function knownKind(c: Context<HttpEnv>): (kind: string) => boolean {
  const [minutes, games, feats] = [knows(c, "minutes"), knows(c, "games"), knows(c, "feats")];
  return (kind) => {
    if (FEATS.has(kind)) {
      return feats;
    }
    return isGame(kind) ? games : minutes || kind !== "minutes";
  };
}

export function knownTrophies(c: Context<HttpEnv>, trophies: readonly TrophyCount[]): TrophyCount[] {
  const [minutes, games, feats] = [knows(c, "minutes"), knows(c, "games"), knows(c, "feats")];
  const automatic = knows(c, "automatic");
  return trophies.filter(({ kind }) => {
    if (AUTOMATIC_TROPHIES.has(kind)) {
      return automatic;
    }
    if (FEATS.has(kind.replace(/_won$/u, ""))) {
      return feats;
    }
    return GAME_TROPHIES.has(kind) ? games : minutes || kind !== "cardio_won";
  });
}

export function knownChallenges(c: Context<HttpEnv>, all: Challenges): Challenges {
  const [several, isKnown] = [knows(c, "several"), knownKind(c)];
  const known = (challenge: { kind: string; several: boolean }) =>
    isKnown(challenge.kind) && (several || !challenge.several);
  return {
    invites: all.invites.filter(known),
    running: all.running.filter(known),
    past: all.past.filter(known),
    trophies: knownTrophies(c, all.trophies),
  };
}
