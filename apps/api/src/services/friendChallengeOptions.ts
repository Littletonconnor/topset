// What a lifter picks for a challenge besides its people and days: the lift,
// the weight, how many push-ups or cards, and how far.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { DECK_SIZES } from "@topset/training/deckOfCards.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

type Kind = ChallengeSpec["kind"];
type Option = "exercise_id" | "goal_m" | "target" | "load_lb";

/** What each kind keeps of what the phone sent; every other field is dropped. */
const OPTIONS: Partial<Record<Kind, readonly Option[]>> = {
  duel: ["exercise_id"],
  most_reps: ["exercise_id", "load_lb"],
  push_ups: ["target"],
  deck: ["target"],
  first_miles: ["goal_m"],
};

/** The columns the options are kept in. */
export function optionsOf(spec: ChallengeSpec) {
  const kept = OPTIONS[spec.kind] ?? [];
  return {
    exerciseId: kept.includes("exercise_id") ? spec.exercise_id : null,
    goalM: kept.includes("goal_m") ? spec.goal_m : null,
    target: kept.includes("target") ? spec.target : null,
    loadLb: kept.includes("load_lb") ? spec.load_lb : null,
  };
}

/** Why a challenge can't start without something it needs, or null. */
export function optionProblem(spec: ChallengeSpec): Failure | null {
  const isMissing = (OPTIONS[spec.kind] ?? []).some((option) => spec[option] === null);
  const isOddDeck = spec.kind === "deck" && !DECK_SIZES.includes(spec.target ?? 0);
  const isWeightless = spec.kind === "most_reps" && spec.load_lb === 0;
  return isMissing || isOddDeck || isWeightless
    ? failure("invalid_input", {
        message: "This challenge needs its lift and weight, its distance, its push-ups, or 13, 26 or 52 cards.",
        fix: "Send a whole ChallengeSpec.",
      })
    : null;
}
