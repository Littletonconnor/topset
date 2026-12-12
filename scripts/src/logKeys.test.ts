import { describe, expect, it } from "vitest";
import { logKeyProblem } from "./logKeys.ts";

describe("logKeyProblem", () => {
  it("accepts snake_case keys that name a shape", () => {
    for (const key of ["route", "status", "ms", "rest_seconds", "exercises", "bests", "crash_reporting", "err"]) {
      expect(logKeyProblem(key)).toBeNull();
    }
  });

  it("refuses keys that are not snake_case", () => {
    expect(logKeyProblem("restSeconds")).toMatch(/must be snake_case/u);
    expect(logKeyProblem("rest-seconds")).toMatch(/must be snake_case/u);
  });

  it("refuses keys that name the lifter, a record or a training figure", () => {
    for (const [key, word] of [
      ["athlete_id", "athlete"],
      ["email", "email"],
      ["path", "path"],
      ["exercise_name", "exercise"],
      ["top_load", "load"],
      ["rpe", "rpe"],
      ["idempotency_key", "key"],
    ]) {
      expect(logKeyProblem(key ?? "")).toContain(`names "${word}"`);
    }
  });
});
