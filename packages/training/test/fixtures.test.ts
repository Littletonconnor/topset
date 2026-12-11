import { describe, expect, test } from "vitest";
import { setE1rm } from "../src/e1rm.ts";
import { snapLoad, type SnapMode } from "../src/loads.ts";
import { nextTarget } from "../src/progression/next-target.ts";
import { type NextTargetInput } from "../src/progression/types.ts";
import { readiness, type MetricInput } from "../src/readiness.ts";
import { hardSetCredit } from "../src/sets.ts";
import {
  DEFAULT_GYM,
  type ExerciseInput,
  type GymInput,
  type LoadingType,
  type SessionInput,
  type SetInput,
  type Tracking,
} from "../src/types.ts";
import { indexCatalog, weeklyVolume } from "../src/volume.ts";
import { addDays } from "../src/weeks.ts";
import { fixture } from "./load-fixture.ts";

interface Cases<C> {
  readonly cases: readonly C[];
}

describe("e1rm.json", () => {
  type C = {
    name: string;
    tracking: Tracking;
    loading_type: LoadingType;
    bodyweight_lb?: number;
    set: SetInput;
    expected: object;
  };
  test.each((fixture("e1rm") as Cases<C>).cases)("$name", (c) => {
    const result = setE1rm(c.set, { tracking: c.tracking, loading_type: c.loading_type }, c.bodyweight_lb ?? null);
    expect(result).toMatchObject(c.expected);
  });
});

describe("hard-sets.json", () => {
  type C = { name: string; set: SetInput; expected: number };
  test.each((fixture("hard-sets") as Cases<C>).cases)("$name", (c) => {
    expect(hardSetCredit(c.set)).toBe(c.expected);
  });
});

describe("loads.json", () => {
  type C = {
    name: string;
    loading_type: LoadingType;
    gym: string | null;
    target: number;
    mode: SnapMode;
    expected: number;
  };
  const doc = fixture("loads") as Cases<C> & { gyms: Record<string, GymInput> };
  test.each(doc.cases)("$name", (c) => {
    const gym = c.gym === null ? DEFAULT_GYM : doc.gyms[c.gym];
    if (gym === undefined) throw new Error(`Unknown gym ${c.gym}`);
    expect(snapLoad(c.target, { loadingType: c.loading_type, gym, mode: c.mode })).toBe(c.expected);
  });
});

describe("volume.json", () => {
  const doc = fixture("volume") as { exercises: ExerciseInput[]; sessions: SessionInput[]; expected: unknown[] };
  test("weekly volume matches the hand-worked weeks", () => {
    expect(weeklyVolume(doc.sessions, indexCatalog(doc.exercises))).toEqual(doc.expected);
  });
});

describe("progression.json", () => {
  type C = { name: string; input: NextTargetInput; expected: object };
  test.each((fixture("progression") as Cases<C>).cases)("$name", (c) => {
    const result = nextTarget(c.input);
    expect(result).toEqual({ ...c.expected, reps: c.input.prescription.reps });
    expect(result.because.length).toBeLessThanOrEqual(80);
  });
});

describe("readiness.json", () => {
  type Series = { type: string; from_date: string; values: number[] };
  type C = { name: string; date: string; series: Series[]; today: Record<string, number[]>; expected: object };
  test.each((fixture("readiness") as Cases<C>).cases)("$name", (c) => {
    const metrics: MetricInput[] = [];
    for (const s of c.series) {
      s.values.forEach((value, i) => metrics.push({ type: s.type, value, local_date: addDays(s.from_date, i) }));
    }
    for (const [type, values] of Object.entries(c.today)) {
      for (const value of values) metrics.push({ type, value, local_date: c.date });
    }
    expect(readiness(metrics, c.date)).toEqual(c.expected);
  });
});
