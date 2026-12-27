// What most test challenges leave out: dates of their own, a first challenge
// to repeat, a distance to reach and an evened score.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";

export const PLAIN_CHALLENGE = {
  starts_on: null,
  ends_on: null,
  rematch_of: null,
  goal_m: null,
  target: null,
  load_lb: null,
  even: false,
  head_start: false,
  playing_for: null,
} satisfies Partial<ChallengeSpec>;
