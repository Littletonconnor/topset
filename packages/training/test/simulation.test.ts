// A year of training for simulated lifters (beginners, stalls, injuries,
// travel, missed weeks, pounds and kilograms, with and without an AI), run
// through the progression math in the order the app runs it. Some checks
// must never fail; the rest are judgment calls, held to a budget per lifter
// so a change that makes them worse fails. `pnpm verify` runs 20 lifters on
// a fixed seed and CI on a seed from the commit; SIM_LIFTERS and SIM_SEED
// run others, and SIM_REPORT names a file for the report.
import { writeFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { report, simulate } from "./simulation.ts";

const lifters = Number(process.env.SIM_LIFTERS ?? 20);
const seed = Number(process.env.SIM_SEED ?? 20_261_215);
const run = simulate(lifters, seed);
const out = process.env.SIM_REPORT;
if (out !== undefined && out !== "") {
  writeFileSync(out, report(run, 10));
}

/** Never acceptable: a load the gym can't load, a broken reason, a jump past the cap, help taken away. */
const NEVER = ["unloadable", "reason", "warm-ups", "jump", "wrong way", "deload return", "stall count"] as const;

/** Findings per lifter each judgment call may reach before the run fails. */
const BUDGET: Readonly<Record<string, number>> = {
  "too light": 0.7,
  "out of reach": 0.35,
  "first guess": 0.6,
  "year end": 0.45,
  "flip-flop": 0.45,
  "never calibrates": 0.1,
  "long stall": 1.6,
};

function found(check: string) {
  return run.findings.filter((f) => f.check === check).map((f) => `${f.lifter} · ${f.lift} · ${f.date}: ${f.detail}`);
}

describe(`${lifters} simulated lifters, a year each, seed ${seed}`, () => {
  test("every lifter trained", () => {
    expect(run.years.filter((y) => y.logs.length < 40).map((y) => y.persona.id)).toEqual([]);
  });

  test.each(NEVER)("never: %s", (check) => {
    expect(found(check)).toEqual([]);
  });

  test.each(Object.entries(BUDGET))("within budget: %s (at most %d a lifter)", (check, budget) => {
    expect(found(check).length, found(check).slice(0, 5).join("\n")).toBeLessThanOrEqual(budget * lifters);
  });

  test("every finding is a known check", () => {
    const known = new Set<string>([...NEVER, ...Object.keys(BUDGET)]);
    expect(run.findings.filter((f) => !known.has(f.check))).toEqual([]);
  });
});
