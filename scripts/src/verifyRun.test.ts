import { expect, test } from "vitest";
import { summarize } from "./verifyRun.ts";

test("a run passes only when every step passed", () => {
  const summary = summarize(
    [
      { name: "format", passed: true },
      { name: "packages", passed: true },
    ],
    { seconds: 12 },
  );
  expect(summary).toEqual({ passed: true, text: "verify: passed in 12 s\n  passed  format\n  passed  packages" });
});

test("the summary names every failed step, not only the first", () => {
  const summary = summarize(
    [
      { name: "format", passed: false },
      { name: "check:repo", passed: true },
      { name: "packages", passed: false },
    ],
    { seconds: 40 },
  );
  expect(summary.passed).toBe(false);
  expect(summary.text.split("\n")).toEqual([
    "verify: 2 of 3 steps failed in 40 s; fix each, then run it again",
    "  FAILED  format",
    "  passed  check:repo",
    "  FAILED  packages",
  ]);
});
