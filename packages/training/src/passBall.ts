// Pass the ball: one ball, held by whoever was thrown it last. A workout or 20
// minutes of cardio finished since then lets them throw it on, to anyone but
// whoever threw it to them. Holding it when the challenge ends loses.
import { counts } from "./gameEfforts.ts";
import type { Effort } from "./gameEfforts.ts";

export interface Throw {
  readonly by: string;
  readonly to: string;
  /** An ISO instant. */
  readonly at: string;
}

export interface Ball {
  readonly holder: string;
  /** Who threw it to them; null for the one it started with. */
  readonly from: string | null;
  /** When they got it. */
  readonly since: string;
}

/**
 * Who holds the ball. It starts with the first player, whoever set the
 * challenge up. When its holder leaves it goes back to who threw it, or else to the first player.
 *
 * @param players everyone in it, in the order they joined.
 */
export function ballNow(players: readonly string[], throws: readonly Throw[], startedAt: string): Ball | null {
  const [first] = players;
  if (first === undefined) {
    return null;
  }
  const last = throws.toSorted((a, b) => a.at.localeCompare(b.at)).at(-1);
  if (last === undefined) {
    return { holder: first, from: null, since: startedAt };
  }
  const here = new Set(players);
  if (here.has(last.to)) {
    return { holder: last.to, from: here.has(last.by) ? last.by : null, since: last.at };
  }
  return { holder: here.has(last.by) ? last.by : first, from: null, since: last.at };
}

/** Whether the holder has trained since they got it. */
export const canThrow = (ball: Ball, efforts: readonly Effort[]): boolean =>
  efforts.some((effort) => counts(effort) && effort.at >= ball.since);

/** Whom the holder can throw to: everyone else, but not straight back unless there is nobody else. */
export function catchers(ball: Ball, players: readonly string[]): string[] {
  const others = players.filter((id) => id !== ball.holder);
  const fresh = others.filter((id) => id !== ball.from);
  return fresh.length > 0 ? fresh : others;
}
