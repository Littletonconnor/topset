// The progress-report fixtures. Same JSON the Swift port runs.
import { describe, expect, test } from "vitest";
import { adherence } from "../src/adherence.ts";
import type { Adherence, PlannedSessionInput } from "../src/adherence.ts";
import { liftHistory } from "../src/exposures.ts";
import { liftFlags } from "../src/flags.ts";
import { compareSpan, resolvePeriod } from "../src/periods.ts";
import type { BlockInput, CompareSpan, CompareTo, PeriodInput, Span } from "../src/periods.ts";
import { bandStatus, GROUP_TARGETS } from "../src/periodVolume.ts";
import { periodRecovery } from "../src/recovery.ts";
import { periodPrs } from "../src/prs.ts";
import type { PrHit } from "../src/prs.ts";
import { trainingSummary } from "../src/summary.ts";
import type { TrainingSummary } from "../src/summary.ts";
import { e1rmTrend } from "../src/trend.ts";
import type { Trend, WeekPoint } from "../src/trend.ts";
import type { ExerciseInput, SessionInput } from "../src/types.ts";
import { indexCatalog } from "../src/volume.ts";
import { addDays } from "../src/weeks.ts";
import { fixture } from "./loadFixture.ts";

interface Cases<C> {
  readonly cases: readonly C[];
}

describe("prs.json", () => {
  const doc = fixture("prs") as {
    exercise: ExerciseInput;
    sessions: SessionInput[];
    expected: { local_date: string; prs: PrHit[] }[];
    periods: { name: string; from: string; to: string; prs: PrHit[] }[];
  };
  const exposures = liftHistory(doc.sessions, indexCatalog([doc.exercise])).get(doc.exercise.id) ?? [];
  test.each(doc.expected)("$local_date", (c) => {
    expect(exposures.find((e) => e.local_date === c.local_date)?.prs).toEqual(c.prs);
  });
  test.each(doc.periods)("$name", (c) => {
    expect(periodPrs(exposures.filter((e) => e.local_date >= c.from && e.local_date <= c.to))).toEqual(c.prs);
  });
});

describe("trend.json", () => {
  interface C {
    name: string;
    points: WeekPoint[];
    exposures: number;
    expected: Trend | null;
  }
  test.each((fixture("trend") as Cases<C>).cases)("$name", (c) => {
    expect(e1rmTrend(c.points, c.exposures)).toEqual(c.expected);
  });
});

describe("flags.json", () => {
  interface C {
    name: string;
    as_of: string;
    sessions: SessionInput[];
    expected: object;
  }
  const doc = fixture("flags") as Cases<C> & { exercise: ExerciseInput };
  test.each(doc.cases)("$name", (c) => {
    const exposures = liftHistory(c.sessions, indexCatalog([doc.exercise])).get(doc.exercise.id) ?? [];
    expect(liftFlags(exposures, c.as_of)).toEqual(c.expected);
  });
});

describe("adherence.json", () => {
  interface C {
    name: string;
    planned: PlannedSessionInput[];
    sessions: SessionInput[];
    from: string;
    to: string;
    as_of: string;
    week_from?: string;
    expected: Adherence;
  }
  test.each((fixture("adherence") as Cases<C>).cases)("$name", (c) => {
    expect(adherence(c)).toEqual(c.expected);
  });
});

describe("periods.json", () => {
  interface P {
    period: PeriodInput;
    no_block?: boolean;
    expected: Span | null;
  }
  interface C {
    span: Span;
    compare_to: CompareTo;
    no_block?: boolean;
    expected: CompareSpan | null;
  }
  const doc = fixture("periods") as {
    today: string;
    block: BlockInput;
    previous_block: BlockInput;
    periods: P[];
    compares: C[];
    sunday_start: { today: string; block: BlockInput; periods: P[]; compares: C[] };
    resumed: { today: string; block: BlockInput; periods: P[]; compares: C[] };
    stopped: { today: string; block: BlockInput; periods: P[]; compares: C[] };
  };
  test.each(doc.periods)("$period", (c) => {
    const block = c.no_block === true ? null : doc.block;
    const previous = c.no_block === true ? null : doc.previous_block;
    expect(resolvePeriod({ period: c.period, today: doc.today, block, previous_block: previous })).toEqual(c.expected);
  });
  test.each(doc.compares)("$span.label against $compare_to", (c) => {
    expect(compareSpan(c.span, c.compare_to, c.no_block === true ? null : doc.block)).toEqual(c.expected);
  });
  const sunday = doc.sunday_start;
  test.each(sunday.periods)("Sunday start: $period", (c) => {
    expect(resolvePeriod({ period: c.period, today: sunday.today, block: sunday.block, previous_block: null })).toEqual(
      c.expected,
    );
  });
  test.each(sunday.compares)("Sunday start: $span.label against $compare_to", (c) => {
    expect(compareSpan(c.span, c.compare_to, sunday.block)).toEqual(c.expected);
  });
  describe.each(["resumed", "stopped"] as const)("%s", (name) => {
    const { today, block, periods, compares } = doc[name];
    test.each(periods)("$period", (c) => {
      expect(resolvePeriod({ period: c.period, today, block, previous_block: null })).toEqual(c.expected);
    });
    test.each(compares)("$span.label against $compare_to", (c) => {
      expect(compareSpan(c.span, c.compare_to, block)).toEqual(c.expected);
    });
  });
});

describe("summary.json", () => {
  interface C {
    name: string;
    today: string;
    period: Span;
    compare: CompareSpan | null;
    volume_by: "group" | "muscle";
    series: boolean;
    expected: TrainingSummary;
  }
  const doc = fixture("summary") as Cases<C> & {
    exercises: ExerciseInput[];
    sessions: SessionInput[];
    planned: PlannedSessionInput[];
    block: BlockInput;
  };
  const catalog = indexCatalog(doc.exercises);
  test.each(doc.cases)("$name", (c) => {
    const { name: _name, expected, ...rest } = c;
    const input = { ...rest, sessions: doc.sessions, catalog, planned: doc.planned, block: doc.block, metrics: null };
    expect(trainingSummary(input)).toEqual(expected);
  });
});

describe("recovery.json", () => {
  interface Series {
    type: string;
    from_date: string;
    values: number[];
  }
  interface C {
    name: string;
    series: Series[];
    from: string;
    to: string;
    as_of: string;
    expected: object | null;
  }
  test.each((fixture("recovery") as Cases<C>).cases)("$name", (c) => {
    const metrics = c.series.flatMap((s) =>
      s.values.map((value, i) => ({ type: s.type, value, local_date: addDays(s.from_date, i) })),
    );
    expect(periodRecovery(metrics, { from: c.from, to: c.to }, c.as_of)).toEqual(c.expected);
  });
});

describe("bands.json", () => {
  interface C {
    hard_sets: number;
    range: { min: number; max: number };
    expected: string;
  }
  const doc = fixture("bands") as Cases<C> & { groups: object };
  test("the group bands are the ones the summary uses", () => {
    expect(GROUP_TARGETS).toEqual(doc.groups);
  });
  test.each(doc.cases)("$hard_sets in $range.min–$range.max is $expected", (c) => {
    expect(bandStatus(c.hard_sets, c.range)).toBe(c.expected);
  });
});
