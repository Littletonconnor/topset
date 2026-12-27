import { Prescription } from "@topset/schema/program.ts";
import { liftHistory } from "@topset/training/exposures.ts";
import { DEFAULT_GYM } from "@topset/training/types.ts";
import type { NextTargetResult } from "@topset/training/progression/types.ts";
import { describe, expect, it } from "vitest";
import { trainingCatalog } from "./catalog.ts";
import { withHarderLift } from "./slotHarderLift.ts";

const slot = Prescription.parse({
  slot_key: "c.1",
  exercise_id: "push-press",
  sets: 4,
  reps: { min: 4, max: 6 },
  target: { kind: "rpe" },
  rpe: { min: 7, max: 8 },
  rest_s: null,
});

const own: NextTargetResult = {
  load_lb: 100,
  reps: { min: 4, max: 6 },
  sets_delta: 0,
  decision: "hold",
  because: "Same 100 next time.",
  rule_applied: "double",
};

function session(day: string, lift: string, load: number) {
  const set = { type: "working" as const, load_lb: load, reps: 7, rpe: 8 };
  return { local_date: day, status: "completed" as const, exercises: [{ exercise_id: lift, sets: [set, set] }] };
}

function context(pushPress: number) {
  const sessions = [session("2026-12-21", "push-press", pushPress), session("2026-12-24", "overhead-press", 115)];
  return { today: "2026-12-27", setup: { gym: DEFAULT_GYM }, lifts: liftHistory(sessions, trainingCatalog()) };
}

describe("withHarderLift", () => {
  it("opens push press at the overhead press's weight, and says why", () => {
    const next = withHarderLift(own, slot, context(100));
    expect(next.load_lb).toBe(115);
    expect(next.because).toBe("Overhead Press is harder and you did 115 × 7. Start at 115.");
  });

  it("leaves the lift to its own sets once it has been tried at that weight", () => {
    expect(withHarderLift(own, slot, context(115))).toBe(own);
  });

  it("leaves a deload, the AI's weight and a percent of a max alone", () => {
    expect(withHarderLift({ ...own, decision: "deload" }, slot, context(100)).load_lb).toBe(100);
    expect(withHarderLift({ ...own, rule_applied: "ai" }, slot, context(100)).load_lb).toBe(100);
    const percent = { ...slot, target: { kind: "pct_e1rm" as const, pct: 75, max_lb: null } };
    expect(withHarderLift(own, percent, context(100)).load_lb).toBe(100);
  });
});
