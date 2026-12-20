// The edge-case lifters' year, recorded call by call. writeSimLifters.ts
// writes the recording before the Swift tests run, and the Swift port
// replays every call (DoubleProgressionTests, CalibrateLoadTests), so the phone and the server must set
// the same numbers for each of these lifters. Here: the lifters themselves
// must never get a load the gym can't load, a broken reason or a bad jump.
import { describe, expect, test } from "vitest";
import { runEdgeLifters } from "./simLifters.ts";

const NEVER = new Set(["unloadable", "reason", "warm-ups", "jump", "wrong way", "deload return", "stall count"]);
const KINDS = ["next_target", "set_to_set", "layoff", "off_day", "warmups", "calibration"] as const;

const run = runEdgeLifters();

describe("edge-case lifters", () => {
  test("never a load the gym can't load, a broken reason, a jump past the cap or help taken away", () => {
    const bad = run.findings.filter((f) => NEVER.has(f.check));
    expect(bad.map((f) => `${f.check}: ${f.lifter} · ${f.lift} · ${f.date}: ${f.detail}`)).toEqual([]);
  });

  test.each(KINDS)("records calls of every kind: %s", (kind) => {
    expect((run.document[kind] as unknown[]).length).toBeGreaterThan(10);
  });

  test("the recording is the same on every run", () => {
    expect(JSON.stringify(runEdgeLifters().document)).toBe(JSON.stringify(run.document));
  });
});
