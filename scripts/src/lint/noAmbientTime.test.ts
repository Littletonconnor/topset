import { test } from "vitest";
import { noAmbientTime } from "./noAmbientTime.ts";
import { ruleTester } from "./ruleTester.ts";

const message =
  "Package code must give the same answer for the same input, here and in the Swift port that runs the same fixtures. Take the time or the random value as a parameter.";
const filename = "packages/training/src/readiness.ts";

test("no-ambient-time accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("no-ambient-time", noAmbientTime, {
    valid: [
      { code: "export const at = (now: Date) => new Date(now.getTime());", filename },
      { code: 'export const day = new Date("2026-12-11");', filename },
      { code: "export const at = Date.now();", filename: "apps/api/src/services/ids.ts" },
      { code: "export const at = Date.now();", filename: "packages/training/test/perf.test.ts" },
    ],
    invalid: [
      { code: "export const at = Date.now();", filename, errors: [{ message }] },
      { code: "export const at = new Date();", filename, errors: [{ message }] },
      { code: "export const pick = Math.random();", filename: "packages/schema/src/ids.ts", errors: [{ message }] },
      { code: "export const t = performance.now();", filename, errors: [{ message }] },
    ],
  });
});
