import { describe, expect, test } from "vitest";
import { goalChoices, goalProgress, suggestGoal } from "../src/blockGoals.ts";
import type { GoalChoices, GoalProgress, GoalProgressInput, GoalSet, GoalSuggestInput } from "../src/blockGoals.ts";
import { checkInHighlights } from "../src/checkInHighlights.ts";
import type { CheckInHighlights } from "../src/checkInHighlights.ts";
import type { CheckInInput } from "../src/checkInInput.ts";
import { fixture } from "./loadFixture.ts";

interface Case<I, O> {
  readonly name: string;
  readonly input: I;
  readonly expected: O;
}

const goals = fixture("block-goals") as {
  readonly suggest: readonly Case<GoalSuggestInput, GoalSet>[];
  readonly choices: readonly Case<GoalSuggestInput, GoalChoices>[];
  readonly progress: readonly Case<GoalProgressInput, GoalProgress>[];
};
const checkIn = fixture("check-in") as { readonly check_in: readonly Case<CheckInInput, CheckInHighlights>[] };

describe("block-goals.json", () => {
  test.each(goals.suggest)("suggest: $name", (c) => {
    expect(suggestGoal(c.input)).toEqual(c.expected);
  });
  test.each(goals.choices)("choices: $name", (c) => {
    expect(goalChoices(c.input)).toEqual(c.expected);
  });
  test.each(goals.progress)("progress: $name", (c) => {
    expect(goalProgress(c.input)).toEqual(c.expected);
  });
});

describe("check-in.json", () => {
  test("has cases", () => {
    expect(checkIn.check_in.length).toBeGreaterThan(5);
  });
  test.each(checkIn.check_in)("$name", (c) => {
    expect(checkInHighlights(c.input)).toEqual(c.expected);
  });
});
