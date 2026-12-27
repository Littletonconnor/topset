import { expect, test } from "vitest";
import { storableText } from "./storableText.ts";

test("text loses a NUL and half an emoji at any depth, and nothing else changes", () => {
  const sent = { name: "Leg\0 day", sets: [{ note: "Seat \uD83D", reps: 8, rpe: null }], done: true };
  expect(storableText(sent)).toEqual({
    name: "Leg day",
    sets: [{ note: "Seat \uFFFD", reps: 8, rpe: null }],
    done: true,
  });
  expect(storableText("Größe 2 💪\n\tnext line")).toBe("Größe 2 💪\n\tnext line");
});
