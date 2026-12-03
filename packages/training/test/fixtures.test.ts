import { describe, expect, test } from "vitest";
import {
  DEFAULT_GYM,
  addDays,
  hardSetCredit,
  indexCatalog,
  nextTarget,
  readiness,
  setE1rm,
  snapLoad,
  weeklyVolume,
  type ExerciseInput,
  type GymInput,
  type LoadingType,
  type MetricInput,
  type NextTargetInput,
  type SessionInput,
  type SetInput,
  type SnapMode,
  type Tracking,
} from "../src/index.ts";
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
  test.each(fixture<Cases<C>>("e1rm").cases)("$name", (c) => {
    const result = setE1rm(c.set, { tracking: c.tracking, loading_type: c.loading_type }, c.bodyweight_lb ?? null);
    expect(result).toMatchObject(c.expected);
  });
});

describe("hard-sets.json", () => {
  type C = { name: string; set: SetInput; expected: number };
  test.each(fixture<Cases<C>>("hard-sets").cases)("$name", (c) => {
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
  const doc = fixture<Cases<C> & { gyms: Record<string, GymInput> }>("loads");
  test.each(doc.cases)("$name", (c) => {
    const gym = c.gym === null ? DEFAULT_GYM : doc.gyms[c.gym];
    if (gym === undefined) throw new Error(`Unknown gym ${c.gym}`);
    expect(snapLoad(c.target, c.loading_type, gym, c.mode)).toBe(c.expected);
  });
});

describe("volume.json", () => {
  const doc = fixture<{ exercises: ExerciseInput[]; sessions: SessionInput[]; expected: unknown[] }>("volume");
  test("weekly volume matches the hand-worked weeks", () => {
    expect(weeklyVolume(doc.sessions, indexCatalog(doc.exercises))).toEqual(doc.expected);
  });
});

describe("progression.json", () => {
  type C = { name: string; input: NextTargetInput; expected: object };
  test.each(fixture<Cases<C>>("progression").cases)("$name", (c) => {
    const result = nextTarget(c.input);
    expect(result).toEqual({ ...c.expected, reps: c.input.prescription.reps });
    expect(result.because.length).toBeLessThanOrEqual(80);
  });
});

describe("readiness.json", () => {
  type Series = { type: string; from_date: string; values: number[] };
  type C = { name: string; date: string; series: Series[]; today: Record<string, number[]>; expected: object };
  test.each(fixture<Cases<C>>("readiness").cases)("$name", (c) => {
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
