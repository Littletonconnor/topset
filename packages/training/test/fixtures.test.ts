import { describe, expect, test } from "vitest";
import { setE1rm } from "../src/e1rm.ts";
import { countedSets } from "../src/loadInDoubt.ts";
import type { LoggedLoad } from "../src/loadInDoubt.ts";
import { snapLoad } from "../src/loads.ts";
import type { SnapMode } from "../src/loads.ts";
import { nextTarget } from "../src/progression/nextTarget.ts";
import type { NextTargetInput } from "../src/progression/types.ts";
import { readiness } from "../src/readiness.ts";
import type { MetricInput } from "../src/readiness.ts";
import { hardSetCredit } from "../src/sets.ts";
import { DEFAULT_GYM } from "../src/types.ts";
import type { ExerciseInput, GymInput, LoadingType, SessionInput, SetInput, Tracking } from "../src/types.ts";
import { indexCatalog, weeklyVolume } from "../src/volume.ts";
import { onBlocks, startsFromFloor, warmUpSets } from "../src/warmups.ts";
import type { WarmUpInput, WarmUpSet } from "../src/warmups.ts";
import { addDays } from "../src/weeks.ts";
import { fixture } from "./loadFixture.ts";

interface Cases<C> {
  readonly cases: readonly C[];
}

describe("e1rm.json", () => {
  interface C {
    name: string;
    tracking: Tracking;
    loading_type: LoadingType;
    bodyweight_lb?: number;
    set: SetInput;
    expected: object;
  }
  test.each((fixture("e1rm") as Cases<C>).cases)("$name", (c) => {
    const result = setE1rm(c.set, { tracking: c.tracking, loading_type: c.loading_type }, c.bodyweight_lb ?? null);
    expect(result).toMatchObject(c.expected);
  });
});

describe("load-in-doubt.json", () => {
  interface C {
    name: string;
    sets: LoggedLoad[];
    expected: object[];
  }
  test.each((fixture("load-in-doubt") as Cases<C>).cases)("$name", (c) => {
    expect(countedSets(c.sets)).toMatchObject(c.expected);
  });
});

describe("hard-sets.json", () => {
  interface C {
    name: string;
    set: SetInput;
    expected: number;
  }
  test.each((fixture("hard-sets") as Cases<C>).cases)("$name", (c) => {
    expect(hardSetCredit(c.set)).toBe(c.expected);
  });
});

describe("loads.json", () => {
  interface C {
    name: string;
    loading_type: LoadingType;
    gym: string | null;
    target: number;
    mode: SnapMode;
    expected: number;
  }
  const doc = fixture("loads") as Cases<C> & { gyms: Record<string, GymInput> };
  test.each(doc.cases)("$name", (c) => {
    const gym = c.gym === null ? DEFAULT_GYM : doc.gyms[c.gym];
    if (gym === undefined) {
      throw new Error(`Unknown gym ${c.gym}`);
    }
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
  interface C {
    name: string;
    input: NextTargetInput;
    expected: object;
  }
  test.each((fixture("progression") as Cases<C>).cases)("$name", (c) => {
    const result = nextTarget(c.input);
    expect(result).toEqual({ ...c.expected, reps: c.input.prescription.reps });
    expect(result.because.length).toBeLessThanOrEqual(80);
  });
});

describe("readiness.json", () => {
  interface Series {
    type: string;
    from_date: string;
    values: number[];
  }
  interface C {
    name: string;
    date: string;
    series: Series[];
    today: Record<string, number[]>;
    expected: object;
  }
  test.each((fixture("readiness") as Cases<C>).cases)("$name", (c) => {
    const metrics: MetricInput[] = [];
    for (const s of c.series) {
      for (const [i, value] of s.values.entries()) {
        metrics.push({ type: s.type, value, local_date: addDays(s.from_date, i) });
      }
    }
    for (const [type, values] of Object.entries(c.today)) {
      for (const value of values) {
        metrics.push({ type, value, local_date: c.date });
      }
    }
    expect(readiness(metrics, c.date)).toEqual(c.expected);
  });
});

describe("warmups.json", () => {
  interface C extends WarmUpInput {
    name: string;
    expected: WarmUpSet[];
  }
  interface F {
    name: string;
    id: string;
    movement_pattern: string;
    loading_type: LoadingType;
    expected: boolean;
  }
  interface B {
    name: string;
    load_lb: number;
    from_floor: boolean;
    gym: string;
    expected: boolean;
  }
  const doc = fixture("warmups") as Cases<C> & {
    floor: readonly F[];
    on_blocks: readonly B[];
    gyms: Partial<Record<string, GymInput>>;
  };
  test.each(doc.cases)("$name", (c) => {
    expect(warmUpSets({ ...c, gym: DEFAULT_GYM })).toEqual(c.expected);
  });
  test.each(doc.floor)("floor: $name", (c) => {
    expect(startsFromFloor(c.id, c.movement_pattern, c.loading_type)).toBe(c.expected);
  });
  test.each(doc.on_blocks)("on blocks: $name", (c) => {
    expect(onBlocks(c.load_lb, c.from_floor, doc.gyms[c.gym] ?? DEFAULT_GYM)).toBe(c.expected);
  });
});
